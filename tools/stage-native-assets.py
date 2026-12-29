
from pathlib import Path
import json, shutil, hashlib, struct
from PIL import Image, ImageChops, ImageDraw, ImageFilter

# Preserve mtime and cached native imports when source bytes genuinely did not
# change. Large GLBs are compared in streaming blocks, not copied repeatedly.
import filecmp, io
staging_stats={'copied_or_written':0,'unchanged':0}
def copy_changed(source,target):
    source,target=Path(source),Path(target)
    if target.exists() and filecmp.cmp(source,target,shallow=False):
        staging_stats['unchanged']+=1;return target
    shutil.copyfile(source,target);staging_stats['copied_or_written']+=1;return target
def bytes_changed(target,content):
    target=Path(target)
    if target.exists() and target.stat().st_size==len(content) and target.read_bytes()==content:
        staging_stats['unchanged']+=1;return
    target.write_bytes(content);staging_stats['copied_or_written']+=1
def text_changed(target,content):
    target=Path(target)
    if target.exists() and target.read_text(encoding='utf-8')==content:
        staging_stats['unchanged']+=1;return
    target.write_text(content,encoding='utf-8');staging_stats['copied_or_written']+=1
def image_changed(im,target):
    data=io.BytesIO();im.save(data,format=Image.registered_extensions()[Path(target).suffix.lower()]);bytes_changed(target,data.getvalue())
