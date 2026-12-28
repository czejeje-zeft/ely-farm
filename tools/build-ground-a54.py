"""Derive continuous cultivated-ground visual mask from canonical crop points.
Run after staging world assets. Does not change planting, roads or collision.
"""
from pathlib import Path
import json,hashlib
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt,binary_closing,gaussian_filter
src=Path('native/assets/generated/world');sites=json.loads((src/'crop-sites.json').read_text());veg=np.array(Image.open(src/'vegetation-mask.png').convert('L').resize((1600,1000)))>127
points=np.zeros((1000,1600),bool);types={'feedcrop','pumpkin','ubi','chili','beans','nursery'}
for x,z,kind,*_ in sites:
 if kind in types:points[min(999,max(0,round(z*4))),min(1599,max(0,round(x*4)))]=True
mask=binary_closing(distance_transform_edt(~points)<=6.,iterations=3)&~veg
Y,X=np.mgrid[:1000,:1600];x=X/4.;z=Y/4.
mask&=~((x>=5)&(x<395)&(z>=120)&(z<=126));mask&=~((x>=135)&(x<=140)&(z>=58)&(z<=120));mask&=~((x<3.1)|(x>396.8)|(z<3.1)|(z>246.8))
v=np.clip(gaussian_filter(mask.astype(float),.80)*255,0,255).astype('uint8');v[veg]=0
out=Path('assets/source-ground-a54');out.mkdir(exist_ok=True);p=out/'cultivated-mask.png';Image.fromarray(v).save(p);meta={'file':p.name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'source':'canonical crop-sites.json and vegetation-mask.png; radius 1.5m and bounded 0.75m closing, explicit shared road exclusion','actual_crop_sites':int(points.sum()),'mask_area_m2':float(mask.sum()/16),'geometry_changed':False};(out/'manifest.json').write_text(json.dumps(meta,indent=2)+'\n');print(meta)
