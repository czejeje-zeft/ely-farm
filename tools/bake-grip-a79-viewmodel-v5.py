"""Bake only the source A28 right arm with the reviewed A79 finger fit.
First/third person use exactly the same joint rotations and actual handle
anchor; first-person elbow is posed for camera framing. Source skin, cloth
UVs, normals and geometry retained; no new texture ownership or avatar.
"""
from pathlib import Path
import struct,json,copy,hashlib
import numpy as np
from scipy.spatial.transform import Rotation as R,Slerp

ROOT=Path(__file__).resolve().parents[1]
src=ROOT/'assets/source-human-a28/farmer-a28-eco.glb'
proof=ROOT/'qa/quality/M1/grip-a79/grip-fit-review5.json'
out=ROOT/'native/assets/grip-a79';out.mkdir(parents=True,exist_ok=True)
info=json.loads(proof.read_text())
assert info['candidate_approx_strap_intrusion']['inside_approx_strap_sample_count']==0
raw=src.read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);b=raw[28+n:]
nodes=d['nodes'];ids={m['name']:i for i,m in enumerate(nodes)};parent={c:i for i,m in enumerate(nodes) for c in m.get('children',[])}
def ac(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],c),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',c*dt.itemsize),dt.itemsize)).copy()
def transform(node):
 m=np.eye(4);m[:3,:3]=R.from_quat(node.get('rotation',[0,0,0,1])).as_matrix();m[:3,3]=node.get('translation',[0,0,0]);return m
loc={i:transform(x) for i,x in enumerate(nodes)}
idle=next(a for a in d['animations'] if a['name']=='Idle')
for ch in idle['channels']:
 s=idle['samplers'][ch['sampler']];i=ch['target']['node'];ts=ac(s['input']).ravel();val=ac(s['output'])
 if ch['target']['path']=='rotation':loc[i][:3,:3]=Slerp(ts,R.from_quat(val))([.16])[0].as_matrix()
 else:loc[i][:3,3]=[np.interp(.16,ts,val[:,j]) for j in range(3)]
for name,q in info['finger_rotations_quaternion_xyzw'].items():loc[ids[name]][:3,:3]=R.from_quat(q).as_matrix()
def global_pose():
 out={}
 def get(i):
  if i not in out:out[i]=get(parent[i])@loc[i] if i in parent else loc[i]
  return out[i]
 for i in loc:get(i)
 return out
def align(v,w):
 v=v/np.linalg.norm(v);w=w/np.linalg.norm(w);axis=np.cross(v,w);s=np.linalg.norm(axis);dot=np.clip(np.dot(v,w),-1,1)
 if s<1e-8:return np.eye(3) if dot>0 else R.from_rotvec(np.cross(v,[1,0,0] if abs(v[0])<.9 else [0,1,0])/np.linalg.norm(np.cross(v,[1,0,0] if abs(v[0])<.9 else [0,1,0]))*np.pi).as_matrix()
 return R.from_rotvec(axis/s*np.arctan2(s,dot)).as_matrix()
upper,lower,wr=[ids[k] for k in ('upperarm01.R','lowerarm01.R','wrist.R')]
g=global_pose();S=g[upper][:3,3];E=g[lower][:3,3];W=g[wr][:3,3];l1=np.linalg.norm(E-S);l2=np.linalg.norm(W-E)
target=S+np.array([-.045,.025,-.40]);D=target-S;length=np.linalg.norm(D);length=np.clip(length,abs(l1-l2)+.005,l1+l2-.006);D=D/np.linalg.norm(D);target=S+D*length
aa=(l1*l1-l2*l2+length*length)/(2*length);hh=np.sqrt(max(0,l1*l1-aa*aa));pole=np.array([.75,-1.0,.25]);pole=pole-D*np.dot(pole,D);pole/=np.linalg.norm(pole)
et=S+D*aa+pole*hh
loc[upper][:3,:3]=g[parent[upper]][:3,:3].T@align(E-S,et-S)@g[upper][:3,:3]
g=global_pose()
loc[lower][:3,:3]=g[parent[lower]][:3,:3].T@align(g[wr][:3,3]-g[lower][:3,3],target-g[lower][:3,3])@g[lower][:3,:3]
g=global_pose()
B=np.array([[0,0,-1],[1,0,0],[0,-1,0.]],dtype=float)
loc[wr][:3,:3]=g[parent[wr]][:3,:3].T@B
g=global_pose();center=np.array(info['actual_strap_center_wrist_m']);grip=(g[wr]@np.r_[center,1])[:3];actual_wrist_error=float(np.linalg.norm(g[wr][:3,3]-target))
assert actual_wrist_error<.001
# Align source tool from measured wrist frame onto the same camera grip.
T=np.array(info['tool_basis_columns_in_wrist']).T;cam_B=B@T
anchor=np.array(info['strap_anchor_tool_m']);info['camera_tool_basis_columns']=cam_B.T.tolist();info['camera_tool_origin_m']=(-cam_B@anchor).tolist()
info['viewmodel_forearm_to_grip_m']=(g[lower][:3,3]-grip).tolist()
info['viewmodel_wrist_target_error_m']=actual_wrist_error
joints=d['skins'][0]['joints'];ib=ac(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);sk=np.array([g[i] for i in joints])@ib
jn=[nodes[i]['name'] for i in joints]
allowed=np.array([name.endswith('.R') and name.startswith(('upperarm','lowerarm','wrist','finger','metacarpal','shoulder01')) for name in jn])

