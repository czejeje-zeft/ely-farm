from pathlib import Path
import json,struct,hashlib
import numpy as np
from scipy.spatial import cKDTree
D=Path('assets/source-animals-a21');manifest=json.loads((D/'manifest.json').read_text(encoding='utf-8'))
def load(name):
 b=(D/name).read_bytes();n=struct.unpack_from('<I',b,12)[0];return json.loads(b[20:20+n]),bytearray(b[28+n:])
def read(g,d,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];dtype={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4',5122:'<i2'}[a['componentType']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];s=np.dtype(dtype).itemsize
 return np.ndarray((a['count'],k),dtype=dtype,buffer=d,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*s),s)),a
src,srcdata=load('tevy-cow-lod0.glb');sp=src['meshes'][0]['primitives'][0];S,_=read(src,srcdata,sp['attributes']['POSITION']);J,_=read(src,srcdata,sp['attributes']['JOINTS_0']);W,wa=read(src,srcdata,sp['attributes']['WEIGHTS_0'])
S=S.copy();J=J.copy();W=W.astype(float);W=W/np.maximum(W.sum(1)[:,None],1e-9)
tree=cKDTree(S);lo=S.min(0);hi=S.max(0);new=[]
for r in manifest['files']:
 if r['file'] not in ['grab3d-cow-lod0.glb','grab3d-cow-lod1.glb']:continue
 g,data=load(r['file']);p=g['meshes'][0]['primitives'][0];P,a=read(g,data,p['attributes']['POSITION']);P0=P.copy();tlo=P0.min(0);thi=P0.max(0);scale=(hi-lo)/(thi-tlo);Pnew=(P0-tlo)*scale+lo;P[:]=Pnew;a.update(min=Pnew.min(0).tolist(),max=Pnew.max(0).tolist());del P
 for name in ['NORMAL','TANGENT']:
  if name not in p['attributes']:continue
  v,_=read(g,data,p['attributes'][name]);q=v[:,:3].copy()/(scale if name=='NORMAL' else 1/scale);q/=np.maximum(np.linalg.norm(q,axis=1)[:,None],1e-8);v[:,:3]=q;del v
 # Transfer weighted skin by measured rest-space nearest surface. Head and legs may mismatch; review before use.
 dist,nn=tree.query(Pnew,k=8);coeff=1./np.maximum(dist,.008)**2;coeff/=coeff.sum(1)[:,None];weights=np.zeros((len(Pnew),len(src['skins'][0]['joints'])))
 for k in range(8):
  for j in range(4):np.add.at(weights,(np.arange(len(Pnew)),J[nn[:,k],j]),coeff[:,k]*W[nn[:,k],j])
 ids=np.argsort(weights,axis=1)[:,-4:][:,::-1];w=np.take_along_axis(weights,ids,axis=1);w/=w.sum(1)[:,None];assert np.max(np.abs(w.sum(1)-1))<1e-7
 def attr(arr,typ,ctype,target=None,limits=False):
  arr=np.ascontiguousarray(arr);b=arr.tobytes();off=len(data);data.extend(b+b'\0'*((-len(b))%4));v={'buffer':0,'byteOffset':off,'byteLength':len(b)}
  if target:v['target']=target
  g['bufferViews'].append(v);a={'bufferView':len(g['bufferViews'])-1,'componentType':ctype,'count':len(arr),'type':typ}
  if limits:a.update(min=arr.min(0).reshape(-1).tolist(),max=arr.max(0).reshape(-1).tolist())
  g['accessors'].append(a);return len(g['accessors'])-1
 p['attributes']['JOINTS_0']=attr(ids.astype('<u2'),'VEC4',5123,34962);p['attributes']['WEIGHTS_0']=attr(w.astype('<f4'),'VEC4',5126,34962)
 # Source skeleton and clip transforms are exactly preserved. Remove source mesh node and append target mesh.
 nodes=json.loads(json.dumps(src['nodes']));mesh_index=next(i for i,n in enumerate(nodes) if 'mesh' in n);nodes[mesh_index]={'name':'HolsteinDetailed','mesh':0,'skin':0};g['nodes']=nodes;g['scenes']=json.loads(json.dumps(src['scenes']));g['scene']=src.get('scene',0)
 srcskin=json.loads(json.dumps(src['skins'][0]));ib,aa=read(src,srcdata,srcskin['inverseBindMatrices']);srcskin['inverseBindMatrices']=attr(ib.copy(),'MAT4',5126);g['skins']=[srcskin]
 animations=[];cache={}
 for animation in src['animations']:
  q=json.loads(json.dumps(animation))
  for sampler in q['samplers']:
   for slot in ['input','output']:
    idx=sampler[slot]
    if idx not in cache:
     v,a=read(src,srcdata,idx);cache[idx]=attr(v.copy(),a['type'],a['componentType'],limits=slot=='input')
    sampler[slot]=cache[idx]
  animations.append(q)
 g['animations']=animations;g['asset']['generator']='Ely Farm original source-to-source skin transfer; Grab3D CC0 mesh/texture, Tevy CC0 animation'
 g['buffers'][0]['byteLength']=len(data);j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4);dest=D/('rigged-'+r['file']);dest.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(data))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data);new.append({**r,'asset':'rigged-grab3d-cow','file':dest.name,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'bytes':dest.stat().st_size,'animations':[a['name'] for a in animations],'joints':[len(srcskin['joints'])],'rig_source_sha256':hashlib.sha256((D/'tevy-cow-lod0.glb').read_bytes()).hexdigest(),'nearest_surface_median_m':float(np.median(dist[:,0])),'nearest_surface_p95_m':float(np.percentile(dist[:,0],95)),'derivative':'Grab3D detailed coat mesh with Tevy CC0 skeleton and unmodified animation clips; vertex weights transferred by local nearest rest surface; must visually inspect mismatch.'});print(dest.name,new[-1]['nearest_surface_median_m'],new[-1]['nearest_surface_p95_m'])
manifest['files']=[r for r in manifest['files'] if r['asset']!='rigged-grab3d-cow']+new;(D/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf-8')
