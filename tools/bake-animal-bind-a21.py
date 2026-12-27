from pathlib import Path
import struct,json,hashlib
import numpy as np
from scipy.spatial.transform import Rotation
D=Path('assets/source-animals-a21');m=json.loads((D/'manifest.json').read_text(encoding='utf-8'))
for r in m['files']:
 if not r['file'].startswith('tevy-'):continue
 p=D/r['file'];raw=p.read_bytes();n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);data=bytearray(raw[28+n:]);parents={}
 for i,node in enumerate(g['nodes']):
  for ch in node.get('children',[]):parents[ch]=i
 def G(i):
  node=g['nodes'][i];mat=np.eye(4);mat[:3,:3]=Rotation.from_quat(node.get('rotation',[0,0,0,1])).as_matrix()@np.diag(node.get('scale',[1,1,1]));mat[:3,3]=node.get('translation',[0,0,0]);return G(parents[i])@mat if i in parents else mat
 def read(i,k):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0);assert a['componentType']==5126
  view=np.ndarray((a['count'],k),dtype='<f4',buffer=data,offset=off,strides=(v.get('byteStride',k*4),4));return view.copy(),view
 skin=g['skins'][0];ib,io=read(skin['inverseBindMatrices'],16);ib=ib.reshape(-1,4,4).transpose(0,2,1);q=np.stack([G(i)@ib[j] for j,i in enumerate(skin['joints'])]);Q=q[0];err=float(np.max(np.abs(q-Q)));assert err<1e-5,err
 Qinv=np.linalg.inv(Q);new=np.stack([x@Qinv for x in ib]);io[:]=new.transpose(0,2,1).reshape(-1,16)
 seen=set()
 for mesh in g['meshes']:
  for primitive in mesh['primitives']:
   index=primitive['attributes']['POSITION']
   if index in seen:continue
   seen.add(index);pts,off=read(index,3);baked=pts@Q[:3,:3].T+Q[:3,3]
   assert np.max(np.abs((baked@Qinv[:3,:3].T+Qinv[:3,3])-pts))<1e-5
   off[:]=baked;g['accessors'][index]['min']=baked.min(0).tolist();g['accessors'][index]['max']=baked.max(0).tolist()
 # Uniform Q scale, no normal direction change. Rest transform is now identity for every skin joint.
 rest=np.stack([G(i)@new[j] for j,i in enumerate(skin['joints'])]);error=float(np.max(np.abs(rest-np.eye(4))));assert error<1e-5
 j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4);p.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(data))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data)
 r['sha256']=hashlib.sha256(p.read_bytes()).hexdigest();r['bytes']=p.stat().st_size;r['bind_rest_identity_error']=error;r['derivative']+='; baked uniform skin quantization into native metre vertices, adjusted inverse bind matrices, unchanged source joint transforms and clips';print('BIND_BAKED',p.name,'error',error,'bounds',np.round(baked.min(0),3),np.round(baked.max(0),3))
(D/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8')
