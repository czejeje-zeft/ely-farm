from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
root=Path(__file__).resolve().parents[1];out=root/'assets/source-house-a56';out.mkdir(exist_ok=True)
pl=root/'assets/source-house-a15/materials/white_plaster_02';wood=root/'assets/source-house-materials/brown_planks_08'
# Measured PBR texture pipeline: suppress baked low-frequency illumination without flattening grain.
x=np.asarray(Image.open(pl/'diffuse.jpg').convert('RGB'),dtype=np.float32)/255.;lum=np.sum(x*np.array([.2126,.7152,.0722]),axis=-1);low=gaussian_filter(lum,18,mode='wrap');grain=lum-low;large=low-np.mean(low);base=np.array([.805,.795,.773]);color=np.clip(base+grain[...,None]*.72+large[...,None]*.22,0,1)
Image.fromarray(np.uint8(color*255+.5)).save(out/'mineral-plaster-albedo.png')
# Rotate scanned wood planks and their tangent-space gradients together, keeping genuine knots/grain.
a=Image.open(wood/'diffuse.jpg').convert('RGB').transpose(Image.Transpose.ROTATE_90);a.save(out/'vertical-timber-albedo.jpg',quality=94,subsampling=0)
n=np.asarray(Image.open(wood/'nor_gl.jpg').convert('RGB').transpose(Image.Transpose.ROTATE_90),dtype=np.float32)/255.*2.-1.;v=n.copy();v[:,:,0]=-n[:,:,1];v[:,:,1]=n[:,:,0];v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-6);Image.fromarray(np.uint8(np.clip((v+1)*127.5,0,255))).save(out/'vertical-timber-normal.png')
Image.open(wood/'rough.jpg').convert('L').transpose(Image.Transpose.ROTATE_90).save(out/'vertical-timber-rough.png')
# Neutralize the exaggerated yellow mortar while retaining the mineral variation.
rock=root/'assets/source-house-materials/rock_wall_14/diffuse.jpg';raw=np.asarray(Image.open(rock).convert('RGB'),dtype=np.float32)/255.;lum=np.sum(raw*np.array([.2126,.7152,.0722]),axis=2);chroma=raw-lum[...,None];gray=np.clip((lum-.5)*.88+.475,0,1);mortar=np.clip((raw[:,:,0]-raw[:,:,2]-.06)*7.,0,1);rgb=np.clip(gray[...,None]+chroma*(.34-.23*mortar[...,None])+np.array([.014,.009,.002]),0,1);Image.fromarray(np.uint8(rgb*255+.5)).save(out/'stone-neutral-albedo.jpg',quality=94,subsampling=0)
files=[{'file':p.name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':p.stat().st_size} for p in sorted(out.iterdir()) if p.suffix in ['.png','.jpg']]
(out/'manifest.json').write_text(json.dumps({'source':'Poly Haven white_plaster_02 and brown_planks_08 and rock_wall_14 (CC0), existing verified source files.','method':'Low-frequency albedo correction and rotated tangent-space wood textures; original grain retained.','files':files},indent=2)+'\n')
print('A56 PBR',[(x['file'],x['bytes']) for x in files])
