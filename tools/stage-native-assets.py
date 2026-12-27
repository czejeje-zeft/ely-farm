
from pathlib import Path
import json, shutil, hashlib, struct
from PIL import Image, ImageChops
root=Path(__file__).resolve().parents[1]
out=root/'native/assets/generated'
terrain=out/'terrain'
terrain.mkdir(parents=True,exist_ok=True)
names=['lawn_v5_diff.jpg','lawn_v5_normal.jpg','lawn_v5_rough.jpg','field_diff.jpg','field_nor_gl.jpg','field_rough.jpg','grass_diff.jpg']
manifest={}
for name in names:
    source=root/'dist/textures'/name
    target=terrain/name
    shutil.copyfile(source,target)
    manifest[name]={'source':str(source.relative_to(root)).replace('\\','/'),'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'size':target.stat().st_size}
    # Godot creates .import files on the first import. Re-run this staging
    # command afterward to enable mipmaps and correct normal-map detection.
    imp=target.with_suffix(target.suffix+'.import')
    if imp.exists():
        t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
        if 'normal' in name or 'nor_gl' in name:t=t.replace('compress/normal_map=0','compress/normal_map=1')
        imp.write_text(t,encoding='utf-8')

# Real scanned/photo-textured Bermuda grass model (Poly Haven, Rico Cilliers, CC0).
scan=out/'grass-scan';scan.mkdir(exist_ok=True)
for name in ['turf.bin','turf.json','grass_bermuda_01_diff_1k.png','grass_bermuda_01_nor_gl_1k.jpg']:
    source=root/'dist/models'/name;target=scan/name
    if name.endswith('.png'):
        # Alpha-bleed padding: preserve the photographed silhouette exactly but
        # fill RGB under its transparent edge to prevent black mipmap fringes.
        im=Image.open(source).convert('RGBA')
        alpha=im.getchannel('A'); mask=alpha.point(lambda v:255 if v>12 else 0)
        rgb=im.convert('RGB')
        for _ in range(8):
            old=mask.copy(); old_rgb=rgb.copy()
            for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                neighbor=ImageChops.offset(old,dx,dy)
                fill=ImageChops.multiply(ImageChops.invert(mask),neighbor)
                rgb.paste(ImageChops.offset(old_rgb,dx,dy),(0,0),fill)
                mask=ImageChops.lighter(mask,fill)
        rgb.putalpha(alpha);rgb.save(target)
        assert Image.open(target).getchannel('A').tobytes()==alpha.tobytes()
    else:shutil.copyfile(source,target)
    manifest[name]={'source':str(source.relative_to(root)).replace('\\','/'),'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'size':target.stat().st_size,'credit':'Poly Haven grass_bermuda_01, Rico Cilliers, CC0'}
    imp=target.with_suffix(target.suffix+'.import')
    if imp.exists():
        t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
        if 'nor_gl' in name:t=t.replace('compress/normal_map=0','compress/normal_map=1')
        if name.endswith('.png'):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true')
        imp.write_text(t,encoding='utf-8')
# Material library: 1K physically scaled photographic scans, kept apart from
# the browser runtime. All source bytes are verified against Poly Haven metadata.
source_materials=root/'assets/source-materials'
if (source_materials/'manifest.json').exists():
    scan_manifest=json.loads((source_materials/'manifest.json').read_text(encoding='utf-8'))
    for asset,info in scan_manifest.items():
        dst=out/'terrain-scans'/asset;dst.mkdir(parents=True,exist_ok=True)
        for key,data in info['maps'].items():
            source=source_materials/data['path']
            assert hashlib.md5(source.read_bytes()).hexdigest()==data['md5']
            target=dst/(key.lower()+'.jpg');shutil.copyfile(source,target)
            imp=target.with_suffix(target.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
                if key=='nor_gl':t=t.replace('compress/normal_map=0','compress/normal_map=1')
                imp.write_text(t,encoding='utf-8')
raw=(root/'dist/data.js').read_text(encoding='utf-8').strip()
plan=json.loads(raw.removeprefix('export default ').rstrip(';'))
assert len(plan['points'])==171
(out/'world-plan.json').write_text(json.dumps(plan,ensure_ascii=False),encoding='utf-8')
(out/'asset-manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
# Native free-roam world uses the verified lightweight source GLBs. Original
# full-detail assets stay in dist/models/v5 and dist/models/upgrade.
world=out/'world';world.mkdir(exist_ok=True)
models=world/'models';models.mkdir(exist_ok=True)
for name in ['home','greenhouse','farm','cow','sheep','duck','hen','goose','turkey','tractor','banana','bamboo','palm','corn']:
    source=root/'dist/models/preview-candidate'/(name+'.glb')
    raw_glb=source.read_bytes()
    js_len=struct.unpack_from('<I',raw_glb,12)[0]
    doc=json.loads(raw_glb[20:20+js_len])
    bin_chunk=raw_glb[20+js_len:]
    if 'EXT_mesh_gpu_instancing' not in doc.get('extensionsUsed',[]):
        shutil.copyfile(source,models/(name+'.glb'))
        continue
    binary=bin_chunk[8:]
    def read_accessor(idx):
        a=doc['accessors'][idx];v=doc['bufferViews'][a['bufferView']]
        assert a['componentType'] in (5126,5122) and not a.get('sparse')
        width={'VEC3':3,'VEC4':4}[a['type']]
        start=v.get('byteOffset',0)+a.get('byteOffset',0)
        fmt='f' if a['componentType']==5126 else 'h'
        stride=v.get('byteStride',width*struct.calcsize(fmt))
        result=[struct.unpack_from('<'+fmt*width,binary,start+k*stride) for k in range(a['count'])]
        if fmt=='h' and a.get('normalized'):result=[tuple(max(-1.0,x/32767.0) for x in row) for row in result]
        return result
    groups={}
    for i,node in enumerate(doc['nodes']):
        ext=node.get('extensions',{}).pop('EXT_mesh_gpu_instancing',None)
        if not ext:continue
        node['name']='batch_%03d'%i
        attrs=ext['attributes']
        assert set(attrs)=={'TRANSLATION','ROTATION','SCALE'}
        groups[node['name']]=list(zip(read_accessor(attrs['TRANSLATION']),read_accessor(attrs['ROTATION']),read_accessor(attrs['SCALE'])))
        if not node['extensions']:node.pop('extensions')
    for key in ['extensionsUsed','extensionsRequired']:
        if key in doc:
            doc[key]=[x for x in doc[key] if x!='EXT_mesh_gpu_instancing']
            if not doc[key]:doc.pop(key)
    js=json.dumps(doc,separators=(',',':')).encode()
    js+=b' '*((-len(js))%4)
    result=struct.pack('<4sII',b'glTF',2,20+len(js)+len(bin_chunk))+struct.pack('<I4s',len(js),b'JSON')+js+bin_chunk
    (models/(name+'.glb')).write_bytes(result)
    (models/(name+'-instances.json')).write_text(json.dumps(groups,separators=(',',':')),encoding='utf-8')
    print('Preserved GPU instance transforms:',name,sum(map(len,groups.values())))
for name,source in {
    'ground-real.jpg':root/'dist/ground-real.jpg','denah.png':root/'dist/denah.png',
    'surround.jpg':root/'dist/textures/surround_diff.jpg',
    'tree-photo.png':root/'dist/models/tree-photo.png','tree-photo2.png':root/'dist/models/tree-photo2.png',
    'water-normal.png':root/'dist/textures/water-normal.png',
    'animal-sites.json':root/'animal-sites.json','special-sites.json':root/'special-sites.json'
}.items():
    target=world/name;shutil.copyfile(source,target)
    imp=target.with_suffix(target.suffix+'.import')
    if imp.exists():
        t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
        if name.startswith('tree-photo'):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true')
        imp.write_text(t,encoding='utf-8')
crop_raw=(root/'dist/crops-v4.js').read_text(encoding='utf-8').strip()
crop_sites=json.loads(crop_raw.removeprefix('export default ').rstrip(';'))
assert len(crop_sites)==14805
(world/'crop-sites.json').write_text(json.dumps(crop_sites,separators=(',',':')),encoding='utf-8')
assert len(json.loads((world/'animal-sites.json').read_text(encoding='utf-8')))==206
print('Native asset staging:',len(names),'source textures; canonical plant sites:',len(plan['points']),'; animals:',206,'; world GLBs:',14)