root=Path(__file__).resolve().parents[1]
out=root/'native/assets/generated'
terrain=out/'terrain'
terrain.mkdir(parents=True,exist_ok=True)
names=['lawn_v5_diff.jpg','lawn_v5_normal.jpg','lawn_v5_rough.jpg','field_diff.jpg','field_nor_gl.jpg','field_rough.jpg','grass_diff.jpg']
manifest={}
for name in names:
    source=root/'dist/textures'/name
    target=terrain/name
    copy_changed(source,target)
    manifest[name]={'source':str(source.relative_to(root)).replace('\\','/'),'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'size':target.stat().st_size}
    # Godot creates .import files on the first import. Re-run this staging
    # command afterward to enable mipmaps and correct normal-map detection.
    imp=target.with_suffix(target.suffix+'.import')
    if imp.exists():
        t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
        if 'normal' in name or 'nor_gl' in name:t=t.replace('compress/normal_map=0','compress/normal_map=1')
        text_changed(imp,t)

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
        rgb.putalpha(alpha);image_changed(rgb,target)
        assert Image.open(target).getchannel('A').tobytes()==alpha.tobytes()
    else:copy_changed(source,target)
    manifest[name]={'source':str(source.relative_to(root)).replace('\\','/'),'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'size':target.stat().st_size,'credit':'Poly Haven grass_bermuda_01, Rico Cilliers, CC0'}
    imp=target.with_suffix(target.suffix+'.import')
    if imp.exists():
        t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
        if 'nor_gl' in name:t=t.replace('compress/normal_map=0','compress/normal_map=1')
        if name.endswith('.png'):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true')
        text_changed(imp,t)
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
            target=dst/(key.lower()+'.jpg');copy_changed(source,target)
            imp=target.with_suffix(target.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
                if key=='nor_gl':t=t.replace('compress/normal_map=0','compress/normal_map=1')
                text_changed(imp,t)
raw=(root/'dist/data.js').read_text(encoding='utf-8').strip()
plan=json.loads(raw.removeprefix('export default ').rstrip(';'))
assert len(plan['points'])==171
text_changed(out/'world-plan.json',json.dumps(plan,ensure_ascii=False))
text_changed(out/'asset-manifest.json',json.dumps(manifest,indent=2))
# Native free-roam world uses the verified lightweight source GLBs. Original
# full-detail assets stay in dist/models/v5 and dist/models/upgrade.
world=out/'world';world.mkdir(exist_ok=True)
models=world/'models';models.mkdir(exist_ok=True)
for name in ['home','greenhouse','farm','cow','sheep','duck','hen','goose','turkey','tractor','banana','bamboo','palm','corn']:
    source=root/'dist/models/preview-candidate'/(name+'.glb')
    if name=='home' and (root/'assets/source-architecture/home-courtyard.glb').exists():source=root/'assets/source-architecture/home-courtyard.glb'
    raw_glb=source.read_bytes()
    js_len=struct.unpack_from('<I',raw_glb,12)[0]
    doc=json.loads(raw_glb[20:20+js_len])
    bin_chunk=raw_glb[20+js_len:]
    if 'EXT_mesh_gpu_instancing' not in doc.get('extensionsUsed',[]):
        copy_changed(source,models/(name+'.glb'))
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
    bytes_changed(models/(name+'.glb'),result)
    text_changed(models/(name+'-instances.json'),json.dumps(groups,separators=(',',':')))
    print('Preserved GPU instance transforms:',name,sum(map(len,groups.values())))
# Archive source garage is an individual M1 candidate; canonical base stays 12Ãƒâ€”8 m.
garage_source=root/'dist/models/upgrade/garage_private_13x9_v2_1024px.glb'
garage_target=models/'garage-lookdev.glb'
if not garage_target.exists() or hashlib.sha256(garage_source.read_bytes()).digest()!=hashlib.sha256(garage_target.read_bytes()).digest():
    copy_changed(garage_source,garage_target)
for name,source in {
    'ground-real.jpg':root/'dist/ground-real.jpg','denah.png':root/'dist/denah.png','sky.hdr':root/'dist/textures/sky.hdr',
    'surround.jpg':root/'dist/textures/surround_diff.jpg',
    'tree-photo.png':root/'dist/models/tree-photo.png','tree-photo2.png':root/'dist/models/tree-photo2.png',
    'water-normal.png':root/'dist/textures/water-normal.png',
    'animal-sites.json':root/'animal-sites.json','special-sites.json':root/'special-sites.json'
}.items():
    target=world/name;copy_changed(source,target)
    imp=target.with_suffix(target.suffix+'.import')
    if imp.exists():
        t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
        if name.startswith('tree-photo'):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true')
        text_changed(imp,t)
crop_raw=(root/'dist/crops-v4.js').read_text(encoding='utf-8').strip()
crop_sites=json.loads(crop_raw.removeprefix('export default ').rstrip(';'))
assert len(crop_sites)==14805
text_changed(world/'crop-sites.json',json.dumps(crop_sites,separators=(',',':')))
assert len(json.loads((world/'animal-sites.json').read_text(encoding='utf-8')))==206
print('Native asset staging:',len(names),'source textures; canonical plant sites:',len(plan['points']),'; animals:',206,'; world GLBs:',14)


# Semantic vegetation mask: derive from canonical macro raster, then remove
# hardscape, buildings, ponds and non-grass planted rows. The map itself is unchanged.
mask_source=Image.open(root/'dist/ground-real.jpg').convert('RGB').resize((1600,1000))
mask=Image.new('L',mask_source.size)
mask.putdata([255 if g-r>=17 and g>=90 and g-b>=28 else 0 for r,g,b in mask_source.getdata()])
draw=ImageDraw.Draw(mask)
def clear_rect(x,z,w,h):
    draw.rectangle((int(x*4),int(z*4),int((x+w)*4),int((z+h)*4)),fill=0)
for x,z,w,h in [(0,0,400,5),(0,245,400,5),(0,0,5,250),(395,0,5,250),(122,26,15,9),(129,35,8,9),(130,50,12,8),(175,132,50,30),(320,25,40,30),(275,25,45,30),(147,82,16,20),(95,220,30,20),(137,177,14,20),(151,177,8,8),(151,187,6,6),(187,182,10,12),(198,182,6,6),(267,137,10,6),(242,190,5,3),(287,192,8,6),(327,192,6,5),(352,173,7,7),(362,173,6,7),(288,201,24,12),(329,201,17,12),(341,226,24,9),(243,132,15,14)]:
    clear_rect(x,z,w,h)
bedmask=Image.new('L',mask.size,0);bd=ImageDraw.Draw(bedmask)
for bed in plan['beds']:
    x,z,w,h=bed['x'],bed['y'],bed['w'],bed['h']
    clear_rect(x,z,w,h);bd.rectangle((int(x*4),int(z*4),int((x+w)*4),int((z+h)*4)),fill=255)
# Exact visible mulched bed outlines from original arch_v5.py garden patch
# design. Ground-cover exclusion is visual only, no canonical points moved.
for x,z,w,h in [(112.1,40.5,3.5,7.5),(112.3,23.3,3.5,8.8),(116.9,45.0,4.9,2.2),(126.4,47.5,3.4,1.8),(138.0,30,2.7,12),(117.0,51.8,3.5,2.8),(124.8,52.2,4.1,3.8)]:
    bounds=(int(x*4),int(z*4),int((x+w)*4),int((z+h)*4))
    draw.ellipse(bounds,fill=0);bd.ellipse(bounds,fill=255)
# Structural deck/return stairs and conservative clearance around original
# irregular stepping stone centerline (arch_v5.py, no relocation).
for x,z,w,h in [(114,35,15,5.5),(122.7,40.5,6.3,5.2),(121.75,45.7,4.5,1.2)]:
    clear_rect(x,z,w,h);bd.rectangle((int(x*4),int(z*4),int((x+w)*4),int((z+h)*4)),fill=0)
for i in range(8):
    x,z=122.85,47.2+.85*i
    draw.ellipse(((x-1.08)*4,(z-.48)*4,(x+1.08)*4,(z+.48)*4),fill=0)
image_changed(bedmask.filter(ImageFilter.GaussianBlur(.75)),world/'bed-material-mask.png')
for x,z,kind,spacing,_ in crop_sites:
    if kind not in ('grass','solarforage','sela_feed'):
        r=1.15*4
        draw.ellipse((x*4-r,z*4-r,x*4+r,z*4+r),fill=0)
mask=mask.filter(ImageFilter.MinFilter(3))
image_changed(mask,world/'vegetation-mask.png')
# Baked soft canopy/contact shade for the Eco renderer. No expensive screen-space
# AO or shadow map is required; strong shadows remain reserved for Detail.
shade=Image.new('L',mask.size,0);sd=ImageDraw.Draw(shade)
for item in plan['points']:
    if item['category'] not in ('buah','kayu','naungan','sagu','bambu','pisang'):continue
    h={'kayu':15,'naungan':9.4,'sagu':9,'bambu':12,'pisang':3}.get(item['category'],6.8)
    r=float(item['r'])
    x=(item['x']+h*.43)*4;z=(item['y']-h*.60)*4
    sd.ellipse((x-r*4.5,z-r*3.9,x+r*4.5,z+r*3.9),fill=125)
    x=item['x']*4;z=item['y']*4
    sd.ellipse((x-r*2,z-r*2,x+r*2,z+r*2),fill=155)
for x,z,w,h in [(122,26,15,9),(129,35,8,9),(130,50,12,8),(175,132,50,30),(320,25,40,30),(275,25,45,30),(147,82,16,20),(137,177,14,20),(187,182,10,12),(267,137,10,6),(287,192,8,6),(327,192,6,5)]:
    sd.rectangle((int((x+1.5)*4),int((z-2)*4),int((x+w+2)*4),int((z+h)*4)),fill=130)
shade=shade.filter(ImageFilter.GaussianBlur(4.5));image_changed(shade,world/'canopy-shade.png')
# Tight omnidirectional contact occlusion separately from time-dependent canopy
# cast shade. This is an inexpensive baked ground AO proxy, NOT screen-space AO.
contact=Image.new('L',mask.size,0);cd=ImageDraw.Draw(contact)
for x,z,w,h in [(122,26,15,9),(129,35,8,9),(114,35,15,5.5),(122.7,40.5,6.3,5.2),(121.75,45.7,4.5,1.2),(130,50,12,8),(175,132,50,30),(320,25,40,30),(275,25,45,30),(147,82,16,20),(137,177,14,20),(187,182,10,12),(267,137,10,6),(287,192,8,6),(327,192,6,5)]:
    cd.rectangle(((x-.18)*4,(z-.18)*4,(x+w+.18)*4,(z+h+.18)*4),fill=235)
for point in plan['points']:
    if point['category'] in ('buah','kayu','naungan','sagu','bambu','pisang'):
        x,z=point['x'],point['y'];r=max(.3,min(.85,float(point['r'])*.13))
        cd.ellipse(((x-r)*4,(z-r)*4,(x+r)*4,(z+r)*4),fill=210)
for x,z,w,h in [(112.1,40.5,3.5,7.5),(112.3,23.3,3.5,8.8),(116.9,45.0,4.9,2.2),(126.4,47.5,3.4,1.8),(138.0,30,2.7,12),(117.0,51.8,3.5,2.8),(124.8,52.2,4.1,3.8)]:
    cd.ellipse((x*4,z*4,(x+w)*4,(z+h)*4),fill=145)
image_changed(contact.filter(ImageFilter.GaussianBlur(1.6)),world/'ground-contact.png')

# Reuse the existing, credited Poly Haven packed geometry as near-tree LODs.
# No copied web asset blobs in Git: these are derived during staging.
foliage=out/'foliage';foliage.mkdir(exist_ok=True)
for key in ['flower2','fern']:
    spec=json.loads((root/'dist/models'/(key+'.json')).read_text())
    for name in [key+'.json',key+'.bin']+list({t for d in spec for t in d['textures']}):
        source=root/'dist/models'/name
        target=foliage/name
        copy_changed(source,target)
        imp=target.with_suffix(target.suffix+'.import')
        if imp.exists():
            t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
            if 'nor_gl' in name:t=t.replace('compress/normal_map=0','compress/normal_map=1')
            if name.endswith('.png'):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true')
            text_changed(imp,t)
for name in ['tree-near.glb','grass-near.glb','grass-mid.glb','grass-far.png','sources.json','lod-report.json']:
    source=root/'assets/source-foliage'/name
    target=foliage/name
    assert source.exists(),source
    if not target.exists() or hashlib.sha256(target.read_bytes()).digest()!=hashlib.sha256(source.read_bytes()).digest():copy_changed(source,target)
    if name.endswith('.png'):
        imp=target.with_suffix(target.suffix+'.import')
        if imp.exists():
            old=imp.read_text(encoding='utf-8')
            t=old.replace('mipmaps/generate=false','mipmaps/generate=true').replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true')
            if t!=old:text_changed(imp,t)
print('Vegetation mask plus three native photo-textured foliage LODs, fern and flower source meshes staged.')

# Verified original alpha atlases for actual home garden instances.
plant_source=root/'assets/source-courtyard-plants';plant_target=out/'courtyard-plants';plant_target.mkdir(exist_ok=True)
plant_manifest=json.loads((plant_source/'manifest.json').read_text(encoding='utf-8'))
for asset,meta in plant_manifest.items():
    source=plant_source/(asset+'.png');target=plant_target/source.name
    assert hashlib.sha256(source.read_bytes()).hexdigest()==meta['derived_sha256']
    if not target.exists() or hashlib.sha256(target.read_bytes()).hexdigest()!=meta['derived_sha256']:copy_changed(source,target)
    imp=target.with_suffix(target.suffix+'.import')
    if imp.exists():
        old=imp.read_text(encoding='utf-8')
        t=old.replace('mipmaps/generate=false','mipmaps/generate=true').replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true')
        if t!=old:text_changed(imp,t)

# Material comparison: Grass005 is already the existing lawn diffuse/normal/
# roughness (confirmed exact hash). Stage its matching height, plus new Ground037.
ground_source=root/'assets/source-courtyard-ground'
ground_manifest=json.loads((ground_source/'manifest.json').read_text(encoding='utf-8'))
for asset,meta in ground_manifest.items():
    target_dir=out/'courtyard-ground'/asset;target_dir.mkdir(parents=True,exist_ok=True)
    for key,m in meta['maps'].items():
        source=root/m['repo_path'] if 'repo_path' in m else ground_source/m['path']
        assert hashlib.sha256(source.read_bytes()).hexdigest()==m['sha256']
        # Existing grass diffuse/normal/rough already staged in terrain/; no duplicate runtime.
        if asset=='Grass005' and key!='displacement':continue
        target=target_dir/(key+source.suffix.lower())
        if not target.exists() or hashlib.sha256(target.read_bytes()).hexdigest()!=m['sha256']:copy_changed(source,target)
        imp=target.with_suffix(target.suffix+'.import')
        if imp.exists():
            old=imp.read_text(encoding='utf-8');t=old.replace('mipmaps/generate=false','mipmaps/generate=true')
            if key=='nor_gl':t=t.replace('compress/normal_map=0','compress/normal_map=1')
            if t!=old:text_changed(imp,t)

# V9 exterior candidate is inspected in actual canonical location via
# --lookdev-v9; no default runtime replacement until visually reviewed.
candidate=root/'assets/source-architecture/home-v9-exterior-lookdev.glb'
if candidate.exists():
    target=models/'home-v9-exterior-lookdev.glb'
    if not target.exists() or hashlib.sha256(candidate.read_bytes()).digest()!=hashlib.sha256(target.read_bytes()).digest():copy_changed(candidate,target)

# Original botanical specimen candidates, independent of the released world.
botany=root/'assets/source-botany'
if (botany/'manifest.json').exists():
    bd=out/'botany';bd.mkdir(exist_ok=True)
    bm=json.loads((botany/'manifest.json').read_text(encoding='utf-8'))
    for sp in bm['specimens']:
        src=botany/sp['file']
        assert hashlib.sha256(src.read_bytes()).hexdigest()==sp['sha256']
        copy_changed(src,bd/sp['file'])
    pm=botany/'photo-material-manifest.json'
    if pm.exists():
        for sp in json.loads(pm.read_text(encoding='utf-8'))['derivatives']:
            src=botany/sp['file']
            assert hashlib.sha256(src.read_bytes()).hexdigest()==sp['sha256']
            copy_changed(src,bd/sp['file'])

# Independent HDRI weather candidates with official verified source metadata.
lighting=root/'assets/source-lighting'
if (lighting/'manifest.json').exists():
    target=out/'lighting';target.mkdir(exist_ok=True)
    for record in json.loads((lighting/'manifest.json').read_text(encoding='utf-8')).values():
        m=record['map'];source=lighting/m['file']
        assert hashlib.sha256(source.read_bytes()).hexdigest()==m['sha256']
        if not (target/m['file']).exists():copy_changed(source,target/m['file'])

# Independently inspected broadleaf tree candidate; not a fruit species proxy
# in the default world until its lookdev review passes.
tree_candidate=root/'assets/source-tree-candidate'
if (tree_candidate/'manifest.json').exists():
    target=out/'tree-candidates';target.mkdir(exist_ok=True)
    for r in json.loads((tree_candidate/'manifest.json').read_text(encoding='utf-8'))['lods']:
        source=tree_candidate/r['file']
        assert hashlib.sha256(source.read_bytes()).hexdigest()==r['sha256']
        if not (target/r['file']).exists():copy_changed(source,target/r['file'])


    impostors=tree_candidate/'impostor-manifest.json'
    if impostors.exists():
        target=out/'tree-candidates';target.mkdir(exist_ok=True)
        for r in json.loads(impostors.read_text(encoding='utf-8'))['cards']:
            src=tree_candidate/r['file']
            assert hashlib.sha256(src.read_bytes()).hexdigest()==r['sha256']
            dst=target/r['file'];copy_changed(src,dst)
            imp=dst.with_suffix(dst.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true').replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true')
                text_changed(imp,t)

# Verified photo PBR test maps for individual stone faces, timber and facade.
materials=root/'assets/source-house-materials'
if (materials/'manifest.json').exists():
    for key,record in json.loads((materials/'manifest.json').read_text(encoding='utf-8')).items():
        target=out/'house-materials'/key;target.mkdir(parents=True,exist_ok=True)
        for name,m in record['maps'].items():
            source=materials/key/m['file']
            assert hashlib.sha256(source.read_bytes()).hexdigest()==m['sha256']
            dst=target/m['file'];copy_changed(source,dst)
            imp=dst.with_suffix(dst.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
                if name=='nor_gl':t=t.replace('compress/normal_map=0','compress/normal_map=1')
                text_changed(imp,t)

# CC0 non-musical field rain loop for climate lookdev only.
audio_source=root/'assets/source-audio'
if (audio_source/'manifest.json').exists():
    target=out/'audio-candidate';target.mkdir(exist_ok=True)
    m=json.loads((audio_source/'manifest.json').read_text(encoding='utf-8'))
    src=audio_source/m['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==m['sha256']
    copy_changed(src,target/m['file'])

# Isolated interior door lookdev uses existing credited oak photo PBR.
doorlab=out/'door-lab';doorlab.mkdir(exist_ok=True)
for name in ['oak_diff.jpg','oak_nor_gl.jpg']:
    dst=doorlab/name;copy_changed(root/'dist/textures'/name,dst)
    imp=dst.with_suffix(dst.suffix+'.import')
    if imp.exists():
        t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
        if 'nor_gl' in name:t=t.replace('compress/normal_map=0','compress/normal_map=1')
        text_changed(imp,t)

# Independent clothed MakeHuman CC0 character source; no candidate avatar
# replaces current gameplay avatar until visual, animation and device gates pass.
human=root/'assets/source-human-candidate'
if (human/'manifest.json').exists():
    for mfile in ['manifest.json','manifest-detail.json','manifest-motion.json','manifest-first-person.json']:
        if not (human/mfile).exists():continue
        hm=json.loads((human/mfile).read_text(encoding='utf-8'))
        src=human/hm.get('file',hm.get('artifact'));assert hashlib.sha256(src.read_bytes()).hexdigest()==hm['sha256']
        target=out/'human-candidates';target.mkdir(exist_ok=True)
        copy_changed(src,target/src.name)


# A12 individual CC0 botanical candidates, never shipped until visual gate passes.
plant=root/'assets/source-plant-a12'
if (plant/'manifest.json').exists():
    pm=json.loads((plant/'manifest.json').read_text(encoding='utf-8'))
    target=out/'plant-a12';target.mkdir(exist_ok=True)
    for item in pm['files']:
        src=plant/item['file']
        assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(plant/'manifest.json',target/'manifest.json')


# Individually reviewed CC0 farm tools/workshop props, candidates only.
tools13=root/'assets/source-tools-a13'
if (tools13/'manifest.json').exists():
    tm=json.loads((tools13/'manifest.json').read_text(encoding='utf-8'))
    target=out/'tools-a13';target.mkdir(exist_ok=True)
    for item in tm['files']:
        src=tools13/item['file']
        assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(tools13/'manifest.json',target/'manifest.json')


# A14 nonmusical CC0 positional sound effects, separate candidate bus.
sfx14=root/'assets/source-sfx-a14'
if (sfx14/'manifest.json').exists():
    info=json.loads((sfx14/'manifest.json').read_text(encoding='utf-8'))
    target=out/'sfx-a14';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=sfx14/item['file']
        assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(sfx14/'manifest.json',target/'manifest.json')


# Measured house A15 proposal with separately verified materials/furniture.
house15=root/'assets/source-house-a15'
if (house15/'house-plan.json').exists():
    target=out/'house-a15';target.mkdir(exist_ok=True)
    copy_changed(house15/'house-plan.json',target/'house-plan.json')
    if (house15/'furniture/manifest.json').exists():
        fm=json.loads((house15/'furniture/manifest.json').read_text(encoding='utf-8'))
        dst=target/'furniture';dst.mkdir(exist_ok=True)
        for item in fm['files']:
            src=house15/'furniture'/item['file']
            assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
            copy_changed(src,dst/src.name)
        copy_changed(house15/'furniture/manifest.json',dst/'manifest.json')
    if (house15/'materials/manifest.json').exists():
        mm=json.loads((house15/'materials/manifest.json').read_text(encoding='utf-8'))
        for name,item in mm.items():
            dst=target/'materials'/name;dst.mkdir(parents=True,exist_ok=True)
            for data in item['maps'].values():
                src=house15/'materials'/name/data['file']
                assert hashlib.sha256(src.read_bytes()).hexdigest()==data['sha256']
                copy_changed(src,dst/src.name)

# A16 crop candidates only. Hash verify before native import.
crop16=root/'assets/source-crop-a16'
if (crop16/'manifest.json').exists():
    cm=json.loads((crop16/'manifest.json').read_text(encoding='utf-8'))
    target=out/'crop-a16';target.mkdir(exist_ok=True)
    for item in cm['files']:
        src=crop16/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(crop16/'manifest.json',target/'manifest.json')

# A17 isolated workshop and vehicle specimens with verified source hashes.
work17=root/'assets/source-workshop-a17'
for sub in ['models','vehicles','materials','audio']:
    if not (work17/sub/'manifest.json').exists():continue
    info=json.loads((work17/sub/'manifest.json').read_text(encoding='utf-8'))
    target=out/'workshop-a17'/sub;target.mkdir(parents=True,exist_ok=True)
    for item in info['files']:
        src=work17/sub/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(work17/sub/'manifest.json',target/'manifest.json')

# Mipmaps are required for photographed workshop surfaces to avoid moire at distance.
for sub in ['workshop-a17/materials','crop-a16']:
    folder=out/sub
    if not folder.exists():continue
    for p in folder.glob('*.jpg'):
        imp=p.with_suffix(p.suffix+'.import')
        if imp.exists():
            t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
            if 'nor_gl' in p.name or '-normal' in p.name:t=t.replace('compress/normal_map=0','compress/normal_map=1')
            text_changed(imp,t)

# A18 separately retargeted seated human, never replacing standing avatar.
seat18=root/'assets/source-tractor-a18'
if (seat18/'manifest-seated.json').exists():
    info=json.loads((seat18/'manifest-seated.json').read_text(encoding='utf-8'))
    src=seat18/info['artifact'];assert hashlib.sha256(src.read_bytes()).hexdigest()==info['sha256']
    target=out/'tractor-a18';target.mkdir(exist_ok=True);copy_changed(src,target/src.name)
    copy_changed(seat18/'manifest-seated.json',target/'manifest-seated.json')

if (seat18/'manifest-vehicle.json').exists():
    info=json.loads((seat18/'manifest-vehicle.json').read_text(encoding='utf-8'))
    src=seat18/info['artifact'];assert hashlib.sha256(src.read_bytes()).hexdigest()==info['sha256']
    target=out/'tractor-a18';target.mkdir(exist_ok=True);copy_changed(src,target/src.name)
    copy_changed(seat18/'manifest-vehicle.json',target/'manifest-vehicle.json')

if (seat18/'manifest-visibility.json').exists():
    info=json.loads((seat18/'manifest-visibility.json').read_text(encoding='utf-8'))
    src=seat18/info['artifact'];assert hashlib.sha256(src.read_bytes()).hexdigest()==info['sha256']
    target=out/'tractor-a18';target.mkdir(exist_ok=True);copy_changed(src,target/src.name)
    copy_changed(seat18/'manifest-visibility.json',target/'manifest-visibility.json')

# A19 feed-bank specimen gate; separately hash-verified models.
feed19=root/'assets/source-feedbank-a19'
if (feed19/'manifest.json').exists():
    info=json.loads((feed19/'manifest.json').read_text(encoding='utf-8'))
    target=out/'feedbank-a19';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=feed19/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(feed19/'manifest.json',target/'manifest.json')
# A20 silage cover and forage specimens, source hashes before stage.
f20=root/'assets/source-forage-a20'
if (f20/'manifest.json').exists():
    info=json.loads((f20/'manifest.json').read_text(encoding='utf-8'))
    target=out/'forage-a20';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=f20/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(f20/'manifest.json',target/'manifest.json')
# A21 separately qualified livestock models.
a21=root/'assets/source-animals-a21'
if (a21/'manifest.json').exists():
    info=json.loads((a21/'manifest.json').read_text(encoding='utf-8'))
    target=out/'animals-a21';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=a21/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(a21/'manifest.json',target/'manifest.json')
# A22 original source grass tuples and PBR comparison materials.
a22=root/'assets/source-pasture-a22'
if (a22/'manifest.json').exists():
    info=json.loads((a22/'manifest.json').read_text(encoding='utf-8'))
    target=out/'pasture-a22';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=a22/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
        if src.suffix in ['.jpg','.png']:
            imp=(target/src.name).with_suffix(src.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
                if 'normalgl' in src.name or 'nor_gl' in src.name or 'dilated-normal' in src.name or item.get('normal_map',False):t=t.replace('compress/normal_map=0','compress/normal_map=1')
                if 'card' in src.name or 'dilated-alpha' in src.name or item.get('alpha_mask',False):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true').replace('mipmaps/alpha_test_threshold=0.5','mipmaps/alpha_test_threshold=0.34')
                text_changed(imp,t)
    copy_changed(a22/'manifest.json',target/'manifest.json')
# A23 stone and flower source specimens.
a23=root/'assets/source-courtyard-a23'
if (a23/'manifest.json').exists():
    info=json.loads((a23/'manifest.json').read_text(encoding='utf-8'))
    target=out/'courtyard-a23';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=a23/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
        if src.suffix in ['.jpg','.png']:
            imp=(target/src.name).with_suffix(src.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
                if 'normalgl' in src.name or 'nor_gl' in src.name or 'dilated-normal' in src.name or item.get('normal_map',False):t=t.replace('compress/normal_map=0','compress/normal_map=1')
                if 'card' in src.name or 'dilated-alpha' in src.name or item.get('alpha_mask',False):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true').replace('mipmaps/alpha_test_threshold=0.5','mipmaps/alpha_test_threshold=0.34')
                text_changed(imp,t)
    copy_changed(a23/'manifest.json',target/'manifest.json')
# A24 source leaf strips.
a24=root/'assets/source-grass-a24'
if (a24/'manifest.json').exists():
    info=json.loads((a24/'manifest.json').read_text(encoding='utf-8'))
    target=out/'grass-a24';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=a24/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
        if src.suffix in ['.jpg','.png']:
            imp=(target/src.name).with_suffix(src.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
                if 'normalgl' in src.name or 'nor_gl' in src.name or 'dilated-normal' in src.name or item.get('normal_map',False):t=t.replace('compress/normal_map=0','compress/normal_map=1')
                if 'card' in src.name or 'dilated-alpha' in src.name or item.get('alpha_mask',False):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true').replace('mipmaps/alpha_test_threshold=0.5','mipmaps/alpha_test_threshold=0.34')
                text_changed(imp,t)
    copy_changed(a24/'manifest.json',target/'manifest.json')
# A25 source tree LODs and shadow-only models.
a25=root/'assets/source-tree-a25'
if (a25/'manifest.json').exists():
    info=json.loads((a25/'manifest.json').read_text(encoding='utf-8'))
    target=out/'tree-a25';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=a25/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
        if src.suffix in ['.jpg','.png']:
            imp=(target/src.name).with_suffix(src.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
                if 'normalgl' in src.name or 'nor_gl' in src.name or 'dilated-normal' in src.name or item.get('normal_map',False):t=t.replace('compress/normal_map=0','compress/normal_map=1')
                if 'card' in src.name or 'dilated-alpha' in src.name or item.get('alpha_mask',False):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true').replace('mipmaps/alpha_test_threshold=0.5','mipmaps/alpha_test_threshold=0.34')
                text_changed(imp,t)
    copy_changed(a25/'manifest.json',target/'manifest.json')
# A26 dense coastal canopy and measured-root cards.
a26=root/'assets/source-tree-a26'
if (a26/'manifest.json').exists():
    info=json.loads((a26/'manifest.json').read_text(encoding='utf-8'))
    target=out/'tree-a26';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=a26/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
        if src.suffix in ['.jpg','.png']:
            imp=(target/src.name).with_suffix(src.suffix+'.import')
            if imp.exists():
                t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
                if 'normalgl' in src.name or 'nor_gl' in src.name or 'dilated-normal' in src.name or item.get('normal_map',False):t=t.replace('compress/normal_map=0','compress/normal_map=1')
                if 'card' in src.name or 'dilated-alpha' in src.name or item.get('alpha_mask',False):t=t.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true').replace('mipmaps/alpha_test_threshold=0.5','mipmaps/alpha_test_threshold=0.34')
                text_changed(imp,t)
    copy_changed(a26/'manifest.json',target/'manifest.json')
print("NATIVE_STAGE_CHANGED",staging_stats)

# A28 anatomically corrected source avatar tiers, isolated candidate.
a28=root/'assets/source-human-a28'
if (a28/'manifest.json').exists():
    info=json.loads((a28/'manifest.json').read_text(encoding='utf-8'))
    target=out/'human-a28';target.mkdir(exist_ok=True)
    for item in info['files']:
        src=a28/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(a28/'manifest.json',target/'manifest.json')

if (a26/'root-metrics-native.json').exists():
    copy_changed(a26/'root-metrics-native.json',out/'tree-a26'/'root-metrics-native.json')
# A31 source CC0 asphalt texture maps; SHA verification before staging.
a31=root/'assets/source-road-a31'
if (a31/'manifest.json').exists():
    info=json.loads((a31/'manifest.json').read_text(encoding='utf-8'))
    target=out/'road-a31';target.mkdir(exist_ok=True)
    for item in info['maps']:
        src=a31/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
        imp=(target/src.name).with_suffix(src.suffix+'.import')
        if imp.exists():
            t=imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true')
            if 'nor_gl' in src.name:t=t.replace('compress/normal_map=0','compress/normal_map=1')
            text_changed(imp,t)
    copy_changed(a31/'manifest.json',target/'manifest.json')

# A34 seven independent vehicle specimens. Visual/driveability unqualified.
vehicles_a34=root/'assets/source-vehicles-a32'
if (vehicles_a34/'manifest.json').exists():
    info=json.loads((vehicles_a34/'manifest.json').read_text(encoding='utf-8'))
    target=out/'vehicles-a34';target.mkdir(exist_ok=True)
    for item in info['entries']:
        src=vehicles_a34/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(vehicles_a34/'manifest.json',target/'manifest.json')

# A38 premium CC-BY native vehicle specimens; retain attribution.
premium38=root/'assets/source-premium-vehicles-a38'
if (premium38/'manifest.json').exists():
    info=json.loads((premium38/'manifest.json').read_text(encoding='utf-8'))
    target=out/'vehicles-a38';target.mkdir(exist_ok=True)
    for item in info['entries']:
        src=premium38/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,target/src.name)
    copy_changed(premium38/'manifest.json',target/'manifest.json')

# A44 decoded native Tevy crop models; verify derivative checksums.
a44_src=root/'assets/source-crop-a44-native'
if (a44_src/'manifest.json').exists():
    a44_target=out/'crop-a44-native';a44_target.mkdir(exist_ok=True)
    a44_manifest=json.loads((a44_src/'manifest.json').read_text(encoding='utf-8'))
    for a44_entry in a44_manifest['entries']:
        a44_file=a44_src/a44_entry['file']
        assert hashlib.sha256(a44_file.read_bytes()).hexdigest()==a44_entry['sha256'],a44_file
        copy_changed(a44_file,a44_target/a44_file.name)
    copy_changed(a44_src/'manifest.json',a44_target/'manifest.json')
    print('A44_NATIVE_CROPS_STAGED',len(a44_manifest['entries']))

# A47 real native rendered alpha impostors, checksum before staging.
a47_src=root/'assets/source-crop-a47-impostors'
if (a47_src/'atlas.json').exists():
    a47_target=out/'crop-a47-impostors';a47_target.mkdir(exist_ok=True)
    a47_atlas=json.loads((a47_src/'atlas.json').read_text(encoding='utf-8'))
    for item in a47_atlas:
        src=a47_src/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256'],src
        copy_changed(src,a47_target/src.name)
        imp=(a47_target/src.name).with_suffix(src.suffix+'.import')
        if imp.exists():text_changed(imp,imp.read_text(encoding='utf-8').replace('mipmaps/generate=false','mipmaps/generate=true').replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true').replace('mipmaps/alpha_test_threshold=0.5','mipmaps/alpha_test_threshold=0.38'))
    copy_changed(a47_src/'atlas.json',a47_target/'atlas.json')
    print('A47_NATIVE_BAKED_IMPOSTORS_STAGED',len(a47_atlas))

# A48 individually rendered and reimport-verified CC-BY scooter derivative.
a48_src=root/'assets/source-scooter-a48'
if (a48_src/'manifest.json').exists():
    a48_info=json.loads((a48_src/'manifest.json').read_text(encoding='utf-8'))
    a48_target=out/'scooter-a48';a48_target.mkdir(exist_ok=True)
    a48_glb=a48_src/a48_info['file'];assert hashlib.sha256(a48_glb.read_bytes()).hexdigest()==a48_info['sha256']
    copy_changed(a48_glb,a48_target/a48_glb.name)
    copy_changed(a48_src/'manifest.json',a48_target/'manifest.json')

# A50 CC0 recorded engine loops, independently verified source provenance.
a50_audio=root/'assets/source-car-a50-audio'
if (a50_audio/'manifest.json').exists():
    a50_info=json.loads((a50_audio/'manifest.json').read_text(encoding='utf-8'))
    a50_dest=out/'car-a50-audio';a50_dest.mkdir(exist_ok=True)
    for item in a50_info['files']:
        src=a50_audio/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256']
        copy_changed(src,a50_dest/src.name)
    copy_changed(a50_audio/'manifest.json',a50_dest/'manifest.json')

# A51 independently rendered authored source vehicle LODs.
a51_lod=root/'assets/source-vehicle-lod-a51'
if (a51_lod/'manifest.json').exists():
    a51_info=json.loads((a51_lod/'manifest.json').read_text(encoding='utf-8'));a51_dest=out/'vehicle-lod-a51';a51_dest.mkdir(exist_ok=True)
    for item in a51_info['entries']:
        src=a51_lod/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256'];copy_changed(src,a51_dest/src.name)
    copy_changed(a51_lod/'manifest.json',a51_dest/'manifest.json')
# A51 separately reviewed helmet specimen and four recorded engine loops.
a51_helm=root/'assets/source-helmet-a51'
if (a51_helm/'manifest.json').exists():
    a51_info=json.loads((a51_helm/'manifest.json').read_text(encoding='utf-8'));a51_dest=out/'helmet-a51';a51_dest.mkdir(exist_ok=True)
    src=a51_helm/a51_info['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==a51_info['sha256'];copy_changed(src,a51_dest/src.name);copy_changed(a51_helm/'manifest.json',a51_dest/'manifest.json')
a51_audio=root/'assets/source-bike-a51-audio'
if (a51_audio/'manifest.json').exists():
    a51_info=json.loads((a51_audio/'manifest.json').read_text(encoding='utf-8'));a51_dest=out/'bike-a51-audio';a51_dest.mkdir(exist_ok=True)
    for item in a51_info['files']:
        src=a51_audio/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256'];copy_changed(src,a51_dest/src.name)
    copy_changed(a51_audio/'manifest.json',a51_dest/'manifest.json')

# A52 independently rendered original fish specimens (morphology-inspired).
a52_src=root/'assets/source-fish-a52'
if (a52_src/'manifest.json').exists():
    a52_info=json.loads((a52_src/'manifest.json').read_text(encoding='utf-8'));a52_dest=out/'fish-a52';a52_dest.mkdir(exist_ok=True)
    for item in a52_info['entries']:
        src=a52_src/item['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['sha256'];copy_changed(src,a52_dest/src.name)
        if item.get('lod_file'):
            src=a52_src/item['lod_file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==item['lod_sha256'];copy_changed(src,a52_dest/src.name)
    copy_changed(a52_src/'manifest.json',a52_dest/'manifest.json')

# A54 new CC0 pure skies, original fitted modern sofa, and crop-derived mask.
a54_sky=root/'assets/source-sky-a54'
if (a54_sky/'manifest.json').exists():
    a54_target=out/'sky-a54';a54_target.mkdir(exist_ok=True)
    for entry in json.loads((a54_sky/'manifest.json').read_text(encoding='utf-8')).values():
        src=a54_sky/entry['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==entry['sha256'];copy_changed(src,a54_target/src.name)
    copy_changed(a54_sky/'manifest.json',a54_target/'manifest.json')
# A121R2 CC0 pure skies: exact repaired/candidate HDR bytes, source provenance.
sky121=root/'assets/source-sky-a121r2'
if (sky121/'manifest.json').exists():
    target121=out/'sky-a121r2';target121.mkdir(exist_ok=True)
    expected121={
      'qwantani_noon_diffuse_repaired.hdr':'83823110b04bd1b5c201400bd84a20cd0b77cb9964ffc72c83be40215b3b6009',
      'kloofendal_48d_partly_cloudy_puresky.hdr':'5244534e9cf5b606f2ff513aa00ddb161b0a4826ffd88a0d3bd03ac29247d198'}
    for name,digest in expected121.items():
        src=sky121/name;assert hashlib.sha256(src.read_bytes()).hexdigest()==digest;copy_changed(src,target121/name)
    copy_changed(sky121/'manifest.json',target121/'manifest.json')
for group in ['sofa-a54','ground-a54']:
    a54_src=root/('assets/source-'+group)
    if not (a54_src/'manifest.json').exists():continue
    a54_target=out/group;a54_target.mkdir(exist_ok=True);entry=json.loads((a54_src/'manifest.json').read_text(encoding='utf-8'))
    src=a54_src/entry['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==entry['sha256'];copy_changed(src,a54_target/src.name)
    if entry.get('lod_file'):
        src=a54_src/entry['lod_file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==entry['lod_sha256'];copy_changed(src,a54_target/src.name)
    copy_changed(a54_src/'manifest.json',a54_target/'manifest.json')
# A56 color-corrected mineral plaster and vertical timber source maps.
a56_src=root/'assets/source-house-a56'
if (a56_src/'manifest.json').exists():
    a56_dest=out/'house-a56';a56_dest.mkdir(exist_ok=True)
    for entry in json.loads((a56_src/'manifest.json').read_text(encoding='utf-8'))['files']:
        src=a56_src/entry['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==entry['sha256'];copy_changed(src,a56_dest/src.name)
    copy_changed(a56_src/'manifest.json',a56_dest/'manifest.json')
# A58 genuine gravel-road and grass-path CC0 PBR maps, official source checksum validated.
a58_ground=root/'assets/source-ground-a58'
for group in ['gravel_road','grass_path_3']:
    a58_src=a58_ground/group
    if not (a58_src/'manifest.json').exists():continue
    a58_dest=out/'ground-a58'/group;a58_dest.mkdir(parents=True,exist_ok=True)
    for entry in json.loads((a58_src/'manifest.json').read_text(encoding='utf-8'))['maps']:
        src=a58_src/entry['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==entry['sha256'];copy_changed(src,a58_dest/src.name)
    copy_changed(a58_src/'manifest.json',a58_dest/'manifest.json')
# A59 baked physical-material atlas; height is separate 16-bit source proof and packed raster for runtime.
a59_src=root/'assets/source-ground-a59'
if (a59_src/'manifest.json').exists():
    a59_dest=out/'ground-a59';a59_dest.mkdir(exist_ok=True)
    for entry in json.loads((a59_src/'manifest.json').read_text(encoding='utf-8'))['maps']:
        src=a59_src/entry['file'];assert hashlib.sha256(src.read_bytes()).hexdigest()==entry['sha256'];copy_changed(src,a59_dest/src.name)
    copy_changed(a59_src/'manifest.json',a59_dest/'manifest.json')

# A83 recovered leaf-only baked meshes: checksum of original and derivative,
# plus all referenced shared images, before staging alongside source A26.
a81_baked=root/'assets/source-tree-a81-baked'
if (a81_baked/'provenance.json').exists():
    a81_bank=json.loads((a81_baked/'provenance.json').read_text(encoding='utf-8'))
    for item in a81_bank['assets']:
        original=root/item['input'];src=root/item['output'];dst=out/'tree-a26'/src.name
        assert hashlib.sha256(original.read_bytes()).hexdigest()==item['source_sha256'],original
        assert hashlib.sha256(src.read_bytes()).hexdigest()==item['output_sha256'],src
        for shared in item['shared_textures']:
            image=out/'tree-a26'/shared['file'];assert hashlib.sha256(image.read_bytes()).hexdigest()==shared['sha256'],image
        copy_changed(src,dst)
