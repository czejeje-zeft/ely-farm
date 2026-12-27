from PIL import Image,ImageEnhance,ImageFilter
import numpy as np, random, math
from pathlib import Path
rng=random.Random(989)
T=Path('dist/textures')
# Dense turf texture using photographic leaf atlas, with soft color variation and no artificial black alpha.
img=Image.open('dist/models/grass_bermuda_01_diff_1k.png').convert('RGBA')
# Atlas has distinct clusters; use four rows of transparent crops.
patches=[]
for region in [(0,70,326,330),(326,0,580,355),(575,20,870,340),(720,130,1024,355),(38,370,250,560),(240,350,510,600),(510,340,760,570),(730,310,1010,580),(40,620,320,960),(300,600,510,1000),(510,600,725,975),(700,600,925,990)]:
 p=img.crop(region);bb=p.getchannel('A').getbbox()
 if bb:patches.append(p.crop(bb))
base=Image.open(T/'grass_diff.jpg').resize((1024,1024)).convert('RGB');a=np.array(base).astype(float);a[:,:,0]*=.67;a[:,:,1]*=1.16;a[:,:,2]*=.65
out=Image.fromarray(np.uint8(np.clip(a,0,255))).convert('RGBA')
for i in range(5200):
 p=rng.choice(patches);w=rng.randint(17,55);h=max(12,int(w*p.height/p.width*rng.uniform(.62,1.02)));p=p.resize((w,h),Image.Resampling.LANCZOS).rotate(rng.randrange(360),Image.Resampling.BICUBIC,expand=True)
 rgb=np.array(p);f=rng.uniform(.8,1.44);rgb[:,:,:3]=np.clip(rgb[:,:,:3].astype(float)*f,0,255);p=Image.fromarray(rgb)
 x=rng.randrange(-20,1044);y=rng.randrange(-20,1044)
 for dx in [-1024,0,1024]:
  for dy in [-1024,0,1024]:
   if -p.width<x+dx<1024 and -p.height<y+dy<1024:out.alpha_composite(p,(x+dx,y+dy))
out.convert('RGB').save(T/'turf_diff.jpg',quality=91)
# photographic, textured road aggregate on exact road footprint; base ground unchanged elsewhere
p=Path('dist/ground-real.jpg');g=Image.open(p).convert('RGB');a=np.array(g).astype(float);H,W=a.shape[:2]
for y0,y1,x0,x1 in [(120,126,5,395),(60,120,135,140),(55,120,340,346)]:
 i0,i1=int(y0*H/250),int(y1*H/250);j0,j1=int(x0*W/400),int(x1*W/400)
 y,x=np.mgrid[i0:i1,j0:j1];vary=.94+.06*np.sin(x*.045+y*.037)+.035*np.sin(x*.49+y*.32)
 pos=(y-i0)/(i1-i0) if x1-x0>y1-y0 else (x-j0)/(j1-j0)
 tracks=np.exp(-((pos-.28)/.075)**2)+np.exp(-((pos-.72)/.075)**2)
 val=np.clip(vary-.19*tracks,.65,1.1);col=np.array([133,113,85],float);noise=np.sin(x*2.13+y*2.93)*4+np.sin(x*.71-y*1.17)*3
 road=col[None,None,:]*val[:,:,None]+noise[:,:,None];a[i0:i1,j0:j1]=a[i0:i1,j0:j1]*.52+road*.48
# improve lush vegetation and reduce yellow cast without touching geometry or labels
green=(a[:,:,1]>a[:,:,0]*.94)&(a[:,:,1]>a[:,:,2]*1.15)
a[:,:,1]=np.where(green,a[:,:,1]*1.10,a[:,:,1]);a[:,:,0]=np.where(green,a[:,:,0]*.87,a[:,:,0])
Image.fromarray(np.uint8(np.clip(a,0,255))).save(p,quality=93)
