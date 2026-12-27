"""Create an original-source first-person right arm viewmodel. Bake a real
retargeted Idle pose from the verified clothed MakeHuman model, retaining
only right upperarm/lowerarm/hand vertices and CC0 skin/clothing materials.
This is a posed viewmodel candidate, not full finger IK or a separate avatar.
"""
import json,struct,hashlib
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation as R
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/source-human-candidate'
src=OUT/'farmer-adult-asian-animated.glb'
raw=src.read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);b=bytearray(raw[28+n:])
def access(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']]
 dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']])
 nc={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],nc),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',nc*dt.itemsize),dt.itemsize)).copy()
def append(a,typ,component=5126,target=None,bounds=False):
 a=np.ascontiguousarray(a,dtype={5126:'<f4',5125:'<u4'}[component])
 while len(b)%4:b.append(0)
 vi=len(d['bufferViews']);rec={'buffer':0,'byteOffset':len(b),'byteLength':a.nbytes}
 if target:rec['target']=target
 d['bufferViews'].append(rec);b.extend(a.tobytes())
 ai=len(d['accessors']);ac={'bufferView':vi,'componentType':component,'count':len(a),'type':typ}
 if bounds:ac.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
 d['accessors'].append(ac);return ai
def local(node):
 m=np.eye(4);m[:3,:3]=R.from_quat(node.get('rotation',[0,0,0,1])).as_matrix()@np.diag(node.get('scale',[1,1,1]));m[:3,3]=node.get('translation',[0,0,0])
 return m
nodes=d['nodes'];parents={c:i for i,k in enumerate(nodes) for c in k.get('children',[])}
loc={i:local(v) for i,v in enumerate(nodes)};animation=next(a for a in d['animations'] if a['name']=='Idle')
for channel in animation['channels']:
 target=channel['target'];sampler=animation['samplers'][channel['sampler']];value=access(sampler['output'])[0]
 if target['path']=='rotation':loc[target['node']][:3,:3]=R.from_quat(value).as_matrix()
 elif target['path']=='translation':loc[target['node']][:3,3]=value
world={}
def get(i):
 if i not in world:world[i]=(get(parents[i])@loc[i]) if i in parents else loc[i]
 return world[i]
skin=d['skins'][0];joint_indices=skin['joints'];joint_names=[nodes[i]['name'] for i in joint_indices]
lookup={name:nodeid for name,nodeid in zip(joint_names,joint_indices)}
ib=access(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
transforms=np.array([get(i) for i in joint_indices])@ib
wrist=get(lookup['wrist.R']);elbow=get(lookup['lowerarm01.R']);upper=get(lookup['upperarm01.R'])
grip=(wrist@np.array([0,.065,0,1.]))[:3]
# Match actual elbow toward viewer's right/lower edge, preserving real scale.
old=elbow[:3,3]-grip;target=np.array([.45,-.72,.52]);target/=np.linalg.norm(target)
a=old/np.linalg.norm(old);cross=np.cross(a,target);dot=np.dot(a,target)
align=R.from_rotvec(cross/np.linalg.norm(cross)*np.arctan2(np.linalg.norm(cross),dot)).as_matrix()
# Rotate around forearm axis slightly to make knuckles face the camera.
report={'source':src.name,'pose':'Idle first frame','grip_bone':'wrist.R','grip_offset_m':[0,.065,0],'elbow_distance_m':float(np.linalg.norm(old)),'output_parts':[]}
allowed=np.array([name.endswith('.R') and any(name.startswith(p) for p in ['upperarm','lowerarm','wrist','finger','metacarpal','shoulder01']) for name in joint_names])
meshes=[]
for p in d['meshes'][0]['primitives']:
 name=d['materials'][p['material']]['name']
 if not ('Human skin' in name or 'Farm workwear' in name):continue
 a=p['attributes'];v=access(a['POSITION']);nor=access(a['NORMAL']);uv=access(a['TEXCOORD_0']);j=access(a['JOINTS_0']);w=access(a['WEIGHTS_0'])
 mass=np.sum(w*allowed[j],axis=1)
 ix=access(p['indices']).ravel().reshape(-1,3)
 keep=ix[np.min(mass[ix],axis=1)>.47]
 # No head, torso or left arm included; permit only shoulder/arm weighted faces.
 if not len(keep):continue
 used=np.unique(keep);remap=np.full(len(v),-1,dtype=int);remap[used]=np.arange(len(used))
 pv=np.c_[v[used],np.ones(len(used))]
 tv=np.einsum('vkij,vj->vki',transforms[j[used]],pv)
 posed=np.sum(tv*w[used,:,None],axis=1)[:,:3]
 tn=np.einsum('vkij,vj->vki',transforms[j[used],:3,:3],nor[used])
 pn=np.sum(tn*w[used,:,None],axis=1)
 final=(posed-grip)@align.T;nn=pn@align.T;nn/=np.linalg.norm(nn,axis=1)[:,None]
 idx=remap[keep].flatten()
 prim={'attributes':{'POSITION':append(final,'VEC3',target=34962,bounds=True),'NORMAL':append(nn,'VEC3',target=34962),'TEXCOORD_0':append(uv[used],'VEC2',target=34962)},'indices':append(idx,'SCALAR',5125,34963),'material':p['material']}
 meshes.append(prim);report['output_parts'].append({'part':name,'triangles':len(idx)//3,'bounds_m':[final.min(0).tolist(),final.max(0).tolist()]})
assert meshes and sum(x['triangles'] for x in report['output_parts'])>600
d['nodes']=[{'name':'Right arm viewmodel from real rig','mesh':0}]
d['meshes']=[{'name':'Held right hand and forearm','primitives':meshes}]
d['scenes']=[{'nodes':[0]}];d['scene']=0
for k in ['skins','animations']:d.pop(k,None)
while len(b)%4:b.append(0)
d['buffers'][0]['byteLength']=len(b)
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
target=OUT/'farmer-first-person-right-arm.glb';target.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(b))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(b),b'BIN\0')+b)
report.update(file=target.name,bytes=target.stat().st_size,sha256=hashlib.sha256(target.read_bytes()).hexdigest(),notes='Pose baked from actual Idle; right arm material and grip point retained. Fixed baked arm only, not live finger IK.')
(OUT/'manifest-first-person.json').write_text(json.dumps(report,indent=2))
print(json.dumps(report,indent=2))
