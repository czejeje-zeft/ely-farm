from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
root=Path(__file__).resolve().parent
p=root.parent/'estate-plan'/'agroforest07.py'
ns={'__file__':str(p)}
exec(p.read_text().split('# Store updated points')[0],ns)
mask=ns['mask'].copy();names=ns['names']; scale=8
# Visual surface only (do not change acreage or zoning): livestock outdoor grass runs in the Rev07 footprint.
for x,z,w,d in [(137,200,15,27),(153,200,15,27),(187,197,12,30),(200,197,13,30),(267,146,12,17),(280,146,13,17),(242,196,11,12),(285,199,30,26),(325,198,25,27)]:
 mask[z:z+d,x:x+w]=names.index('grass')
# Retain actual asset points and original parcel mask for crop sample generation.
plantmask=ns['mask']
d=root/'dist';t=d/'textures';rng=np.random.default_rng(214174)
pix=np.repeat(np.repeat(mask,scale,axis=0),scale,axis=1)
h,w=pix.shape;out=np.zeros((h,w,3),np.uint8)
def pattern(n,tile_px=160):
 a=np.array(Image.open(t/(n+'_diff.jpg')).convert('RGB').resize((tile_px,tile_px),Image.Resampling.LANCZOS))
 return np.tile(a,((h+tile_px-1)//tile_px,(w+tile_px-1)//tile_px,1))[:h,:w]
grass=pattern('lawn_v5',30);soil=pattern('field',48);gravel=pattern('gravel',40);asphalt=pattern('asphalt',128)
yy,xx=np.indices(pix.shape,dtype=np.int16)
# natural low-frequency variation as if aerial imagery; stronger detail on fields.
noise=np.array(Image.fromarray(rng.integers(80,180,(39,64),dtype=np.uint8)).resize((w,h),Image.Resampling.BILINEAR),dtype=np.float32)/130
palette={'grass':('grass',(.94,1.09,.78)), 'legume':('grass',(.79,.98,.69)), 'feedcrop':('field',(1.00,.97,.77)), 'ubi':('field',(.94,1.08,.73)), 'chili':('field',(.75,.91,.65)), 'beans':('field',(.84,1.14,.67)), 'pumpkin':('field',(.87,1.1,.67)), 'sela_feed':('grass',(.82,.98,.82)), 'sela_food':('field',(.87,.99,.73)), 'plantbase':('field',(1.0,.92,.81)), 'solarforage':('grass',(.87,1.06,.78)), 'solartech':('gravel',(1,1,1)), 'road':('gravel',(.93,.91,.81)), 'farm':('gravel',(1.02,.98,.88)), 'pack':('gravel',(1,1,1)), 'mill':('gravel',(1,1,1)), 'protein':('gravel',(.9,.94,.91)), 'home':('grass',(1.0,1.1,.77)), 'buffer':('grass',(.88,1.03,.78)), 'apiary':('grass',(1,1.0,.8)), 'greenhouse':('gravel',(.85,.91,.90)), 'nursery':('field',(.9,1.1,.75)), 'edge':('grass',(.9,.99,.79))}
pm={'grass':grass,'field':soil,'gravel':gravel,'asphalt':asphalt}
for k in names:
 sel=pix==names.index(k)
 if not sel.any():continue
 tex,tint=palette.get(k,('grass',(1,1,1)))
 raw=pm[tex][sel].astype(np.float32)*np.array(tint,np.float32)*np.clip(noise[sel],.94,1.06)[:,None]
 if k in ('feedcrop','ubi','chili','beans','pumpkin','sela_food'):
  # rows become planted biomass, furrows remain soil. Minor shifts give agricultural field pattern.
  x0=xx[sel];y0=yy[sel];period=scale*(.85 if k=='feedcrop' else .74)
  wv=np.cos(2*np.pi*(x0+np.sin(y0*.02)*.9)/period)
  amt=np.clip((wv+.13)/.74,0,1)*.86
  gr=grass[sel].astype(np.float32)*np.array([.89,1.10,.72],np.float32)
  raw=raw*(1-amt[:,None])+gr*amt[:,None]
 out[sel]=np.clip(raw,0,255).astype(np.uint8)
Image.fromarray(out).save(d/'ground-real.jpg',quality=89,optimize=True)
