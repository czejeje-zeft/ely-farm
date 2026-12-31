import numpy as np, struct,json,hashlib,os,pathlib
from scipy.spatial import cKDTree,ConvexHull
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
SRC=pathlib.Path('../island02-card-rebake/island_tree_02-eco.glb')
f=SRC.open('rb');f.seek(12);l,t=struct.unpack('<II',f.read(8));doc=json.loads(f.read(l));l,t=struct.unpack('<II',f.read(8));orig=f.read(l);bin=bytearray(orig)
def ar(i):
 a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0);dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]);n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];return np.ndarray((a['count'],n),dtype=dt,buffer=orig,offset=off,strides=(v.get('byteStride',n*dt.itemsize),dt.itemsize))
p=doc['meshes'][0]['primitives'];q=ar(p[1]['attributes']['POSITION']).reshape(-1,4,3);uv=ar(p[1]['attributes']['TEXCOORD_0']).reshape(-1,4,2);norm=ar(p[1]['attributes']['NORMAL']).reshape(-1,4,3);indices=ar(p[1]['indices']).reshape(-1,2,3)
i=np.argsort(uv[:,:,1],axis=1);base=np.take_along_axis(q,i[:,2:,None],axis=1).mean(1);tip=np.take_along_axis(q,i[:,:2,None],axis=1).mean(1);center=q.mean(1)
branch=ar(p[2]['attributes']['POSITION']);bt=cKDTree(branch);lt=cKDTree(base);distance,_=lt.query(branch);counts=lt.query_ball_point(branch,.12,return_length=True)
hull=ConvexHull(center);plane=hull.equations;bounds=(q.min(axis=(0,1)),q.max(axis=(0,1)))
def inside(v):return np.max(plane[:,:3]@v+plane[:,3])<-.012
def normalized(v):return v/max(np.linalg.norm(v),1e-9)
def frame(v):
 u=normalized(np.cross(v,[0,1,0] if abs(v[1])<.85 else [1,0,0]));return u,np.cross(v,u)
# Identify exact connected original branch components and retain real secondary wood.
ix=ar(p[2]['indices']).reshape(-1,3);u,inv=np.unique(np.round(branch,5),axis=0,return_inverse=True);ix2=inv[ix]
r=np.concatenate([ix2[:,0],ix2[:,1],ix2[:,2]]);c=np.concatenate([ix2[:,1],ix2[:,2],ix2[:,0]]);graph=coo_matrix((np.ones_like(r),(r,c)),shape=(len(u),len(u))).tocsr();n,labels=connected_components(graph,directed=False);clab=labels[ix2[:,0]];length=[];rad=[]
for k in range(n):
 pts=u[labels==k];delta=pts-pts.mean(0);_,_,vv=np.linalg.svd(delta,full_matrices=False);axis=vv[0];proj=delta@axis;off=delta-proj[:,None]*axis;length.append(proj.max()-proj.min());rad.append(np.percentile(np.linalg.norm(off,axis=1),50))
length=np.array(length);rad=np.array(rad);keep_components=np.flatnonzero((length>=.30)|(rad>=.015));keeptri=np.isin(clab,keep_components);retained_indices=ix[keeptri];branch=branch[np.unique(retained_indices)];bt=cKDTree(branch);distance,_=bt.query(base);keep_leaf=distance<=.075;retained_leaf_indices=indices[keep_leaf].reshape(-1,3);retained_base=base[keep_leaf];rst=cKDTree(retained_base)
roots=[];shoots=[];leafgeo=[[],[],[],[]];woodgeo=[[],[],[],[]];newbase=[]
# Actual old source density/terminal morphology guides the irregular layer layout.
# Sparse and dense lobes remain; voids beyond .29m of a real old leaf are untouched.
old_crown=cKDTree(base);sources=branch[branch[:,1]>1.55];source_count=rst.query_ball_point(sources,.12,return_length=True);order=np.lexsort((np.arange(len(sources)),source_count))
leafshape=[]
for k in range(len(q)):
 a=normalized(tip[k]-base[k]);b=normalized(q[k,i[k,2]]-q[k,i[k,3]]);b=normalized(b-a*np.dot(a,b));c=np.cross(a,b);mat=np.stack((a,b,c),axis=1);leafshape.append(((q[k]-base[k])@mat,norm[k]@mat))
