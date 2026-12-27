from pathlib import Path
import json,urllib.request,hashlib,io
from PIL import Image,ImageChops
root=Path(__file__).resolve().parents[1]
out=root/'assets/source-courtyard-plants';out.mkdir(parents=True,exist_ok=True)
headers={'User-Agent':'ElyFarm/0.3 (https://github.com/czejeje-zeft/ely-farm; courtyard assets)'}
def get(url):
    with urllib.request.urlopen(urllib.request.Request(url,headers=headers),timeout=35) as r:return r.read()
def asset_bytes(meta):
    assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
    data=get(meta['url']);assert len(data)==meta['size'] and hashlib.md5(data).hexdigest()==meta['md5']
    return data
manifest={}
for name in ['flower_gazania','flower_ursinia','nettle_plant','fern_02']:
    meta=json.loads(get('https://api.polyhaven.com/files/'+name));info=json.loads(get('https://api.polyhaven.com/info/'+name))
    color=meta['Diffuse']['1k']['jpg'];alpha=meta['Alpha']['1k']['png']
    rgb=Image.open(io.BytesIO(asset_bytes(color))).convert('RGB')
    a=Image.open(io.BytesIO(asset_bytes(alpha))).convert('L').resize(rgb.size)
    valid=a.point(lambda x:255 if x>24 else 0)
    for _ in range(10):
        mask=valid.copy();oldrgb=rgb.copy()
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
            neighbor=ImageChops.offset(mask,dx,dy)
            select=ImageChops.multiply(ImageChops.invert(valid),neighbor)
            rgb.paste(ImageChops.offset(oldrgb,dx,dy),(0,0),select)
            valid=ImageChops.lighter(valid,select)
    rgb.putalpha(a);p=out/(name+'.png');rgb.save(p)
    manifest[name]={'source':'https://polyhaven.com/a/'+name,'authors':info.get('authors',{}),'license':'CC0','diffuse_md5':color['md5'],'alpha_md5':alpha['md5'],'derived_sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':p.stat().st_size}
    print('Verified diffuse + alpha mask',name,p.stat().st_size,flush=True)
(out/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
