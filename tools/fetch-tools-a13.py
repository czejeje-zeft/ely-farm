"""Download verified CC0 gardening and workshop props from Poly Haven."""
import hashlib,json,requests
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/'assets/foliage-cache/tools-a13';OUT=ROOT/'assets/source-tools-a13'
CACHE.mkdir(parents=True,exist_ok=True);OUT.mkdir(parents=True,exist_ok=True)
S=requests.Session();S.headers['User-Agent']='ElyFarm tool asset QA'
def get(url):
 r=S.get(url,timeout=90);r.raise_for_status();return r.content
def fetch(meta,p):
 assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
 p.parent.mkdir(parents=True,exist_ok=True)
 if p.exists() and hashlib.md5(p.read_bytes()).hexdigest()==meta['md5']:return
 b=get(meta['url']);assert len(b)==meta['size'] and hashlib.md5(b).hexdigest()==meta['md5']
 p.write_bytes(b);print('VERIFIED',p.name,len(b),flush=True)
names=['watering_can_metal_01','rusted_spade_01','wooden_bucket_01','metal_toolbox','metal_tool_chest']
assets=json.loads(get('https://api.polyhaven.com/assets?t=models'));manifest={}
for name in names:
 info=json.loads(get('https://api.polyhaven.com/files/'+name))
 g=info['gltf']['1k']['gltf'];folder=CACHE/name;filename=name+'_1k.gltf';fetch(g,folder/filename)
 for path,dep in g.get('include',{}).items():fetch(dep,folder/path)
 d=json.loads((folder/filename).read_text())
 files={filename:{'md5':g['md5'],'url':g['url'],'bytes':g['size']}}
 for k,v in g.get('include',{}).items():files[k]={'md5':v['md5'],'url':v['url'],'bytes':v['size']}
 manifest[name]={'source':'https://polyhaven.com/a/'+name,'authors':assets[name].get('authors'),'license':'CC0','files':files,'meshes':[(m.get('name'),sum(d['accessors'][p['indices']]['count']//3 for p in m['primitives'])) for m in d['meshes']]}
 print('SOURCE_TOOL',name,manifest[name]['meshes'],flush=True)
(OUT/'source-manifest.json').write_text(json.dumps(manifest,indent=2))
