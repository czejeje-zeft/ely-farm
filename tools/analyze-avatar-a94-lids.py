"""Analyze original A80 source eyelid rig and actual skin aperture geometry.
Official MPFB DefaultEyeHelpers maps orbicularis03 upper, 04 lower. No fake
blink overlays; derive closure from actual source weighted vertices.
"""
from pathlib import Path
import json,struct,hashlib
import numpy as np
from scipy.spatial.transform import Rotation as R,Slerp
from scipy.spatial import cKDTree
from collections import Counter
root=Path(__file__).resolve().parents[1];p=root/'native/assets/avatar-a80-v3/farmer-a80-cornea-iris-eco.glb';r=p.read_bytes();l=struct.unpack_from('<I',r,12)[0];d=json.loads(r[20:20+l]);b=r[28+l:];nodes=d['nodes'];ids={n['name']:i for i,n in enumerate(nodes)};parent={c:i for i,n in enumerate(nodes) for c in n.get('children',[])};joints=d['skins'][0]['joints'];jn=[nodes[i]['name'] for i in joints]
def ac(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];return np.ndarray((a['count'],c),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',c*dt.itemsize),dt.itemsize)).copy()
rest=np.eye(4)[None].repeat(len(nodes),0)
for i,n in enumerate(nodes):rest[i,:3,:3]=R.from_quat(n.get('rotation',[0,0,0,1])).as_matrix();rest[i,:3,3]=n.get('translation',[0,0,0])
idle=rest.copy();clip=next(a for a in d['animations'] if a['name']=='Idle')
for ch in clip['channels']:
 s=clip['samplers'][ch['sampler']];i=ch['target']['node'];ts=ac(s['input']).ravel();v=ac(s['output']);k=ch['target']['path'];
 if k=='rotation':idle[i,:3,:3]=Slerp(ts,R.from_quat(v))([.16])[0].as_matrix()
 elif k=='translation':idle[i,:3,3]=[np.interp(.16,ts,v[:,j]) for j in range(3)]
def gp(loc):
 g={}
 def G(i):
  if i not in g:g[i]=G(parent[i])@loc[i] if i in parent else loc[i]
  return g[i]
 for i in joints:G(i)
 return g
G=gp(idle);restg=gp(rest);ib=ac(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
skin=next(q for q in d['meshes'][0]['primitives'] if d['materials'][q['material']]['name'].startswith('Human skin'));a=skin['attributes'];pos=ac(a['POSITION']);j=ac(a['JOINTS_0']);w=ac(a['WEIGHTS_0']);v4=np.c_[pos,np.ones(len(pos))];tri=ac(skin['indices']).reshape(-1,3)
def pose_points(loc,prim=skin):
 g=gp(loc);sk=np.array([g[i] for i in joints])@ib;a=prim['attributes'];v=ac(a['POSITION']);js=ac(a['JOINTS_0']);ws=ac(a['WEIGHTS_0']);return np.sum(np.einsum('vkij,vj->vki',sk[js],np.c_[v,np.ones(len(v))])*ws[:,:,None],axis=1)[:,:3]
world=pose_points(idle);uniq,imap=np.unique(np.round(pos,6),axis=0,return_inverse=True);edges=Counter(tuple(sorted((int(a),int(b)))) for t in imap[tri] for a,b in zip(t,np.roll(t,-1)) if a!=b);boundary=set(i for e,n in edges.items() if n==1 for i in e);boundmask=np.array([i in boundary for i in imap]);names=np.array(jn);eye_prim=next(q for q in d['meshes'][0]['primitives'] if d['materials'][q['material']]['name']=='Brown eyes');ep=pose_points(idle,eye_prim);lash=next(q for q in d['meshes'][0]['primitives'] if d['materials'][q['material']]['name']=='Eyelashes');lp=pose_points(idle,lash);lj=ac(lash['attributes']['JOINTS_0']);lw=ac(lash['attributes']['WEIGHTS_0']);report={}
for side in ['L','R']:
 eye=G[ids['eye.'+side]][:3,3];upper='orbicularis03.'+side;lower='orbicularis04.'+side
 near=(abs(world[:,0]-eye[0])<.020)&(abs(world[:,1]-eye[1])<.020)&(world[:,2]<eye[2]-.002)
 upw=np.sum(w*(names[j]==upper),1);loww=np.sum(w*(names[j]==lower),1);lup=np.sum(lw*(names[lj]==upper),1);llow=np.sum(lw*(names[lj]==lower),1)
 rep={'eye_center_m':eye.tolist(),'bone_origins':{n:G[ids[n]][:3,3].tolist() for n in [upper,lower]},'bone_basis':{n:G[ids[n]][:3,:3].tolist() for n in ['eye.'+side,upper,lower]},'near_skin_vertices':int(near.sum()),'near_boundary_vertices':int((near&boundmask).sum()),'upper_weighted_vertices':int((near&(upw>.45)).sum()),'lower_weighted_vertices':int((near&(loww>.45)).sum()),'lash_upper_weighted':int((lup>.45).sum()),'lash_lower_weighted':int((llow>.45).sum())}
 for key,m in [('upper_skin',near&(upw>.45)),('lower_skin',near&(loww>.45)),('boundary',near&boundmask),('upper_lash',lup>.45),('lower_lash',llow>.45)]:
  a0=lp[m] if 'lash' in key else world[m];rep[key+'_bounds_m']=[a0.min(0).tolist(),a0.max(0).tolist()] if len(a0) else []
 report[side]=rep
out=root/'qa/quality/M6/avatar-a94';out.mkdir(parents=True,exist_ok=True);(out/'source-eye-rig-audit.json').write_text(json.dumps(report,indent=2));print(json.dumps(report,indent=2))
