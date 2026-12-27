from pathlib import Path
import numpy as np, json, math
from PIL import Image
root=Path('/tmp/estate-assets'); out=Path('dist/models')
rng=np.random.default_rng(56225)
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
def getmat(d,p,pr):
 mat=d['materials'][pr['material']];P=mat['pbrMetallicRoughness'];res=[]
 for o in [P.get('baseColorTexture'),mat.get('normalTexture')]:
  if not o:res.append(None);continue
  f=d['images'][d['textures'][o['index']]['source']]['uri'];src=p/f;name=src.name
  if not (out/name).exists():
   im=Image.open(src);im.thumbnail((1024,1024));im.convert('RGBA' if src.suffix=='.png' else 'RGB').save(out/name,quality=90)
  res.append(name)
 return res
def readmesh(d,acc,p,pr):
 v=acc(pr['attributes']['POSITION']);n=acc(pr['attributes']['NORMAL']);u=acc(pr['attributes']['TEXCOORD_0']);idx=acc(pr['indices']).reshape(-1,3)
 mat=d['materials'][pr['material']];tr=mat['pbrMetallicRoughness'].get('baseColorTexture',{}).get('extensions',{}).get('KHR_texture_transform',{});u=u*np.array(tr.get('scale',[1,1]))+np.array(tr.get('offset',[0,0]))
 return v,n,u,idx,getmat(d,p,pr)
for asset,name in [('island_tree_01','tree'),('jacaranda_tree','tree2')]:
 d,acc,p=load(asset);parts=[]
 prs=d['meshes'][0]['primitives'];h=max(d['accessors'][pr['attributes']['POSITION']]['max'][1] for pr in prs);low=min(d['accessors'][pr['attributes']['POSITION']]['min'][1] for pr in prs);width=max(d['accessors'][pr['attributes']['POSITION']]['max'][0] for pr in prs)-min(d['accessors'][pr['attributes']['POSITION']]['min'][0] for pr in prs)
 for pr in prs:
  v,n,u,idx,tex=readmesh(d,acc,p,pr);v[:,1]-=low;v/=h-low
  material=d['materials'][pr['material']]['name']
  if 'leaves' in material:limit=42000;expand=math.sqrt(len(idx)/limit)*.95
  elif 'branch' in material:limit=9000;expand=2.25
  else:limit=18000;expand=1.05
  if len(idx)>limit:
   area=np.linalg.norm(np.cross(v[idx[:,1]]-v[idx[:,0]],v[idx[:,2]]-v[idx[:,0]]),axis=1);q=np.maximum(area,1e-12)**.6;q/=q.sum()
   tri=idx[rng.choice(len(idx),limit,replace=False,p=q)];vv=v[tri];cent=vv.mean(1,keepdims=True)
   if 'trunk' in material or ('branch' not in material and 'leaves' not in material):
    # retain closed bark geometry rather than randomly perforating trunk
    use=np.arange(len(idx))[::max(1,math.ceil(len(idx)/limit))];tri=idx[use];vv=v[tri];cent=vv.mean(1,keepdims=True);expand=1.1
   v=(cent+(vv-cent)*expand).reshape(-1,3);n=n[tri].reshape(-1,3);u=u[tri].reshape(-1,2);idx=np.arange(len(v))
  else:idx=idx.ravel()
  parts.append((v,n,u,idx,tex))
 save(name,parts);print(name,h,low,width/(h-low),flush=True)
# Multiple actual flowering models. Normalize to natural visible bed-sized clumps.
for asset,name,k in [('flower_gazania','flower2',0),('flower_ursinia','flower3',0),('nettle_plant','shrub',0)]:
 d,acc,p=load(asset);pr=d['meshes'][k]['primitives'][0];v,n,u,idx,tex=readmesh(d,acc,p,pr);v[:,0]-=(v[:,0].max()+v[:,0].min())/2;v[:,2]-=(v[:,2].max()+v[:,2].min())/2;v[:,1]-=v[:,1].min();v*=.48/max(v[:,1].max(),.01) if name!='shrub' else .55/max(v[:,1].max(),.01);save(name,[(v,n,u,idx.ravel(),tex)])
 print(name,len(v),flush=True)
