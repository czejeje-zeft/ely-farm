from pathlib import Path
import numpy as np,json
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def build(key):
 p=Path.home()/'ely-farm-tools/tree-a26'/key;g=json.loads((p/'masked.gltf').read_text());raw=np.memmap(p/g['buffers'][0]['uri'],dtype='uint8',mode='r')
 def access(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];dtype={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];width=np.dtype(dtype).itemsize
  return np.ndarray((a['count'],k),dtype=dtype,buffer=raw,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*width),width)),a
 out=open(p/'leafcards.bin','wb');views=[];accessors=[];offset=0;reports=[]
 def add(a,typ,ctype,target,limits=False):
  nonlocal offset
  b=np.ascontiguousarray(a).tobytes();pad=(-len(b))%4;out.write(b);out.write(b'\0'*pad);views.append({'buffer':0,'byteOffset':offset,'byteLength':len(b),'target':target});offset+=len(b)+pad
  q={'bufferView':len(views)-1,'componentType':ctype,'type':typ,'count':len(a)}
  if limits:q.update(min=a.min(0).reshape(-1).tolist(),max=a.max(0).reshape(-1).tolist())
  accessors.append(q);return len(accessors)-1
 for mesh in g['meshes']:
  for pr in mesh['primitives']:
   attrs=pr['attributes'];tri,_=access(pr['indices']);tri=tri.reshape(-1,3);P,_=access(attrs['POSITION']);original=len(tri);mat=g['materials'][pr['material']]['name']
   if 'leav' not in mat.lower():
    new={}
    for name,i in attrs.items():
     ar,a=access(i);new[name]=add(ar,a['type'],a['componentType'],34962,name=='POSITION')
    pr['attributes']=new;pr['indices']=add(tri.reshape(-1).astype('<u4'),'SCALAR',5125,34963);continue
   U,_=access(attrs['TEXCOORD_0']);N,_=access(attrs['NORMAL'])
   u=np.repeat(tri[:,0],2);v=tri[:,1:].reshape(-1);graph=coo_matrix((np.ones(len(u),dtype=np.uint8),(u,v)),shape=(len(P),len(P))).tocsr();del u,v
   count,label=connected_components(graph,directed=False,return_labels=True);del graph
   n=np.maximum(1,np.bincount(label,minlength=count));tri_count=np.bincount(label[tri[:,0]],minlength=count)
   def mean(v):return np.bincount(label,weights=v,minlength=count)/n
   mp=np.stack([mean(P[:,i]) for i in range(3)],1);mu=np.stack([mean(U[:,i]) for i in range(2)],1);cv=np.zeros((count,2,2));cross=np.zeros((count,2,3))
   for i in range(2):
    for j in range(2):cv[:,i,j]=mean(U[:,i]*U[:,j])-mu[:,i]*mu[:,j]
    for j in range(3):cross[:,i,j]=mean(U[:,i]*P[:,j])-mu[:,i]*mp[:,j]
   cv[:,0,0]+=1e-9;cv[:,1,1]+=1e-9;affine=np.linalg.solve(cv,cross)
   umin=np.full((count,2),np.inf);umax=np.full((count,2),-np.inf);pmin=np.full((count,3),np.inf);pmax=np.full((count,3),-np.inf)
   for i in range(2):np.minimum.at(umin[:,i],label,U[:,i]);np.maximum.at(umax[:,i],label,U[:,i])
   for i in range(3):np.minimum.at(pmin[:,i],label,P[:,i]);np.maximum.at(pmax[:,i],label,P[:,i])
   uv=np.stack([np.stack([umin[:,0],umin[:,1]],1),np.stack([umax[:,0],umin[:,1]],1),np.stack([umax[:,0],umax[:,1]],1),np.stack([umin[:,0],umax[:,1]],1)],1)
   pos=mp[:,None,:]+np.einsum('nki,nij->nkj',uv-mu[:,None,:],affine)
   ext=np.linalg.norm(pmax-pmin,axis=1);extent=np.max(np.linalg.norm(pos-mp[:,None,:],axis=2),axis=1)*2
   shrink=np.minimum(1.,1.30*np.maximum(ext,.001)/np.maximum(extent,.001));pos=mp[:,None,:]+(pos-mp[:,None,:])*shrink[:,None,None]
   norms=np.stack([mean(N[:,i]) for i in range(3)],1);norms/=np.maximum(1e-7,np.linalg.norm(norms,axis=1))[:,None]
   area=np.linalg.norm(np.cross(pos[:,1]-pos[:,0],pos[:,3]-pos[:,0]),axis=1);good=(tri_count>0)&(n>=3)&(area>1e-7)&np.isfinite(pos).all(axis=(1,2))
   idx=np.flatnonzero(good);pv=pos[idx];uv=uv[idx];nn=np.repeat(norms[idx,None,:],4,axis=1);orient=np.einsum('ni,ni->n',np.cross(pv[:,1]-pv[:,0],pv[:,2]-pv[:,0]),norms[idx]);base=np.arange(len(idx),dtype=np.uint32)[:,None]*4
   pattern=np.tile(np.array([0,1,2,0,2,3],np.uint32),(len(idx),1));pattern[orient<0]=np.array([0,2,1,0,3,2],np.uint32);ix=(base+pattern).reshape(-1)
   pr['attributes']={'POSITION':add(pv.reshape(-1,3).astype('<f4'),'VEC3',5126,34962,True),'NORMAL':add(nn.reshape(-1,3).astype('<f4'),'VEC3',5126,34962),'TEXCOORD_0':add(uv.reshape(-1,2).astype('<f4'),'VEC2',5126,34962)};pr['indices']=add(ix.astype('<u4'),'SCALAR',5125,34963)
   report={'mesh':mesh.get('name'),'source_material':mat,'source_leaf_components':int(count),'retained_leaf_cards':len(idx),'source_leaf_triangles':original,'card_triangles':len(ix)//3,'UV_affine_card_extent_ratio_p95':float(np.percentile(extent[good]/np.maximum(ext[good],.001),95)),'original_alpha_preserved':True};reports.append(report);print(key,report,flush=True)
 out.close();assert reports
 g['accessors']=accessors;g['bufferViews']=views;g['buffers']=[{'uri':'leafcards.bin','byteLength':offset}];(p/'leafcards.gltf').write_text(json.dumps(g,separators=(',',':')),encoding='utf-8');(p/'leafcards-report.json').write_text(json.dumps(reports,indent=2),encoding='utf-8')
for key in ['island_tree_01','island_tree_02']:build(key)
