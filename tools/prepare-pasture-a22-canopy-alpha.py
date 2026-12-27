from pathlib import Path
import requests,json,hashlib
from PIL import Image
import numpy as np
from scipy.ndimage import distance_transform_edt
C=Path.home()/'ely-farm-tools/pasture-a22';O=Path('assets/source-pasture-a22');m=json.loads((O/'manifest.json').read_text());s=requests.Session();s.headers['User-Agent']='Ely Farm material inspection'
for key in ['jacaranda_tree','fern_02','shrub_04']:
 folder=C/key;g=json.loads((folder/(key+'_1k.gltf')).read_text());r=s.get('https://api.polyhaven.com/files/'+key,timeout=25);r.raise_for_status();data=r.json()
 print(key,'alpha keys',[k for k in data if 'alpha' in k.lower()],'nodes',[(n.get('name'),n.get('mesh')) for n in g['nodes']][:12],flush=True)
 for name in [k for k in data if 'alpha'in k.lower()]:
  meta=data[name]['1k'].get('png') or data[name]['1k'].get('jpg')
  if not meta:continue
  p=folder/(name+'-source.'+meta['url'].split('.')[-1]);rr=s.get(meta['url'],timeout=40);rr.raise_for_status();assert len(rr.content)==meta['size'] and hashlib.md5(rr.content).hexdigest()==meta['md5'];p.write_bytes(rr.content)
  source=next(q for q in m['sources'] if q['model']==key);source['files'].append({'file':p.name,'url':meta['url'],'md5':meta['md5'],'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':p.stat().st_size})
  # Associate alpha with leaf/base diffuse by URI, never use guessed colour-key transparency.
  candidates=[im for im in g['images'] if 'diff' in im.get('uri','') and ('leaves' in im.get('uri','') if key=='jacaranda_tree' else True)]
  for im in candidates:
   color=folder/im['uri'];rgb=np.asarray(Image.open(color).convert('RGB'));a=np.asarray(Image.open(p).convert('L').resize((rgb.shape[1],rgb.shape[0])));mask=a>210;ix=distance_transform_edt(~mask,return_distances=False,return_indices=True);padded=rgb.copy();padded[~mask]=rgb[tuple(ix[:,~mask])];dest=color.with_suffix('.png');Image.fromarray(np.dstack([padded,a])).save(dest,optimize=True)
   im['uri']=str(dest.relative_to(folder)).replace('\\','/');im['mimeType']='image/png'
 for mat in g['materials']:
  if mat.get('alphaMode')=='BLEND':mat['alphaMode']='MASK';mat['alphaCutoff']=.34
 (folder/'masked.gltf').write_text(json.dumps(g),encoding='utf-8')
(O/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8')
