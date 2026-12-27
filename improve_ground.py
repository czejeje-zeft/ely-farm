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
grass=pattern('grass',120);soil=pattern('field',160);gravel=pattern('gravel',120);asphalt=pattern('asphalt',128)
yy,xx=np.indices(pix.shape,dtype=np.int16)
# natural low-frequency variation as if aerial imagery; stronger detail on fields.
noise=np.array(Image.fromarray(rng.integers(80,180,(39,64),dtype=np.uint8)).resize((w,h),Image.Resampling.BILINEAR),dtype=np.float32)/130
palette={'grass':('grass',(.94,1.09,.78)), 'legume':('grass',(.79,.98,.69)), 'feedcrop':('field',(1.00,.97,.77)), 'ubi':('field',(.94,1.08,.73)), 'chili':('field',(.75,.91,.65)), 'beans':('field',(.84,1.14,.67)), 'pumpkin':('field',(.87,1.1,.67)), 'sela_feed':('grass',(.82,.98,.82)), 'sela_food':('field',(.87,.99,.73)), 'plantbase':('field',(1.0,.92,.81)), 'solarforage':('grass',(.87,1.06,.78)), 'solartech':('gravel',(1,1,1)), 'road':('gravel',(1.02,.94,.84)), 'farm':('gravel',(1.02,.98,.88)), 'pack':('gravel',(1,1,1)), 'mill':('gravel',(1,1,1)), 'protein':('gravel',(.9,.94,.91)), 'home':('grass',(1.0,1.1,.77)), 'buffer':('grass',(.88,1.03,.78)), 'apiary':('grass',(1,1.0,.8)), 'greenhouse':('gravel',(.85,.91,.90)), 'nursery':('field',(.9,1.1,.75)), 'edge':('grass',(.9,.99,.79))}
pm={'grass':grass,'field':soil,'gravel':gravel,'asphalt':asphalt}
for k in names:
 sel=pix==names.index(k)
 if not sel.any():continue
 tex,tint=palette.get(k,('grass',(1,1,1)))
 raw=pm[tex][sel].astype(np.float32)*np.array(tint,np.float32)*np.clip(noise[sel],.87,1.13)[:,None]
 if k in ('feedcrop','ubi','chili','beans','pumpkin','sela_food'):
  # rows become planted biomass, furrows remain soil. Minor shifts give agricultural field pattern.
  x0=xx[sel];y0=yy[sel];period=scale*(1.5 if k=='feedcrop' else 1.25)
  wv=np.cos(2*np.pi*(x0+np.sin(y0*.02)*.9)/period)
  amt=np.clip((wv+.05)/.8,0,1)*.84
  gr=grass[sel].astype(np.float32)*np.array([.89,1.10,.72],np.float32)
  raw=raw*(1-amt[:,None])+gr*amt[:,None]
 out[sel]=np.clip(raw,0,255).astype(np.uint8)
Image.fromarray(out).save(d/'ground-real.jpg',quality=89,optimize=True)
# Material assets resized for browser use. Keep source resolution for diffuse, optimize normal/rough.
for path in t.glob('*.jpg'):
 im=Image.open(path).convert('RGB');target=1024 if '_diff' in path.name else 512
 im.thumbnail((target,target),Image.Resampling.LANCZOS);im.save(path,quality=82,optimize=True)
# Alpha foliage cluster and individual leaf silhouettes, selected from a photographed grass color base.
# Detailed overlapping leaves distributed in a canopy-shaped sprite; use on intersecting 3D planes.
S=512; rng=np.random.default_rng(752)
def leaf_cluster():
 im=Image.new('RGBA',(S,S));draw=ImageDraw.Draw(im)
 for n in range(850):
  ang=rng.uniform(0,2*np.pi);rad=np.sqrt(rng.random())*.93
  x=S/2+np.cos(ang)*rad*S*.47;y=S/2+np.sin(ang)*rad*S*.42
  if rng.random()<.09:continue
  L=rng.uniform(7,23);W=rng.uniform(3,8);a=rng.uniform(0,2*np.pi)
  color=(int(rng.uniform(37,106)),int(rng.uniform(85,157)),int(rng.uniform(26,66)),255)
  dx,dy=np.cos(a)*L,np.sin(a)*L;nx,ny=-np.sin(a)*W,np.cos(a)*W
  pts=[(x-dx,y-dy),(x-dx*.3+nx*.8,y-dy*.3+ny*.8),(x+dx*.35+nx,y+dy*.35+ny),(x+dx,y+dy),(x+dx*.25-nx*.95,y+dy*.25-ny*.95),(x-dx*.4-nx*.65,y-dy*.4-ny*.65)]
  draw.polygon(pts,fill=color);draw.line((x-dx*.6,y-dy*.6,x+dx*.7,y+dy*.7),fill=(min(255,color[0]+27),min(255,color[1]+24),color[2]+12,220),width=1)
 return im
leaf_cluster().save(t/'foliage.png',optimize=True)
# Fine water normal and natural diffuse map using several wavelengths.
n=512;a,b=np.meshgrid(np.arange(n)/n*2*np.pi,np.arange(n)/n*2*np.pi)
z=np.sin(12*a+5*b)+.8*np.sin(5*a-17*b)+.38*np.cos(27*a+11*b)
dy,dx=np.gradient(z);norm=np.dstack((-dx*2.5,-dy*2.5,np.ones_like(z)));norm/=np.linalg.norm(norm,axis=2,keepdims=True)
Image.fromarray(((norm*.5+.5)*255).astype('uint8')).save(t/'water-normal.png')
water=np.clip(np.dstack((46+z*4,87+z*8,79+z*9)),0,255).astype('uint8');Image.fromarray(water).save(t/'water_diff.jpg',quality=90)
print('ground and foliage', (d/'ground-real.jpg').stat().st_size)
# Low density canopy samples for GPU instancing; positions derived strictly from productive raster cells.
import json
plant_rows=[]
for idx in ('grass','legume','feedcrop','ubi','chili','beans','pumpkin','sela_feed','solarforage'):
 ix=names.index(idx); step=3 if idx in ('grass','legume','feedcrop') else 2
 for y in range(6,245,step):
  for x in range(6,395,step):
   if plantmask[y,x]==ix and rng.random()<(.72 if idx=='feedcrop' else .88):
    plant_rows.append([round(x+rng.uniform(-.35,.35),2),round(y+rng.uniform(-.35,.35),2),idx])
(d/'plants.js').write_text('export default '+json.dumps(plant_rows,separators=(',',':'))+';')