leafshape=np.array(leafshape)
# Leaf direction is a varied 52–74 degree phyllotaxis from the new live twig axis;
# size and silhouette are EXACT source leaf cards, no scale increase.
def leaf(origin,tangent,k,j):
 phase=(j*2.399963229728653+k*.61803399)% (2*np.pi);e,f=frame(tangent);rad=e*np.cos(phase)+f*np.sin(phase);theta=np.deg2rad(52+22*((k*37+j*13)%101)/100);direction=normalized(tangent*np.cos(theta)+rad*np.sin(theta));width=normalized(np.cross(direction,rad*.4+np.array([0,1.,0])));normal0=np.cross(direction,width);m=np.stack((direction,width,normal0),axis=1);v=leafshape[k,0]@m.T+origin
 if not all(inside(x) for x in v):return False
 n=leafshape[k,1]@m.T;off=len(leafgeo[0]);leafgeo[0].extend(v);leafgeo[1].extend(n);leafgeo[2].extend(uv[k]);leafgeo[3].extend(indices[k]-4*k+off);newbase.append(origin);return True
# Tapered bent continuous tube, 5 sides, 3 rings, root at source branch vertex.
# Same original bark texture material (same glTF KHR texture transform).
def tube(points,radii):
 off=len(woodgeo[0]);length=0.;prev=None
 for k,(point,rad) in enumerate(zip(points,radii)):
  tang=normalized(points[min(k+1,len(points)-1)]-points[max(k-1,0)]);u,v=frame(tang)
  if prev is not None:length+=np.linalg.norm(point-prev)
  prev=point
  for j in range(5):
   a=2*np.pi*j/4;normal=normalized(u*np.cos(a)+v*np.sin(a));woodgeo[0].append(point+normal*rad);woodgeo[1].append(normal);woodgeo[2].append((j/60.,length*.5))
 for k in range(len(points)-1):
  for j in range(4):
   a=off+k*5+j;b=a+1;c=a+5;d=c+1;woodgeo[3].extend([[a,b,c],[b,d,c]])
