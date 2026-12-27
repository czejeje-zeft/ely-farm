from pathlib import Path
from PIL import Image, ImageChops
import hashlib,json
root=Path(__file__).resolve().parents[1];out=root/'assets/source-tree-candidate'
folder=root/'qa/quality/M1/tree-candidates'
records=[]
for k in range(4):
 src=folder/f'impostor-{k}.png';im=Image.open(src).convert('RGBA')
 a=im.getchannel('A');bbox=a.point(lambda x:255 if x>32 else 0).getbbox()
 assert bbox and a.getextrema()==(0,255), (src,a.getextrema())
 pad=6;bbox=(max(0,bbox[0]-pad),max(0,bbox[1]-pad),min(im.width,bbox[2]+pad),min(im.height,bbox[3]+pad))
 im=im.crop(bbox);a=im.getchannel('A');rgb=im.convert('RGB');valid=a.point(lambda x:255 if x>12 else 0)
 for _ in range(6):
    old=valid.copy();oldrgb=rgb.copy()
    for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
        neighbor=ImageChops.offset(old,dx,dy);sel=ImageChops.multiply(ImageChops.invert(valid),neighbor)
        rgb.paste(ImageChops.offset(oldrgb,dx,dy),(0,0),sel);valid=ImageChops.lighter(valid,sel)
 rgb.putalpha(a);target=out/f'broadleaf-card-{k}.png';rgb.save(target)
 records.append({'file':target.name,'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'source':str(src.relative_to(root)).replace('\\','/'),'crop':bbox,'size':rgb.size,'angle_degrees':k*90})
(out/'impostor-manifest.json').write_text(json.dumps({'source':'Actual native orthographic render of CC0 source-tree-candidate/broadleaf-detail.glb, alpha verified, not species-matched fruit tree.','cards':records},indent=2)+'\n')
print('TREE_IMPOSTORS_VERIFIED',[(r['file'],r['size']) for r in records])
