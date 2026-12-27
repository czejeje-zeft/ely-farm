"""Acquire verified CC0 workshop tools and warehouse props from Poly Haven."""
from pathlib import Path
import requests,json,hashlib
ROOT=Path(__file__).resolve().parents[1];CACHE=ROOT/'assets/foliage-cache/workshop-a17';OUT=ROOT/'assets/source-workshop-a17'
CACHE.mkdir(parents=True,exist_ok=True);OUT.mkdir(exist_ok=True);S=requests.Session();S.headers['User-Agent']='ElyFarm architectural review'
def get(url):
 r=S.get(url,timeout=75);r.raise_for_status();return r.content
def fetch(meta,p):
 assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
 p.parent.mkdir(parents=True,exist_ok=True)
 if p.exists() and hashlib.md5(p.read_bytes()).hexdigest()==meta['md5']:return
 b=get(meta['url']);assert len(b)==meta['size'] and hashlib.md5(b).hexdigest()==meta['md5'];p.write_bytes(b);print('VERIFIED',p.name,len(b),flush=True)
names=["bench_vice_01","drill_press_01","tool_cart","plastic_crate_01","plastic_crate_02","metal_jerrycan","small_oil_can_01","adjustable_wrench","cross_pein_hammer","ratchet_wrench","ladder_sectioned_01","barrel_03"]
assets=json.loads(get('https://api.polyhaven.com/assets?t=models'));manifest=json.loads((OUT/"source-manifest.json").read_text(encoding="utf-8")) if (OUT/"source-manifest.json").exists() else {}
for name in names:
 folder=CACHE/name;info=json.loads(get('https://api.polyhaven.com/files/'+name))
 if 'gltf' not in info or '1k' not in info['gltf']:
  print('NO_GLTF_SOURCE',name,flush=True);continue
 g=info['gltf']['1k']['gltf']
 filename=name+'_1k.gltf';fetch(g,folder/filename)
 for path,dep in g.get('include',{}).items():fetch(dep,folder/path)
 d=json.loads((folder/filename).read_text())
 files={filename:{'md5':g['md5'],'bytes':g['size'],'url':g['url']}}
 for k,v in g.get('include',{}).items():files[k]={'md5':v['md5'],'bytes':v['size'],'url':v['url']}
 manifest[name]={'license':'CC0','source':'https://polyhaven.com/a/'+name,'authors':assets[name].get('authors'),'files':files,'mesh_count':len(d['meshes']),'node_count':len(d['nodes'])}
 print('HOUSE_SOURCE',name,manifest[name]['mesh_count'],flush=True)
 # Persist provenance as each verified asset is complete in case of interrupted download.
 (OUT/'source-manifest.json').write_text(json.dumps(manifest,indent=2))