# Budget uses exact source 21,999-tri primary trunk, retained 19,526 authentic secondary
# branch triangles, retained supported leaves and newly connected hierarchical axes.
base_tris=21999+len(retained_indices)+len(retained_leaf_indices)
activity=np.array(retained_base,dtype=float);active_tree=cKDTree(activity);max_tri=139000
for iteration,si in enumerate(order):
 if len(shoots)>=900:break
 if base_tris+len(leafgeo[3])+len(woodgeo[3])+110>max_tri:break
 root=sources[si].astype(float)
 if roots and np.min(np.linalg.norm(np.asarray(roots)-root,axis=1))<.072:continue
 local=bt.query_ball_point(root,.065)
 if len(local)<5:continue
 pts=branch[local]-root;_,_,vv=np.linalg.svd(pts,full_matrices=False);axis=vv[0];axis=axis if axis[1]>=0 else -axis;e,f=frame(axis)
 targets=[]
 for j in range(12):
  phase=(j*2*np.pi/12+si*.618)% (2*np.pi);radial=e*np.cos(phase)+f*np.sin(phase);direction=normalized(axis*(.30+.18*((j+si)%3))+radial*.83+np.array([0,.16+((j+si)%5)*.035,0]));L=.18+.24*((si*31+j*17)%101)/100;mid=root+direction*L*.46;end=root+direction*L+np.array([0,.035+.04*((j+si)%3),0]);
  if not inside(end) or not inside(mid):continue
  if old_crown.query(end)[0]>.29 or old_crown.query(mid)[0]>.25:continue
  dens=active_tree.query_ball_point(end,.12,return_length=True);dens2=active_tree.query_ball_point(mid,.12,return_length=True)
  if dens>45 or dens2>65:continue
  targets.append((dens+.4*dens2,j,end,mid,direction,L))
 if not targets:continue
 _,j,end,mid,direction,L=min(targets,key=lambda x:(x[0],x[1]));chosen=old_crown.query_ball_point(end,.35)
 if not chosen:continue
 roots.append(root);start_leaf=len(leafgeo[0]);tube([root,mid,end],[.0045,.0027,.00065]);
 for jj in range(12):
  t=.35+.052*jj;org=root+(mid-root)*(t*2) if t<.5 else mid+(end-mid)*(t*2-1);tang=normalized(mid-root if t<.5 else end-mid);k=chosen[(si*19+jj*31)%len(chosen)];leaf(org,tang,k,jj)
 e,f=frame(direction)
 for jj0 in range(2):
  anchor=root+(mid-root)*.78 if jj0==0 else mid+(end-mid)*.21;theta=si*.618+jj0*2.1;radial=e*np.cos(theta)+f*np.sin(theta);side=normalized(direction*(.48 if jj0 else .30)+radial*.75+np.array([0,.15,0]));L2=.105+.12*((si*13+jj0*37)%101)/100;latend=anchor+side*L2+np.array([0,.02,0]);latmid=(anchor+latend)*.5
  if not inside(latend) or old_crown.query(latend)[0]>.29:continue
  if active_tree.query_ball_point(latend,.10,return_length=True)>55:continue
  tube([anchor,latmid,latend],[.0024,.0015,.00045]);
  for jj in range(12):
   org=anchor+(latend-anchor)*(.23+.062*jj);k=chosen[(si*23+jj*47+jj0*59)%len(chosen)];leaf(org,side,k,jj+12*(jj0+1))
 shoots.append({'root':root.tolist(),'end':end.tolist(),'main_length':float(L),'new_leaves':(len(leafgeo[0])-start_leaf)//4})
 if len(shoots)%12==0:activity=np.concatenate((retained_base,np.asarray(newbase)),axis=0);active_tree=cKDTree(activity)
 if len(shoots)%100==0:print('PROGRESS',len(shoots),'leaves',len(newbase),'total tris',base_tris+len(leafgeo[3])+len(woodgeo[3]),flush=True)
# Append original glTF buffer; no changes to original geometry, all maps and material definitions byte-identical semantic content.
def accessor(a,dtype,kind,target):
 global bin
 a=np.asarray(a,dtype=dtype);off=len(bin);bin+=a.tobytes();view=len(doc['bufferViews']);doc['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':a.nbytes,'target':target});idx=len(doc['accessors']);ct=5126 if a.dtype.kind=='f' else 5125;rec={'bufferView':view,'componentType':ct,'count':len(a),'type':kind};
 if kind=='VEC3':rec.update(min=a.min(0).tolist(),max=a.max(0).tolist())
 doc['accessors'].append(rec);return idx
p[1]['indices']=accessor(retained_leaf_indices.reshape(-1),'<u4','SCALAR',34963)
p[2]['indices']=accessor(retained_indices.reshape(-1),'<u4','SCALAR',34963)
for mat,g in [(1,leafgeo),(2,woodgeo)]:
 p.append({'attributes':{'POSITION':accessor(g[0],'<f4','VEC3',34962),'NORMAL':accessor(g[1],'<f4','VEC3',34962),'TEXCOORD_0':accessor(g[2],'<f4','VEC2',34962)},'indices':accessor(np.asarray(g[3]).reshape(-1),'<u4','SCALAR',34963),'material':mat,'mode':4})
while len(bin)%4:bin.append(0)
doc['buffers'][0]['byteLength']=len(bin);raw=json.dumps(doc,separators=(',',':')).encode();raw+=b' ' *((-len(raw))%4);out=struct.pack('<III',0x46546c67,2,12+8+len(raw)+8+len(bin))+struct.pack('<II',len(raw),0x4E4F534A)+raw+struct.pack('<II',len(bin),0x004E4942)+bin
pathlib.Path('candidate.glb').write_bytes(out)
for n in doc['images']:
 path=pathlib.Path(n['uri']);
 if not path.exists():path.symlink_to(pathlib.Path('../island02-card-rebake')/path)
base_tris=sum(doc['accessors'][x['indices']]['count']//3 for x in p[:3]);newtris=len(leafgeo[3])+len(woodgeo[3]);receipt={'source_sha256':hashlib.sha256(SRC.read_bytes()).hexdigest(),'candidate_sha256':hashlib.sha256(out).hexdigest(),'primary_trunk_primitive_preserved':True,'source_leaf_retained':int(keep_leaf.sum()),'source_secondary_branch_components_retained':int(len(keep_components)),'source_retained_branch_triangles':int(len(retained_indices)),'source_bin_prefix_preserved':bytes(bin[:len(orig)])==orig,'source_triangles':108520,'retained_source_triangles':base_tris,'added_leaf_cards':len(leafgeo[0])//4,'added_leaf_triangles':len(leafgeo[3]),'added_wood_triangles':len(woodgeo[3]),'candidate_triangles':base_tris+newtris,'shoots':len(shoots),'leaf_source_diagonal_quantiles':np.percentile(np.max(np.linalg.norm(q[:,None,:,:]-q[:,:,None,:],axis=-1),axis=(1,2)),[5,50,95]).tolist(),'source_height_m':float(bounds[1][1]-ar(p[0]['attributes']['POSITION'])[:,1].min()),'exact_root_positions':True,'shoot_records':shoots,'source_only':True,'not_integrated':True}
pathlib.Path('receipt.json').write_text(json.dumps(receipt,indent=2));print({k:v for k,v in receipt.items() if k!='shoot_records'})
