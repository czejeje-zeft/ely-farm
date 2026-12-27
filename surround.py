from PIL import Image,ImageEnhance,ImageFilter
import numpy as np,random,math
from scipy.ndimage import gaussian_filter
from pathlib import Path
rng=random.Random(1818);r=np.random.default_rng(118)
T=Path('dist/textures');N=2048
a=np.array(Image.open(T/'grass_diff.jpg').resize((N,N))).astype(float)
a[:,:,0]*=.7;a[:,:,1]*=.98;a[:,:,2]*=.62
cloud=gaussian_filter(r.random((128,128)),4);cloud=(cloud-cloud.min())/(cloud.max()-cloud.min());cloud=np.array(Image.fromarray(np.uint8(cloud*255)).resize((N,N),Image.Resampling.BICUBIC))/255.
a*= (.65+.55*cloud)[:,:,None]
out=Image.fromarray(np.uint8(np.clip(a,0,255))).convert('RGBA')
sprites=[]
for name in ['island_tree_02','tree_small_02']:
 im=Image.open('dist/models/crown-'+name+'.png').convert('RGBA');bb=im.getchannel('A').point(lambda x:255 if x>12 else 0).getbbox();im=im.crop(bb)
 pix=np.array(im).astype(float);pix[:,:,1]*=1.23;pix[:,:,0]*=.83;pix[:,:,2]*=.91;sprites.append(Image.fromarray(np.uint8(np.clip(pix,0,255))))
# Irregular groves in a mosaic of grass and leafy tree cover, not a topographic claim.
for i in range(1100):
 x,y=rng.randrange(N),rng.randrange(N)
 if cloud[y,x]<.25 or rng.random()>min(.95,.18+cloud[y,x]*.82):continue
 p=rng.choice(sprites);sz=rng.randint(48,120);p=p.resize((sz,sz),Image.Resampling.LANCZOS).rotate(rng.randrange(360),Image.Resampling.BICUBIC,expand=True)
 ar=np.array(p).astype(float);ar[:,:,:3]*=rng.uniform(.72,1.10);p=Image.fromarray(np.uint8(np.clip(ar,0,255)))
 for dx in [-N,0,N]:
  for dy in [-N,0,N]:
   if -p.width<x+dx<N and -p.height<y+dy<N:out.alpha_composite(p,(x+dx,y+dy))
out.convert('RGB').save(T/'surround_diff.jpg',quality=92)
