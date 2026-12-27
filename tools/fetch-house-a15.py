"""Acquire exact CC0 furniture models used for the new coherent house plan."""
from pathlib import Path
import requests,json,hashlib
ROOT=Path(__file__).resolve().parents[1];CACHE=ROOT/'assets/foliage-cache/house-a15';OUT=ROOT/'assets/source-house-a15'
CACHE.mkdir(parents=True,exist_ok=True);OUT.mkdir(exist_ok=True);S=requests.Session();S.headers['User-Agent']='ElyFarm architectural review'
def get(url):
 r=S.get(url,timeout=75);r.raise_for_status();return r.content
def fetch(meta,p):
 assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
 p.parent.mkdir(parents=True,exist_ok=True)
 if p.exists() and hashlib.md5(p.read_bytes()).hexdigest()==meta['md5']:return
 b=get(meta['url']);assert len(b)==meta['size'] and hashlib.md5(b).hexdigest()==meta['md5'];p.write_bytes(b);print('VERIFIED',p.name,len(b),flush=True)
names=['sofa_03','sofa_02','gallinera_chair','modern_coffee_table_01','mid_century_lounge_chair','dining_table','dining_chair_02','old_bed_frame','modern_wooden_cabinet','wooden_bookshelf_worn','metal_office_desk','desk_lamp_arm_01','electric_stove','vintage_microwave','worn_metal_rack','modern_ceiling_lamp_01','book_encyclopedia_set_01']
assets=json.loads(get('https://api.polyhaven.com/assets?t=models'));manifest={}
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
