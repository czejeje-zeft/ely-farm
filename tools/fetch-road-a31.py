"""Download only the declared CC0 asphalt material texture maps, preserve provenance."""
from pathlib import Path
import requests, hashlib,json
from PIL import Image
root=Path(__file__).resolve().parents[1];out=root/'assets/source-road-a31';dest=root/'native/assets/generated/road-a31'
out.mkdir(parents=True,exist_ok=True);dest.mkdir(parents=True,exist_ok=True)
api='https://api.polyhaven.com/files/asphalt_01';info=requests.get(api,timeout=30);info.raise_for_status();maps=info.json()
manifest={'source':'https://polyhaven.com/a/asphalt_01','provider':'Poly Haven','license':'CC0','asset':'asphalt_01','width_m':2,'maps':[]}
for key,target in [('Diffuse','asphalt-diffuse.jpg'),('nor_gl','asphalt-nor_gl.jpg'),('Rough','asphalt-rough.jpg')]:
    data=maps[key]['1k']['jpg'];url=data['url'];r=requests.get(url,timeout=90);r.raise_for_status()
    b=r.content;assert b[:2]==b'\xff\xd8',url
    assert hashlib.md5(b).hexdigest()==data['md5'],url
    p=out/target;p.write_bytes(b);im=Image.open(p);im.verify();(dest/target).write_bytes(b)
    manifest['maps'].append({'map':key,'file':target,'source':url,'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b)})
(out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf8')
print('A31_ROAD_SOURCE_OK',[(a['file'],a['bytes']) for a in manifest['maps']])
