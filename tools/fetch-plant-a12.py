"""Acquire official CC0 Poly Haven botanical models and their dependency maps.
No model is promoted in the game by this pipeline. Preserve source filenames,
verify every service-provided checksum, record full provenance and pack alpha
only where necessary.
"""
from pathlib import Path
import json,hashlib,requests
from PIL import Image,ImageChops
ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/'assets/foliage-cache/plant-a12'
OUT=ROOT/'assets/source-plant-a12'
CACHE.mkdir(parents=True,exist_ok=True);OUT.mkdir(parents=True,exist_ok=True)
S=requests.Session();S.headers['User-Agent']='ElyFarm native botanical QA'
def get(url):
 r=S.get(url,timeout=60);r.raise_for_status();return r.content
def fetch(meta,p):
 assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
 p.parent.mkdir(parents=True,exist_ok=True)
 if p.exists() and hashlib.md5(p.read_bytes()).hexdigest()==meta['md5']:return
 b=get(meta['url'])
 assert len(b)==meta['size'] and hashlib.md5(b).hexdigest()==meta['md5'],(p,len(b))
 p.write_bytes(b);print('VERIFIED',p.name,len(b),flush=True)
names=['grass_bermuda_01','grass_medium_02','anthurium_botany_01','calathea_orbifolia_01','shrub_04']
assets=json.loads(get('https://api.polyhaven.com/assets?t=models'));manifest={}
for name in names:
 folder=CACHE/name;folder.mkdir(exist_ok=True)
 meta=json.loads(get('https://api.polyhaven.com/files/'+name))
 g=meta['gltf']['1k']['gltf'];filename=name+'_1k.gltf'
 fetch(g,folder/filename)
 for path,dep in g.get('include',{}).items():fetch(dep,folder/path)
 document=json.loads((folder/filename).read_text())
 sources={filename:{'md5':g['md5'],'bytes':g['size'],'url':g['url']}}
 for k,v in g.get('include',{}).items():sources[k]={'md5':v['md5'],'bytes':v['size'],'url':v['url']}
 for mat in document.get('materials',[]):
  if mat.get('alphaMode') not in ['BLEND','MASK'] and name!='grass_bermuda_01':continue
  idx=document['textures'][mat['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
  old=folder/document['images'][idx]['uri'];im=Image.open(old)
  if im.mode=='RGBA' and im.getchannel('A').getextrema()[0]<255:
   mat['alphaMode']='MASK';mat['alphaCutoff']=.32;mat['doubleSided']=True;continue
  md=meta['Alpha']['1k']['png'];fetch(md,folder/'alpha.png')
  sources['alpha.png']={'md5':md['md5'],'bytes':md['size'],'url':md['url']}
  alpha=Image.open(folder/'alpha.png').convert('L').resize(im.size);rgb=im.convert('RGB')
  valid=alpha.point(lambda x:255 if x>20 else 0)
  for _ in range(12):
   oldmask=valid.copy();oldrgb=rgb.copy()
   for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
    neighbor=ImageChops.offset(oldmask,dx,dy);select=ImageChops.multiply(ImageChops.invert(valid),neighbor)
    rgb.paste(ImageChops.offset(oldrgb,dx,dy),(0,0),select);valid=ImageChops.lighter(valid,select)
  rgb.putalpha(alpha);dest=old.with_suffix('.png');rgb.save(dest)
  document['images'][idx]['uri']=dest.relative_to(folder).as_posix();document['images'][idx]['mimeType']='image/png'
  mat['alphaMode']='MASK';mat['alphaCutoff']=.32;mat['doubleSided']=True
 (folder/'masked.gltf').write_text(json.dumps(document))
 tris=[]
 for mesh in document['meshes']:
  tris.append({'name':mesh.get('name'),'triangles':sum(document['accessors'][p['indices']]['count']//3 for p in mesh['primitives'])})
 manifest[name]={'name':assets[name]['name'],'authors':assets[name].get('authors'),'license':'CC0','source':'https://polyhaven.com/a/'+name,'files':sources,'source_meshes':tris,'node_count':len(document['nodes']),'materials':[(x.get('name'),x.get('alphaMode','OPAQUE')) for x in document['materials']]}
 print('BOTANICAL_SOURCE',name,manifest[name]['source_meshes'],manifest[name]['materials'],flush=True)
(OUT/'source-manifest.json').write_text(json.dumps(manifest,indent=2))
