"""A28 source human: anatomical stance correction on the existing CC0 rig.
Keeps every original vertex/UV/skin weight; reuses source animation tracks,
solves two-bone legs in world space, preserves motion timing and source fabric.
Produces distinct Eco and Detail GLBs; never replaces the approved baseline.
"""
from pathlib import Path
import struct, json, hashlib, io
import numpy as np
from PIL import Image
import cv2
from scipy.spatial.transform import Rotation as R
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'assets/source-human-candidate'
OUT=ROOT/'assets/source-human-a28';OUT.mkdir(exist_ok=True)

def glb(p):
 b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];return json.loads(b[20:20+n]),bytearray(b[28+n:])
def access(d,b,i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);nc={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];return np.ndarray((a['count'],nc),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',nc*dt.itemsize),dt.itemsize)).copy()
def tr(n):
 if 'matrix' in n:return np.array(n['matrix']).reshape(4,4).T
 m=np.eye(4);m[:3,:3]=R.from_quat(n.get('rotation',[0,0,0,1])).as_matrix()@np.diag(n.get('scale',[1,1,1]));m[:3,3]=n.get('translation',[0,0,0]);return m

def basis(m):
 u,_,v=np.linalg.svd(m[:3,:3]);return u@v

def shortarc(a,b):
 a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=np.dot(a,b);s=np.linalg.norm(v)
 if s<1e-8:
  if c>0:return np.eye(3)
  v=np.cross(a,[0,0,1] if abs(a[2])<.9 else [1,0,0]);return R.from_rotvec(v/np.linalg.norm(v)*np.pi).as_matrix()
 return R.from_rotvec(v/s*np.arctan2(s,c)).as_matrix()

a,ab=glb(SRC/'farmer-adult-asian-animated.glb');names={n['name']:i for i,n in enumerate(a['nodes'])};parent={c:i for i,n in enumerate(a['nodes']) for c in n.get('children',[])};base={i:tr(n) for i,n in enumerate(a['nodes'])};joints=a['skins'][0]['joints'];root=names['root']
def globals_(loc):
 result={}
 def f(i):
  if i not in result:result[i]=f(parent[i])@loc[i] if i in parent else loc[i]
  return result[i]
 for i in joints:f(i)
 return result
rest=globals_(base)

def pose(loc,i,rot):
 g=globals_(loc);p=g[parent[i]] if i in parent else np.eye(4);loc[i][:3,:3]=basis(p).T@rot

def leg(loc,side,clip):
 h,k,f=[names[x+'.'+side] for x in ('upperleg01','lowerleg01','foot')];g=globals_(loc);H,K,F=[g[i][:3,3].copy() for i in (h,k,f)];origF=F.copy();footRot=basis(g[f]);sign=-1 if side=='L' else 1
 if clip=='Idle':
  F=np.array([sign*(.144 if side=='L' else .132),rest[f][1,3],-.037 if side=='L' else .073]);footRot=R.from_euler('y',-sign*7.,degrees=True).as_matrix()@basis(rest[f]);pole=np.array([sign*.12,0.,-1.])
 else:
  F[0]=sign*(.109+max(0.,abs(F[0])-.109)*(.45 if clip in ('Walk','Jog') else .55));pole=K-H
 L1=np.linalg.norm(K-H);L2=np.linalg.norm(origF-K);direction=F-H;dist=np.linalg.norm(direction);direction/=dist;dist=np.clip(dist,abs(L1-L2)+.002,L1+L2-.005);F=H+direction*dist
 along=(L1*L1-L2*L2+dist*dist)/(2*dist);bend=np.sqrt(max(0.,L1*L1-along*along));pole=pole-direction*np.dot(pole,direction)
 if np.linalg.norm(pole)<1e-7:pole=np.array([0,0,-1.])-direction*np.dot([0,0,-1.],direction)
 pole/=np.linalg.norm(pole);newK=H+along*direction+pole*bend
 pose(loc,h,shortarc(K-H,newK-H)@basis(g[h]));g=globals_(loc);actualK=g[k][:3,3];actualF=g[f][:3,3];pose(loc,k,shortarc(actualF-actualK,F-actualK)@basis(g[k]));pose(loc,f,footRot)
 g=globals_(loc);return float(np.linalg.norm(g[f][:3,3]-F))

def build(file,tag):
 d,b=glb(SRC/file);assert d['nodes']==a['nodes'] and d['skins'][0]['joints']==joints
 def append(v,typ):
  v=np.ascontiguousarray(v,dtype='<f4');b.extend(b'\0'*((-len(b))%4));vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(b),'byteLength':v.nbytes});b.extend(v.tobytes());i=len(d['accessors']);z={'bufferView':vi,'componentType':5126,'count':len(v),'type':typ};
  if typ=='SCALAR':z.update(min=[float(v.min())],max=[float(v.max())])
  d['accessors'].append(z);return i
 # Actual original cloth: preserve luminance/seams while replacing saturated blue with deep muted indigo; cotton not pure white.
 image=next(i for i in d['images'] if i['name']=='male_worksuit01_diffuse');v=d['bufferViews'][image['bufferView']];o=v.get('byteOffset',0);im=Image.open(io.BytesIO(b[o:o+v['byteLength']])).convert('RGB');rgb=np.asarray(im,dtype=np.float32)/255.;r,g,bl=rgb.transpose(2,0,1);strength=np.clip((bl-r-.035)/.13,0,1)*np.clip((bl-g-.008)/.06,0,1);gray=.2126*r+.7152*g+.0722*bl
 tint=np.stack([gray*.58,gray*.67,gray*.71],-1);corrected=rgb*(1-strength[...,None])+tint*strength[...,None];white=np.clip((rgb.min(axis=2)-.70)/.25,0,1)*(1-strength);corrected=corrected*(1-white[...,None])+corrected*np.array([.91,.89,.83])*white[...,None]
 buf=io.BytesIO();Image.fromarray(np.clip(corrected*255,0,255).astype('uint8')).save(buf,format='JPEG',quality=94,subsampling=0);matbytes=buf.getvalue();b.extend(b'\0'*((-len(b))%4));image['bufferView']=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(b),'byteLength':len(matbytes)});b.extend(matbytes)
 # Retune genuine eye atlas. Retain source iris fibers and scleral veins, reduce
 # overlarge red iris to a believable dark-brown appearance. Circular source
 # components are measured, not guessed UV positions.
 ey=next(i for i in d['images'] if i['name']=='brown_eye');v=d['bufferViews'][ey['bufferView']];o=v.get('byteOffset',0);eye=np.asarray(Image.open(io.BytesIO(b[o:o+v['byteLength']])).convert('RGB'),dtype=np.float32)/255.
 rr,gg,bb=eye.transpose(2,0,1);mask=((rr>gg*1.25)&(rr>bb*1.25)&(rr>.105)).astype(np.uint8);n,lab,stats,centers=cv2.connectedComponentsWithStats(mask,8);ids=sorted(range(1,n),key=lambda i:stats[i,4],reverse=True)[:2];assert len(ids)==2 and min(stats[i,4] for i in ids)>3000
 yy,xx=np.indices(eye.shape[:2],dtype=np.float32);mx=xx.copy();my=yy.copy();new_masks=[]
 for i in ids:
  cx,cy=centers[i];pix=np.column_stack(np.where(lab==i));rad=float(np.percentile(np.hypot(pix[:,1]-cx,pix[:,0]-cy),99.5));dist=np.hypot(xx-cx,yy-cy);newrad=rad*.78;outer=rad*1.7
  oldrad=np.where(dist<newrad,dist/.78,np.where(dist<outer,rad+(dist-newrad)*(outer-rad)/(outer-newrad),dist));k=np.where(dist>.01,oldrad/np.maximum(dist,.01),1.);region=dist<outer;mx[region]=cx+(xx[region]-cx)*k[region];my[region]=cy+(yy[region]-cy)*k[region];new_masks.append(np.clip((newrad+3-dist)/6,0.,1.))
 eye=cv2.remap(eye,mx,my,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT);m=np.maximum.reduce(new_masks)[...,None];lum=eye@np.array([.2126,.7152,.0722]);iris=np.stack([lum*.92,lum*.74,lum*.58],-1);eye=eye*(1-m)+iris*m
 bio=io.BytesIO();Image.fromarray(np.clip(eye*255,0,255).astype('uint8')).save(bio,format='JPEG',quality=95,subsampling=0);v=bio.getvalue();b.extend(b'\0'*((-len(b))%4));ey['bufferView']=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(b),'byteLength':len(v)});b.extend(v)
 for mat in d['materials']:
  if mat['name']=='Brown eyes':mat['pbrMetallicRoughness']['roughnessFactor']=.16
  if mat['name']=='Short hair cards':mat['alphaCutoff']=.25
  if mat['name']=='Eyebrow hairs':mat['alphaCutoff']=.27;mat['pbrMetallicRoughness']['baseColorFactor']=[.85,.79,.75,1.]
  if mat['name']=='Eyelashes':mat['alphaCutoff']=.46;mat['pbrMetallicRoughness']['baseColorFactor']=[.85,.81,.78,1.]
 # Same source inverse bind and actual weighted shoe vertices; check both feet.
 inv=access(d,b,d['skins'][0]['inverseBindMatrices']).astype(float).reshape(-1,4,4).transpose(0,2,1);shoe=next(p for p in d['meshes'][0]['primitives'] if d['materials'][p['material']]['name']=='Work shoes');at=shoe['attributes'];xyz=access(d,b,at['POSITION']);sv=np.c_[xyz,np.ones(len(xyz))];sj=access(d,b,at['JOINTS_0']);sw=access(d,b,at['WEIGHTS_0']);sides=(xyz[:,0]<0,xyz[:,0]>=0)
 def sole(g):
  skin=np.array([g[i] for i in joints])@inv;y=np.sum(np.einsum('vki,vi->vk',skin[sj,1,:],sv)*sw,axis=1);return np.array([min(y[m]) for m in sides])
 reports=[];d['animations']=[]
 for clip in a['animations']:
  name=clip['name'];tt=access(a,ab,clip['samplers'][0]['input']).ravel();channels=clip['channels'];tracks={(ch['target']['node'],ch['target']['path']):access(a,ab,clip['samplers'][ch['sampler']]['output']) for ch in channels};out={k:[] for k in tracks};errors=[];width=[];original_width=[];ground=[];correction=[];feet=[]
  for j,t in enumerate(tt):
   loc={i:m.copy() for i,m in base.items()}
   for (i,kind),arr in tracks.items():
    v=arr[j]
    if kind=='rotation':loc[i][:3,:3]=R.from_quat(v).as_matrix()
    elif kind=='translation':loc[i][:3,3]=v
   g=globals_(loc);original_width.append(abs(g[names['foot.L']][0,3]-g[names['foot.R']][0,3]))
   errors.extend([leg(loc,side,name) for side in ['L','R']]);g=globals_(loc)
   if name=='Idle':
    # Source relaxed clip tilts gaze toward the ground. Restore 65% of neutral head
    # orientation in world space, retaining breathing and slight neck movement.
    hi=names['head'];now=basis(g[hi]);neutral=basis(rest[hi]);delta=R.from_matrix(neutral@now.T).as_rotvec();pose(loc,hi,R.from_rotvec(delta*.65).as_matrix()@now);g=globals_(loc)
   heights=sole(g);shift=float(np.clip(-min(heights),0. if name=='Jog' else -.15,.15));loc[root][1,3]+=shift;g=globals_(loc);heights=sole(g);ground.append(heights.tolist());correction.append(shift);f=[g[names['foot.'+side]][:3,3].tolist() for side in ['L','R']];feet.append(f);width.append(abs(f[0][0]-f[1][0]))
   for (i,kind),lst in out.items():
    v=R.from_matrix(basis(loc[i])).as_quat() if kind=='rotation' else loc[i][:3,3].copy()
    if kind=='rotation' and lst and np.dot(v,lst[-1])<0:v=-v
    lst.append(v)
  assert max(errors)<.002,(name,max(errors));gr=np.array(ground);f=np.array(feet)
  ti=append(tt,'SCALAR');samplers=[];chs=[]
  for (i,kind),values in out.items():samplers.append({'input':ti,'output':append(values,'VEC4' if kind=='rotation' else 'VEC3'),'interpolation':'LINEAR'});chs.append({'sampler':len(samplers)-1,'target':{'node':i,'path':kind}})
  d['animations'].append({'name':name,'samplers':samplers,'channels':chs})
  # Estimate native contact-relative speed from consecutive samples where lowest shoe is within 2 cm.
  speed=[]
  for side in range(2):
   dz=np.diff(f[:,side,2])/np.maximum(np.diff(tt),.0001);valid=(gr[:-1,side]<.02)&(gr[1:,side]<.02)&(np.abs(dz)>.25);speed.extend(abs(dz[valid]).tolist())
  rep={'clip':name,'samples':len(tt),'duration_s':float(tt[-1]),'original_ankle_width_m':[float(min(original_width)),float(max(original_width))],'corrected_ankle_width_m':[float(min(width)),float(max(width))],'max_ik_error_m':max(errors),'sole_min_m':float(gr.min()),'lowest_sole_max_m':float(gr.min(axis=1).max()),'both_soles_max_idle_m':float(gr.max()) if name=='Idle' else None,'root_ground_adjustment_m':[min(correction),max(correction)],'estimated_contact_speed_m_s':float(np.median(speed)) if speed else None}
  print(tag,rep,flush=True);reports.append(rep)
 b.extend(b'\0'*((-len(b))%4));d['buffers'][0]['byteLength']=len(b);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);p=OUT/('farmer-a28-'+tag+'.glb');p.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(js)+len(b))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(b),b'BIN\0')+b)
 return {'file':p.name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':p.stat().st_size,'source_file':file,'source_sha256':hashlib.sha256((SRC/file).read_bytes()).hexdigest(),'triangles':sum(d['accessors'][prim['indices']]['count']//3 for m in d['meshes'] for prim in m['primitives']),'rig_joints':len(joints),'animation_source_sha256':hashlib.sha256((SRC/'farmer-adult-asian-animated.glb').read_bytes()).hexdigest(),'clips':reports}
files=[build('farmer-adult-asian-rigged.glb','eco'),build('farmer-adult-asian-rigged-detail.glb','detail')];manifest={'name':'A28 native human candidate','license':'CC0 MakeHuman source mesh and textures; CC0 source locomotion clips, exact provenance inherited from source-human-candidate/manifest-motion.json','source_geometry_unchanged':True,'source_skin_weights_unchanged':True,'source_texture':'original cloth luminance/detail preserved with muted indigo color adaptation; measured source eye atlas iris 78% radius, natural brown, alpha corrected' ,'files':files,'notes':'2-bone anatomical alignment. Not an assertion of photorealism or runtime foot IK; actual native visual gate remains required.'};(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
