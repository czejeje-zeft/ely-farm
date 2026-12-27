from pathlib import Path
from PIL import Image
import numpy as np
from scipy.ndimage import label,find_objects
import hashlib,json
src=Path('assets/source-pasture-a22');out=Path('assets/source-grass-a24');out.mkdir(exist_ok=True)
diff=np.array(Image.open(src/'bermuda-dilated-alpha.png').convert('RGBA'));norm=np.array(Image.open(src/'bermuda-dilated-normal.jpg').convert('RGB'));ids,n=label(diff[:,:,3]>220);boxes=find_objects(ids)
files=[]
for k in [9,10]:
 y,x=boxes[k-1];components=ids[y,x]==k;alpha=diff[y,x,3];rgb=diff[y,x,:3];nor=norm[y,x]
 for tag,data in [('color',rgb),('normal',nor)]:
  strips=[]
  for row in range(data.shape[0]):
   valid=np.flatnonzero(components[row]&(alpha[row]>245)&(np.max(rgb[row],axis=1)>25))
   if len(valid)<2:valid=np.flatnonzero(components[row]&(np.max(rgb[row],axis=1)>20))
   if len(valid)<2:
    strips.append(strips[-1] if strips else np.array([[76,82,38]]*16,dtype=np.uint8) if tag=='color' else np.array([[128,128,255]]*16,dtype=np.uint8));continue
   # Sample only opaque inner leaf pixels. The original hard black border
   # came from source atlas shading around the silhouette, not the leaf.
   lo=float(np.quantile(valid,.18));hi=float(np.quantile(valid,.82));coords=np.linspace(lo,hi,16)
   row_data=np.stack([np.interp(coords,np.arange(data.shape[1]),data[row,:,channel]) for channel in range(3)],axis=1)
   strips.append(np.uint8(np.clip(row_data,0,255)))
  img=Image.fromarray(np.array(strips)).resize((16,256),Image.Resampling.BICUBIC)
  f=out/f'bermuda-leaf-{k}-{tag}.png';img.save(f,optimize=True)
  files.append({'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'source_asset':'A22 CC0 source Bermuda atlas','source_rectangle_px':[x.start,y.start,x.stop,y.stop],'source_component':k,'normal_map':tag=='normal','license':'CC0'})
m={'files':files,'source_sha256':{f:hashlib.sha256((src/f).read_bytes()).hexdigest() for f in ['bermuda-dilated-alpha.png','bermuda-dilated-normal.jpg']},'derivative':'Actual source long narrow leaf strips 9 and 10 core opaque pixels per row, excludes atlas dark silhouette border, resampled for physical curved blade geometry; no alpha test on blade surface.'}
(out/'manifest.json').write_text(json.dumps(m,indent=2)+'\n')
