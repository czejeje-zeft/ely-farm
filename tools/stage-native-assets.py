
from pathlib import Path
import json, shutil, hashlib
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
raw=(root/'dist/data.js').read_text(encoding='utf-8').strip()
plan=json.loads(raw.removeprefix('export default ').rstrip(';'))
assert len(plan['points'])==171
(out/'world-plan.json').write_text(json.dumps(plan,ensure_ascii=False),encoding='utf-8')
(out/'asset-manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
print('Native asset staging:',len(names),'source textures; canonical plant sites:',len(plan['points']))

