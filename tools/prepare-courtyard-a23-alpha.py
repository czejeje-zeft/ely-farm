from pathlib import Path
from PIL import Image
from scipy.ndimage import distance_transform_edt
import hashlib,json,requests,numpy as np
out=Path('assets/source-courtyard-a23');cache=Path.home()/'ely-farm-tools/courtyard-a23/flower_gazania';source=out/'source-manifest.json'
m=json.loads(source.read_text());j=json.loads((cache/'flower_gazania_1k.gltf').read_text());d=requests.get('https://api.polyhaven.com/files/flower_gazania',timeout=20).json()['Alpha']['1k'];a=d.get('png') or d['jpg']
r=requests.get(a['url'],timeout=40);r.raise_for_status();assert len(r.content)==a['size'] and hashlib.md5(r.content).hexdigest()==a['md5']
p=cache/('official-alpha.'+a['url'].split('.')[-1]);p.write_bytes(r.content)
q=next(v for v in m if v['asset']=='flower_gazania');q['files']=[v for v in q['files'] if v['file']!=p.name]+[{'file':p.name,'url':a['url'],'md5':a['md5'],'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':p.stat().st_size}]
for i in j['images']:
 if '_diff' not in i['uri']:continue
 old=cache/i['uri'];rgb=np.array(Image.open(old).convert('RGB'));mask=np.array(Image.open(p).convert('L').resize((rgb.shape[1],rgb.shape[0])));opaque=mask>220
 ix=distance_transform_edt(~opaque,return_distances=False,return_indices=True);rgb[~opaque]=rgb[tuple(ix[:,~opaque])];dest=old.with_suffix('.png');Image.fromarray(np.dstack([rgb,mask])).save(dest,optimize=True);i['uri']=dest.relative_to(cache).as_posix();i['mimeType']='image/png'
for mat in j['materials']:mat['alphaMode']='MASK';mat['alphaCutoff']=.34;mat['doubleSided']=True
(cache/'masked.gltf').write_text(json.dumps(j));source.write_text(json.dumps(m,indent=2)+'\n')
