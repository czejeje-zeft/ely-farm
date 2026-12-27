from pathlib import Path
import requests,hashlib,json,cv2,numpy as np
out=Path('assets/source-courtyard-a23');p=out/'manifest.json';m=json.loads(p.read_text());k='pretoria_gardens';v=requests.get('https://api.polyhaven.com/files/'+k,timeout=20).json()['hdri']['2k']['hdr'];r=requests.get(v['url'],timeout=35);r.raise_for_status();assert len(r.content)==v['size'] and hashlib.md5(r.content).hexdigest()==v['md5']
f=out/'courtyard-sky.hdr';f.write_bytes(r.content);rec={'file':f.name,'url':v['url'],'md5':v['md5'],'sha256':hashlib.sha256(r.content).hexdigest(),'bytes':len(r.content),'license':'CC0','source':'https://polyhaven.com/a/'+k}
m['files']=[x for x in m['files'] if x['file']!=f.name]+[rec]
img=cv2.imread(str(f),cv2.IMREAD_UNCHANGED);l=img.max(axis=2);y,x=np.unravel_index(np.argmax(l),l.shape);m['sky_source']={**rec,'brightest_pixel_uv':[x/l.shape[1],y/l.shape[0]],'source_dimensions':[l.shape[1],l.shape[0]]}
p.write_text(json.dumps(m,indent=2)+'\n');print(m['sky_source'])
