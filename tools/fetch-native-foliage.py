from pathlib import Path
import json, urllib.request, hashlib
from PIL import Image, ImageChops
root=Path(__file__).resolve().parents[1]
cache=root/'assets/foliage-cache'
out=root/'assets/source-foliage'
cache.mkdir(parents=True,exist_ok=True);out.mkdir(parents=True,exist_ok=True)
headers={'User-Agent':'ElyFarm/0.3 (https://github.com/czejeje-zeft/ely-farm; native landscape)'}
def get(url):
    with urllib.request.urlopen(urllib.request.Request(url,headers=headers),timeout=90) as r:return r.read()
def fetch(meta,dst):
    assert meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/')
    dst.parent.mkdir(parents=True,exist_ok=True)
    if dst.exists() and hashlib.md5(dst.read_bytes()).hexdigest()==meta['md5']:return
    b=get(meta['url']);assert len(b)==meta['size'] and hashlib.md5(b).hexdigest()==meta['md5'],dst
    dst.write_bytes(b)
    print('Verified',dst.name,len(b),flush=True)
manifest={}
for name,alpha_key,author in [('island_tree_02','leaves_alpha','Rob Tuytel and Rico Cilliers'),('grass_medium_01','Alpha','Rico Cilliers and Rob Tuytel')]:
    folder=cache/name;folder.mkdir(exist_ok=True)
    meta=json.loads(get('https://api.polyhaven.com/files/'+name))
    gltf=meta['gltf']['1k']['gltf']
    source=folder/(name+'_1k.gltf');fetch(gltf,source)
    for path,dep in gltf['include'].items():fetch(dep,folder/path)
    alpha=meta[alpha_key]['1k']['png'];alpha_path=folder/'alpha.png';fetch(alpha,alpha_path)
    d=json.loads(source.read_text())
    for material in d['materials']:
        if material.get('alphaMode')=='BLEND':
            image_index=d['textures'][material['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
            old=folder/d['images'][image_index]['uri']
            color=Image.open(old).convert('RGB');a=Image.open(alpha_path).convert('L').resize(color.size)
            # Preserve original atlas color and combine the official separate opacity map.
            # Dilate RGB only beneath transparent pixels before texture mipmapping.
            valid=a.point(lambda x:255 if x>24 else 0);rgb=color
            for _ in range(10):
                oldmask=valid.copy();oldrgb=rgb.copy()
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    neighbor=ImageChops.offset(oldmask,dx,dy)
                    select=ImageChops.multiply(ImageChops.invert(valid),neighbor)
                    rgb.paste(ImageChops.offset(oldrgb,dx,dy),(0,0),select)
                    valid=ImageChops.lighter(valid,select)
            rgb.putalpha(a);target=old.with_suffix('.png');rgb.save(target)
            d['images'][image_index]['uri']=str(target.relative_to(folder)).replace('\\','/')
            d['images'][image_index]['mimeType']='image/png'
            material['alphaMode']='MASK';material['alphaCutoff']=.35
    (folder/'masked.gltf').write_text(json.dumps(d),encoding='utf-8')
    manifest[name]={'author':author,'license':'CC0','source':'https://polyhaven.com/a/'+name,'files':{name+'_1k.gltf':gltf['md5'],**{k:v['md5'] for k,v in gltf['include'].items()},'alpha.png':alpha['md5']}}
# Far LOD crop from the official Grass Medium 01 alpha atlas, separate UVs.
atlas=cache/'grass_medium_01'/'textures'/'grass_medium_01_diff_1k.png'
Image.open(atlas).convert('RGBA').crop((190,772,515,910)).save(out/'grass-far.png')
(out/'sources.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