# Minimal GLB embeds only original source skin/cloth texture images and
# posed arm triangles; it never redistributes unrelated unused body buffers.
bin_data=bytearray();doc={'asset':{'version':'2.0','generator':'ELY Farm A79 source grip bake'},'buffers':[{'byteLength':0}],'bufferViews':[],'accessors':[],'images':[],'textures':[],'samplers':copy.deepcopy(d.get('samplers',[])),'materials':[],'meshes':[],'nodes':[{'name':'RightArmA79','mesh':0}],'scenes':[{'nodes':[0]}],'scene':0}
def view(blob,target=None):
 while len(bin_data)%4:bin_data.append(0)
 i=len(doc['bufferViews']);q={'buffer':0,'byteOffset':len(bin_data),'byteLength':len(blob)}
 if target:q['target']=target
 doc['bufferViews'].append(q);bin_data.extend(blob);return i
def add(a,typ,kind=5126,target=None,bounds=False):
 a=np.ascontiguousarray(a,dtype={5126:'<f4',5125:'<u4'}[kind]);i=len(doc['accessors']);q={'bufferView':view(a.tobytes(),target),'componentType':kind,'count':len(a),'type':typ}
 if bounds:q.update(min=a.min(0).tolist(),max=a.max(0).tolist())
 doc['accessors'].append(q);return i
texmap={}
def texture(old):
 if old in texmap:return texmap[old]
 tx=copy.deepcopy(d['textures'][old]);im=copy.deepcopy(d['images'][tx['source']]);v=d['bufferViews'][im['bufferView']];data=b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']];im['bufferView']=view(data);tx['source']=len(doc['images']);doc['images'].append(im)
 texmap[old]=len(doc['textures']);doc['textures'].append(tx);return texmap[old]
def material(old):
 mat=copy.deepcopy(d['materials'][old])
 for holder,key in [(mat.get('pbrMetallicRoughness',{}),'baseColorTexture'),(mat.get('pbrMetallicRoughness',{}),'metallicRoughnessTexture'),(mat,'normalTexture'),(mat,'occlusionTexture'),(mat,'emissiveTexture')]:
  if key in holder:holder[key]['index']=texture(holder[key]['index'])
 i=len(doc['materials']);doc['materials'].append(mat);return i
parts=[];stats=[]
for pr in d['meshes'][0]['primitives']:
 name=d['materials'][pr['material']]['name']
 if not ('Human skin' in name or 'Farm workwear' in name):continue
 a=pr['attributes'];pos=ac(a['POSITION']);normal=ac(a['NORMAL']);uv=ac(a['TEXCOORD_0']);j=ac(a['JOINTS_0']);wt=ac(a['WEIGHTS_0']);mass=np.sum(wt*allowed[j],axis=1)
 ix=ac(pr['indices']).ravel().reshape(-1,3);keep=ix[np.min(mass[ix],axis=1)>.47];used=np.unique(keep);remap=np.full(len(pos),-1,dtype=int);remap[used]=np.arange(len(used))
 v=np.sum(np.einsum('vkij,vj->vki',sk[j[used]],np.c_[pos[used],np.ones(len(used))])*wt[used,:,None],axis=1)[:,:3]-grip
 no=np.sum(np.einsum('vkij,vj->vki',sk[j[used],:3,:3],normal[used])*wt[used,:,None],axis=1);no/=np.linalg.norm(no,axis=1)[:,None]
 prim={'attributes':{'POSITION':add(v,'VEC3',target=34962,bounds=True),'NORMAL':add(no,'VEC3',target=34962),'TEXCOORD_0':add(uv[used],'VEC2',target=34962)},'indices':add(remap[keep].ravel(),'SCALAR',5125,34963),'material':material(pr['material'])}
 parts.append(prim);stats.append({'material':name,'triangles':len(keep),'bounds_m':[v.min(0).tolist(),v.max(0).tolist()]})
assert parts and sum(x['triangles'] for x in stats)>800
doc['meshes']=[{'name':'Same A79 source hand grip in camera pose','primitives':parts}]
while len(bin_data)%4:bin_data.append(0)
doc['buffers'][0]['byteLength']=len(bin_data)
text=json.dumps(doc,separators=(',',':')).encode();text+=b' '*((-len(text))%4)
target=out/'farmer-a79-can-arm.glb';target.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(text)+len(bin_data))+struct.pack('<I4s',len(text),b'JSON')+text+struct.pack('<I4s',len(bin_data),b'BIN\0')+bin_data)
info['viewmodel_file']=target.name;info['viewmodel_sha256']=hashlib.sha256(target.read_bytes()).hexdigest();info['viewmodel_mesh_parts']=stats
info['provenance']='Original MakeHuman CC0 skinned body and CC0 source textures from A28 manifest; actual Poly Haven CC0 watering_can_metal_01 source mesh from A13 manifest.'
(out/'grip-can.json').write_text(json.dumps(info,indent=2))
print(json.dumps({'source_pose':str(proof.relative_to(ROOT)),'viewmodel':str(target.relative_to(ROOT)),'bytes':target.stat().st_size,'triangles':sum(x['triangles'] for x in stats),'wrist_target_error_m':actual_wrist_error,'geometry_parts':stats,'elbow_relative_to_grip_camera_m':info['viewmodel_forearm_to_grip_m']},indent=2))
