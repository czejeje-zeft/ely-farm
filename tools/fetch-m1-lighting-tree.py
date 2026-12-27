from pathlib import Path
import json,urllib.request,hashlib
from PIL import Image, ImageChops
root=Path(__file__).resolve().parents[1]
cache=root/'assets/foliage-cache'; out=root/'assets/source-lighting'
cache.mkdir(exist_ok=True);out.mkdir(exist_ok=True)
headers={'User-Agent':'ElyFarm/0.4 (https://github.com/czejeje-zeft/ely-farm; environment lookdev)'}
def read(url):
    with urllib.request.urlopen(urllib.request.Request(url,headers=headers),timeout=120) as f:return f.read()
def fetch(meta,dst):
    assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
    dst.parent.mkdir(parents=True,exist_ok=True)
    if not dst.exists() or hashlib.md5(dst.read_bytes()).hexdigest()!=meta['md5']:
        b=read(meta['url']);assert len(b)==meta['size'] and hashlib.md5(b).hexdigest()==meta['md5'];dst.write_bytes(b)
    print('VERIFIED',dst.name,meta['size'],flush=True)
    return {'file':dst.name,'md5':meta['md5'],'sha256':hashlib.sha256(dst.read_bytes()).hexdigest(),'size':meta['size']}
manifest={}
for name in ['overcast_soil','rainforest_trail']:
    d=json.loads(read('https://api.polyhaven.com/files/'+name))
    record=fetch(d['hdri']['2k']['hdr'],out/(name+'.hdr'))
    manifest[name]={'source':'https://polyhaven.com/a/'+name,'license':'CC0','map':record}
(out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
# For independent review only: broadleaf model, explicitly not a fruit-tree species.
name='tree_small_02'
folder=cache/name;folder.mkdir(exist_ok=True)
d=json.loads(read('https://api.polyhaven.com/files/'+name));g=d['gltf']['1k']['gltf']
source=folder/(name+'.gltf');fetch(g,source)
files={}
for rel,meta in g['include'].items():files[rel]=fetch(meta,folder/rel)
alpha_key=next((k for k in d if 'leaves_alpha' in k.lower()),None)
assert alpha_key, list(d)
alpha=folder/'alpha.png';files['alpha.png']=fetch(d[alpha_key]['1k']['png'],alpha)
doc=json.loads(source.read_text())
for material in doc['materials']:
    if 'leaves' not in material['name'].lower():continue
    ii=doc['textures'][material['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
    prev=folder/doc['images'][ii]['uri'];rgb=Image.open(prev).convert('RGB');a=Image.open(alpha).convert('L').resize(rgb.size)
    valid=a.point(lambda v:255 if v>12 else 0)
    for _ in range(8):
        old=valid.copy();oldrgb=rgb.copy()
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
            neighbor=ImageChops.offset(old,dx,dy);sel=ImageChops.multiply(ImageChops.invert(valid),neighbor)
            rgb.paste(ImageChops.offset(oldrgb,dx,dy),(0,0),sel);valid=ImageChops.lighter(valid,sel)
    rgb.putalpha(a);target=prev.with_suffix('.png');rgb.save(target)
    doc['images'][ii]['uri']=str(target.relative_to(folder)).replace('\\','/')
    doc['images'][ii]['mimeType']='image/png'
    material['alphaMode']='MASK';material['alphaCutoff']=.33
(folder/'masked.gltf').write_text(json.dumps(doc))
(folder/'source.json').write_text(json.dumps({'author':'Rico Cilliers','source':'https://polyhaven.com/a/'+name,'license':'CC0','files':files},indent=2))
print('LOOKDEV_SOURCE_READY')
