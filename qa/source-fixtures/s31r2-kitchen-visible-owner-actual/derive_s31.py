"""Grout-free slab derivative of exact, authorized existing CC0 Marble 01 photo PBR.
No recolor/upscale, only matched interior tile crops and seamless feathered periodic quilt.
"""
import pathlib as P,json,hashlib,sys
import numpy as np
from PIL import Image
source,out=map(P.Path,sys.argv[1:]);out.mkdir(parents=True,exist_ok=True)
expected={'diffuse.jpg':'b10dabea976d68baa976a0d4e8dac58789df8d26a1b50697f320106f1b00a229','nor_gl.jpg':'77c2a9b549a6a408659f8197be91945aeb0abc33e697f1dd2ce24ee8dc7c2bc0','rough.jpg':'a3e9f373d22aebc449af73f6a18c9817e2146f17e567a083609ba8fbb62a72f5'}
fn=['diffuse.jpg','nor_gl.jpg','rough.jpg']
maps=[np.asarray(Image.open(source/f).convert('RGB'),dtype=np.float64) for f in fn]
assert all(a.shape==(1024,1024,3) for a in maps)
assert all(hashlib.sha256((source/f).read_bytes()).hexdigest()==expected[f] for f in fn)
# All coordinates selected >10px from actual photographed cuts. Face grain remains original.
rects=[(36,13,335,199),(366,12,650,198),(678,12,1010,198),
       (75,226,459,444),(488,226,698,444),(723,226,1010,444),
       (16,470,300,685),(327,470,590,685),(619,470,921,685),
       (79,713,307,1007),(334,713,565,1007),(594,713,818,1007)]
rng=np.random.default_rng(3101);N=1024;step=128;sz=180;o=sz-step
w=np.ones(sz);w[:o]=np.sin((np.arange(o)+.5)/o*np.pi*.5)**2;w[-o:]=w[:o][::-1];weight=w[:,None]*w[None,:]
acc=[np.zeros((N,N,3)) for _ in maps];total=np.zeros((N,N));placements=[]
for y in range(0,N,step):
 for x in range(0,N,step):
  r=rects[int(rng.integers(len(rects)))];sx=int(rng.integers(r[0],r[2]-sz+1));sy=int(rng.integers(r[1],r[3]-sz+1))
  xx=(x+np.arange(sz))%N;yy=(y+np.arange(sz))%N
  dy,dx=np.ix_(yy,xx);total[dy,dx]+=weight
  for a,m in zip(acc,maps):a[dy,dx]+=m[sy:sy+sz,sx:sx+sz]*weight[:,:,None]
  placements.append([x,y,sx,sy,sz])
assert float(total.min())>.999 and len(placements)==64
receipt={'source':'https://polyhaven.com/a/marble_01','license':'CC0, existing project source','method':'periodic paired photographed interior tile quilt; no color/scale enhancement or invented detail','source_hashes':{f:hashlib.sha256((source/f).read_bytes()).hexdigest() for f in fn},'output':{},'crop_rects':rects,'placements':placements}
for a,f in zip(acc,fn):
 a=a/total[:,:,None]
 if f=='nor_gl.jpg':
  v=a/127.5-1.;v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-6);a=(v+1.)*127.5
 a=np.uint8(np.clip(np.round(a),0,255));p=out/(P.Path(f).stem+'.png');Image.fromarray(a).save(p)
 # Actual seam adjacency, compare to adjacent non-seam average; no hard cut line.
 seam=(np.abs(a[0].astype(float)-a[-1]).mean()+np.abs(a[:,0].astype(float)-a[:,-1]).mean())*.5
 adjacent=(np.abs(np.diff(a.astype(float),axis=0)).mean()+np.abs(np.diff(a.astype(float),axis=1)).mean())*.5
 assert seam<max(adjacent*2.5,2.0),(f,seam,adjacent)
 receipt['output'][p.name]={'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'size':[N,N],'seam_mae':float(seam),'adjacent_mae':float(adjacent)}
(out/'derivative-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(json.dumps(receipt['output']))
