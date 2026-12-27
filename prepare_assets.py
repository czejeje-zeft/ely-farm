import numpy as np,json,os,shutil
from pathlib import Path
from PIL import Image
root=Path('/tmp/estate-assets'); out=Path('dist/models')
rng=np.random.default_rng(3625)
def load(a):
 p=root/a; d=json.load(open(p/(a+'_1k.gltf'))); b=(p/(a+'.bin')).read_bytes()
 def acc(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];nc={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];size=np.dtype(typ).itemsize
  return np.ndarray((a['count'],nc),dtype=typ,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',size*nc),size)).copy()
 return d,acc,p
def save(name,prims):
 desc=[];binout=bytearray()
 for p,n,u,idx,tex in prims:
  part={'textures':tex,'verts':len(p),'indices':len(idx)}
  for key,arr in [('pos',p),('normal',n),('uv',u),('index',idx)]:
   arr=np.asarray(arr,dtype='<u4' if key=='index' else '<f4')
   part[key]=len(binout);binout.extend(arr.tobytes())
  desc.append(part)
 (out/(name+'.bin')).write_bytes(binout)
 (out/(name+'.json')).write_text(json.dumps(desc,separators=(',',':')))
def textures(p,d,pr):
 mat=d['materials'][pr['material']];res=[]
 for o in [mat['pbrMetallicRoughness'].get('baseColorTexture'),mat.get('normalTexture')]:
  if not o:res.append(None);continue
  f=d['images'][d['textures'][o['index']]['source']]['uri'];src=p/f;name=src.name
  if not (out/name).exists():
   im=Image.open(src); im.thumbnail((1024,1024));im.convert('RGB').save(out/name,quality=86,optimize=True)
  res.append(name)
 return res
def mesh(a,pr,d,p,acc):
 v=acc(pr['attributes']['POSITION']);n=acc(pr['attributes']['NORMAL']);u=acc(pr['attributes']['TEXCOORD_0']); idx=acc(pr['indices']).reshape(-1,3)
 tex=textures(p,d,pr)
 mat=d['materials'][pr['material']];tr=mat['pbrMetallicRoughness'].get('baseColorTexture',{}).get('extensions',{}).get('KHR_texture_transform',{});u=u*np.array(tr.get('scale',[1,1]))+np.array(tr.get('offset',[0,0]))
 return v,n,u,idx,tex
d,acc,p=load('island_tree_02'); parts=[]
for i,pr in enumerate(d['meshes'][0]['primitives']):
 v,n,u,idx,tex=mesh('island_tree_02',pr,d,p,acc)
 # Position asset at trunk base; original tree is 3.4 m tall.
 v[:,2]-=.9;v[:,1]+=.017;v/=3.407
 if i==0:
  # Keep all trunk triangles, detailed bark.
  v,n,u,idx=v,n,u,idx.ravel()
 else:
  # Retain a spatially distributed subset, reconstruct foliage coverage with full original texture.
  limit=32000 if i==1 else 8500
  center=v[idx].mean(1);area=np.linalg.norm(np.cross(v[idx[:,1]]-v[idx[:,0]],v[idx[:,2]]-v[idx[:,0]]),axis=1)
  # Favor larger leaf surfaces then stratify across crown.
  q=np.maximum(area,1e-9)**.45;q/=q.sum()
  chosen=rng.choice(len(idx),min(limit,len(idx)),replace=False,p=q);tri=idx[chosen];vv=v[tri];cent=vv.mean(1,keepdims=True)
  enlarge=2.35 if i==1 else 1.7;v=(cent+(vv-cent)*enlarge).reshape(-1,3);n=n[tri].reshape(-1,3);u=u[tri].reshape(-1,2);idx=np.arange(len(v))
 parts.append((v,n,u,idx,tex))
save('tree',parts)
d,acc,p=load('grass_bermuda_01');m=[]
for k in [3,4,5,6,7,8,15,16,17,18,19,20]:
 pr=d['meshes'][k]['primitives'][0];v,n,u,idx,tex=mesh('grass_bermuda_01',pr,d,p,acc);m.append((v,n,u,idx.ravel(),tex))
# create actual dense turf patch from 110 clumps with varying rotation, no stylized triangles
P=[];N=[];U=[];I=[];start=0
for j in range(110):
 v,n,u,idx,tex=m[j%len(m)];ang=rng.uniform(0,6.28);R=np.array([[np.cos(ang),0,np.sin(ang)],[0,1,0],[-np.sin(ang),0,np.cos(ang)]])
 pos=v@R.T*rng.uniform(.85,1.5)+[rng.uniform(-.48,.48),.005,rng.uniform(-.48,.48)]
 P.append(pos);N.append(n@R.T);U.append(u);I.append(idx+start);start+=len(v)
save('turf',[(np.concatenate(P),np.concatenate(N),np.concatenate(U),np.concatenate(I),m[0][-1])])
print('BROWSER MODELS',[(f.name,f.stat().st_size) for f in out.glob('*.bin')])
d,acc,p=load('tree_small_02');parts=[]
for i,pr in enumerate(d['meshes'][0]['primitives']):
 v,n,u,idx,tex=mesh('tree_small_02',pr,d,p,acc);v[:,1]+=.024;v/=4.557
 if i<2:
  limit=10000 if i==0 else 35000
  area=np.linalg.norm(np.cross(v[idx[:,1]]-v[idx[:,0]],v[idx[:,2]]-v[idx[:,0]]),axis=1);q=np.maximum(area,1e-9)**.55;q/=q.sum()
  tri=idx[rng.choice(len(idx),min(limit,len(idx)),replace=False,p=q)];vv=v[tri];cent=vv.mean(1,keepdims=True)
  v=(cent+(vv-cent)*(1.65 if i==0 else 3.0)).reshape(-1,3);n=n[tri].reshape(-1,3);u=u[tri].reshape(-1,2);idx=np.arange(len(v))
 else:idx=idx.ravel()
 parts.append((v,n,u,idx,tex))
save('tree2',parts)
# Include real fern mesh for housing garden. Combine shape variants with accurate textures.
d,acc,p=load('fern_02');pr=d['meshes'][0]['primitives'][0];v,n,u,idx,tex=mesh('fern_02',pr,d,p,acc);v[:,1]-=v[:,1].min();v/=max(.1,v[:,1].max());save('fern',[(v,n,u,idx.ravel(),tex)])
