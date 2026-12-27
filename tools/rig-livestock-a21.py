from pathlib import Path
import numpy as np, json,struct,hashlib,math
from scipy.spatial.transform import Rotation
from scipy.optimize import least_squares
D=Path('assets/source-animals-a21');M=json.loads((D/'manifest.json').read_text(encoding='utf-8'));new=[]
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
# All bone landmarks measured against true side/front source vertex projections.
spec={
'dorper-sheep':{'height':.96,'body':(0,.08,-.25),'chest':(0,.20,.18),'neck':(0,.32,.34),'neck2':(0,.57,.50),'head':(0,.76,.65),'tail':(0,.18,-.81),'leg':[(.19,-.10,.20),(.19,-.48,.16),(.19,-.76,.17),(.19,-.86,.23)],'hind':[(.19,-.08,-.69),(.19,-.46,-.76),(.19,-.76,-.82),(.19,-.86,-.75)],'leg_threshold':-.24,'stride':.27,'cycle':.96},
'rhode-island-red-chicken':{'height':.46,'body':(0,-.23,-.06),'chest':(0,.02,.24),'neck':(0,.23,.35),'neck2':(0,.55,.44),'head':(0,.72,.54),'tail':(0,.22,-.54),'wing':(.24,-.10,-.08),'leg':[(.155,-.43,-.13),(.155,-.67,-.14),(.155,-.84,-.08),(.155,-.90,.07)],'leg_threshold':-.59,'stride':.105,'cycle':.68},
'farm-duck':{'height':.47,'body':(0,-.25,-.08),'chest':(0,.01,.24),'neck':(0,.16,.36),'neck2':(0,.45,.42),'head':(0,.70,.51),'tail':(0,.02,-.58),'wing':(.30,-.19,-.10),'leg':[(.20,-.46,.11),(.20,-.66,.07),(.20,-.82,.08),(.20,-.86,.22)],'leg_threshold':-.63,'stride':.085,'cycle':.74},
'farm-goose':{'height':.71,'body':(0,-.24,-.09),'chest':(0,.0,.24),'neck':(0,.12,.35),'neck2':(0,.48,.38),'head':(0,.80,.48),'tail':(0,-.16,-.62),'wing':(.29,-.24,-.12),'leg':[(.16,-.48,-.11),(.16,-.69,-.12),(.16,-.88,-.10),(.16,-.92,.05)],'leg_threshold':-.61,'stride':.145,'cycle':.80},
'turkey':{'height':.86,'body':(0,-.19,-.09),'chest':(0,.00,.19),'neck':(0,.10,.42),'neck2':(0,.29,.52),'head':(0,.48,.57),'tail':(0,-.10,-.47),'wing':(.31,-.11,-.10),'leg':[(.17,-.41,-.04),(.17,-.68,-.06),(.17,-.87,-.05),(.17,-.92,.13)],'leg_threshold':-.57,'stride':.14,'cycle':.82}}
def rig(r):
 key=r['asset'].removeprefix('mint-');s=spec[key];p=D/r['file'];raw=p.read_bytes();n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);data=bytearray(raw[28+n:]);primitive=g['meshes'][0]['primitives'][0];idx=primitive['attributes']['POSITION'];a=g['accessors'][idx];v=g['bufferViews'][a['bufferView']];view=np.ndarray((a['count'],3),dtype='<f4',buffer=data,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',12),4));rawpos=view.copy();mn=rawpos.min(0);mx=rawpos.max(0);scale=s['height']/(mx[1]-mn[1]);origin=np.array([0,mn[1],(mn[2]+mx[2])*.5]);pos=(rawpos-origin)*scale;view[:]=pos;g['accessors'][idx]['min']=pos.min(0).tolist();g['accessors'][idx]['max']=pos.max(0).tolist();del view
 bones=[];parent=[];centers=[]
 def bone(name,par,pt):
  i=len(bones);bones.append(name);parent.append(par);centers.append(np.array(pt,float));return i
 root=bone('body',-1,s['body']);chest=bone('chest',root,s['chest']);neck=bone('neck',chest,s['neck']);neck2=bone('neck_mid',neck,s['neck2']);head=bone('head',neck2,s['head']);tail=bone('tail',root,s['tail'])
 wings=[]
 if 'wing' in s:
  for side,sign in [('L',1),('R',-1)]:
   pt=np.array(s['wing']);pt[0]*=sign;wings.append(bone('wing_'+side,chest,pt))
 legchains=[]
 for kind,chain in [('fore' if key=='dorper-sheep' else 'leg',s['leg'])]+([('hind',s['hind'])] if 'hind' in s else []):
  for side,sign in [('L',1),('R',-1)]:
   inds=[];par=root
   for q,pt in enumerate(chain[:3]):
    xyz=np.asarray(pt,dtype=float).copy();xyz[0]*=sign;par=bone(kind+'_'+side+'_'+['upper','lower','foot'][q],par,xyz);inds.append(par)
   toe=np.asarray(chain[3],dtype=float).copy();toe[0]*=sign
   legchains.append({'inds':inds,'toe':toe,'side':side,'kind':kind})
 C=np.array(centers);W=np.zeros((len(rawpos),len(bones)),np.float64);x,y,z=rawpos.T
 # Root and chest blend along body, then neck/head and tail region masks.
 upper=smooth(s['body'][2]-.06,s['chest'][2]+.12,z);W[:,root]=1-upper;W[:,chest]=upper
 neckmask=smooth(s['neck'][1]-.08,s['neck2'][1]+.08,y)*smooth(s['neck'][2]-.18,s['neck'][2]+.06,z)
 headmask=smooth(s['neck2'][1]-.03,s['head'][1]+.04,y)*smooth(s['neck2'][2]-.12,s['head'][2]+.06,z)
 headmask=np.maximum(headmask,smooth(s['head'][2]-.03,s['head'][2]+.18,z)*smooth(s['neck'][1],s['head'][1]-.11,y))
 neck2mask=smooth(s['neck'][1]+.05,s['neck2'][1]+.03,y)*neckmask
 total=np.clip(neckmask,0,1);W*=1-total[:,None];W[:,neck]+=total*(1-neck2mask);W[:,neck2]+=total*neck2mask;W*=1-headmask[:,None];W[:,head]+=headmask
 tailmask=(1-smooth(s['tail'][2]-.13,s['tail'][2]+.12,z))*smooth(s['tail'][1]-.32,s['tail'][1]-.02,y)
 if key=='turkey':tailmask=np.maximum(tailmask,(1-smooth(-.48,-.30,z))*smooth(-.38,-.02,y))
 W*=1-tailmask[:,None];W[:,tail]+=tailmask
 for wi in wings:
  sign=np.sign(C[wi,0]);mask=smooth(abs(C[wi,0])-.08,abs(C[wi,0])+.06,x*sign)*smooth(-.55,-.25,y)*(1-smooth(.06,.28,y))*(1-headmask)*(1-tailmask)*.75;W*=1-mask[:,None];W[:,wi]+=mask
 lm=1-smooth(s['leg_threshold']-.12,s['leg_threshold']+.14,y)
 # Assign left/right, quadruped front/back using anatomical proximity; smooth along each measured bone segment.
 candidates=[]
 for item in legchains:
  inds=item['inds'];ends=[C[inds[1]],C[inds[2]],item['toe']]
  ds=[]
  for j,end in zip(inds,ends):
   start=C[j];vec=end-start;t=np.clip((rawpos-start)@vec/max(1e-9,vec@vec),0,1);delta=rawpos-start-t[:,None]*vec;ds.append(np.sum(delta*delta,axis=1))
  candidates.append(np.stack(ds,1))
 dists=np.concatenate(candidates,axis=1);ids=np.array([j for item in legchains for j in item['inds']]);legweight=np.exp(-(dists-dists.min(1)[:,None])/.026);legweight/=np.maximum(legweight.sum(1)[:,None],1e-8)
 W*=1-lm[:,None]
 for k,j in enumerate(ids):W[:,j]+=lm*legweight[:,k]
 order=np.argsort(W,axis=1)[:,-4:][:,::-1];weights=np.take_along_axis(W,order,axis=1);weights/=np.maximum(weights.sum(1)[:,None],1e-9)
 assert np.max(np.abs(weights.sum(1)-1))<1e-6
 def attr(arr,typ,ctype,target=None,limits=False):
  nonlocal data
  arr=np.ascontiguousarray(arr);b=arr.tobytes();offset=len(data);data.extend(b+b'\0'*((-len(b))%4));v={'buffer':0,'byteOffset':offset,'byteLength':len(b)}
  if target:v['target']=target
  g['bufferViews'].append(v);a={'bufferView':len(g['bufferViews'])-1,'componentType':ctype,'count':len(arr),'type':typ}
  if limits:a.update(min=arr.min(0).reshape(-1).tolist(),max=arr.max(0).reshape(-1).tolist())
  g['accessors'].append(a);return len(g['accessors'])-1
 primitive['attributes']['JOINTS_0']=attr(order.astype('<u2'),'VEC4',5123,34962)
 primitive['attributes']['WEIGHTS_0']=attr(weights.astype('<f4'),'VEC4',5126,34962)
 centers_m=(C-origin)*scale;first=len(g['nodes']);g['nodes'][0]['skin']=0
 for i,b in enumerate(bones):
  node={'name':b,'translation':(centers_m[i] if parent[i]<0 else centers_m[i]-centers_m[parent[i]]).tolist()}
  kids=[first+j for j,q in enumerate(parent) if q==i]
  if kids:node['children']=kids
  g['nodes'].append(node)
 ib=np.tile(np.eye(4),(len(bones),1,1));ib[:,:3,3]=-centers_m;ibm=attr(ib.transpose(0,2,1).reshape(-1,16).astype('<f4'),'MAT4',5126)
 g['skins']=[{'name':'ElyFarm_'+key,'joints':list(range(first,first+len(bones))),'inverseBindMatrices':ibm,'skeleton':first}];g['scenes'][g.get('scene',0)]['nodes'].append(first)
 # Stable, physically scaled gait. Two-link sagittal inverse kinematics creates a stance and lifted swing.
 def solve(item,phase,stride,stance):
  i0,i1,i2=item['inds'];a,b,c=centers_m[[i0,i1,i2]];v1=b-a;v2=c-b;L1=np.linalg.norm(v1[1:]);L2=np.linalg.norm(v2[1:])
  if phase<stance:dz=stride*.5-stride*(phase/stance);lift=0.
  else:t=(phase-stance)/(1.-stance);dz=-stride*.5+stride*(.5-.5*math.cos(math.pi*t));lift=.30*stride*math.sin(math.pi*t)
  dest=c+np.array([0,lift,dz]);delta=dest-a;dist=np.clip(np.linalg.norm(delta[1:]),abs(L1-L2)+1e-5,L1+L2-1e-5)
  phi=math.atan2(delta[2],-delta[1]);r1=math.atan2(v1[2],-v1[1]);r2=math.atan2(v2[2],-v2[1]);rest_dir=math.atan2((c-a)[2],-(c-a)[1]);sign=1 if r1-rest_dir>=0 else -1
  phi1=phi+sign*math.acos(np.clip((L1*L1+dist*dist-L2*L2)/(2*L1*dist),-1,1));knee=a+np.array([0,-math.cos(phi1)*L1,math.sin(phi1)*L1]);target=a+np.array([0,-math.cos(phi)*dist,math.sin(phi)*dist]);phi2=math.atan2((target-knee)[2],-(target-knee)[1])
  t1=r1-phi1;t2=r2-phi2-t1;return [t1,t2,-t1-t2]
 # Use the actual skinned muzzle/beak region, not a generic head pivot, to optimize the floor-facing pose.
 tip_candidates=np.where((headmask>.40) & (np.abs(x)<.16))[0]
 if len(tip_candidates)<12:tip_candidates=np.argsort(headmask)[-60:]
 tips=tip_candidates[np.argsort(z[tip_candidates])[-min(32,len(tip_candidates)):]]
 head_samples=np.where(headmask>.35)[0][::max(1,len(np.where(headmask>.35)[0])//300)]
 sample=np.unique(np.concatenate([tips,head_samples]))
 sample_local=pos[sample];sample_ids=order[sample];sample_w=weights[sample];tip_mask=np.isin(sample,tips)
 def deform_head(q):
  poses=[];aa={chest:q[0],neck:q[1],neck2:q[2],head:q[3]}
  for i in range(len(bones)):
   T=np.eye(4);T[:3,3]=centers_m[i] if parent[i]<0 else centers_m[i]-centers_m[parent[i]]
   T[:3,:3]=Rotation.from_euler('x',aa.get(i,0.)).as_matrix()
   poses.append(T if parent[i]<0 else poses[parent[i]]@T)
  poses=np.stack(poses);result=np.zeros_like(sample_local)
  for j in range(4):
   idx=sample_ids[:,j];delta=sample_local-centers_m[idx];result+=(np.einsum('nij,nj->ni',poses[idx,:3,:3],delta)+poses[idx,:3,3])*sample_w[:,j,None]
  return result
 if key not in PEAKS:
  ref=np.radians([14,56 if key=='dorper-sheep' else 73,25,-17])
  rest_tip=np.mean(sample_local[tip_mask],0);goal_y=.025 if key!='dorper-sheep' else .035
  def err(q):
   d=deform_head(q);tip=np.mean(d[tip_mask],0)
   return np.concatenate([[9*(tip[1]-goal_y),1.8*max(0.,rest_tip[2]-.05-tip[2]),8*max(0.,.008-float(d[:,1].min()))],.14*(q-ref)])
  opt=least_squares(err,ref,bounds=(np.radians([0,0,-20,-60]),np.radians([40,125,95,70])),max_nfev=120)
  PEAKS[key]=opt.x
 peak=PEAKS[key];pose=deform_head(peak);head_tip_y=float(np.mean(pose[tip_mask,1]));head_min_y=float(pose[:,1].min())
 animations=[]
 for name,duration in [('idle',4.0),('walk',s['cycle']),('graze' if key=='dorper-sheep' else 'peck',2.5)]:
  t=np.linspace(0,duration,33,dtype=np.float32);angles=np.zeros((len(t),len(bones),3))
  for k,time in enumerate(t):
   u=float(time/duration);w=math.tau*u
   if name=='idle':
    angles[k,head,1]=.10*math.sin(w);angles[k,neck,0]=.035*math.sin(w*2);angles[k,tail,2]=.065*math.sin(w*2)
   elif name=='walk':
    angles[k,neck,0]=.05*math.sin(w*2);angles[k,head,0]=-.075*math.sin(w*2);angles[k,tail,1]=.06*math.sin(w)
    for item in legchains:
     phase=((u+(0.5 if item['side']=='R' else 0.)+(.25 if item['kind']=='fore' else 0.))%1);st=.62
     for j,theta in zip(item['inds'],solve(item,phase,s['stride'],st)):angles[k,j,0]=theta
   else:
    kdown=math.sin(math.pi*u)**2;angles[k,chest,0]=peak[0]*kdown;angles[k,neck,0]=peak[1]*kdown;angles[k,neck2,0]=peak[2]*kdown;angles[k,head,0]=peak[3]*kdown
  inp=attr(t,'SCALAR',5126,limits=True);samplers=[];channels=[]
  for i in range(len(bones)):
   if np.max(np.abs(angles[:,i]))<1e-8:continue
   q=Rotation.from_euler('xyz',angles[:,i]).as_quat().astype('<f4');out=attr(q,'VEC4',5126);samplers.append({'input':inp,'output':out,'interpolation':'LINEAR'});channels.append({'sampler':len(samplers)-1,'target':{'node':first+i,'path':'rotation'}})
  animations.append({'name':name,'channels':channels,'samplers':samplers})
 g['animations']=animations
 # White coat clipping was visible in original native comparison. Modest albedo correction only.
 if key in ['dorper-sheep','farm-duck']:
  for mat in g.get('materials',[]):mat.setdefault('pbrMetallicRoughness',{})['baseColorFactor']=[.72,.73,.70,1]
 g['buffers'][0]['byteLength']=len(data);g['asset']['generator']='Ely Farm anatomically landmarked procedural candidate rig; Mint CC0 source mesh/texture'
 j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4);dest=D/('rigged-'+key+'-'+p.stem.split('-')[-1]+'.glb');dest.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(data))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data)
 return {**r,'asset':'rigged-'+key,'file':dest.name,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'bytes':dest.stat().st_size,'animations':[a['name'] for a in animations],'joints':[len(bones)],'meters_height_target':s['height'],'walk_speed_m_s':float(s['stride']/(.62*s['cycle'])),'peak_muzzle_y_m':head_tip_y,'peak_head_min_y_m':head_min_y,'peak_pitch_deg':np.degrees(peak).tolist(),'derivative':'Original landmarked skeleton + anatomical vertex masks + two-link gait, source material retained except modest brightness calibration; experimental, does not certify realistic motion.'}
PEAKS={}
for r in M['files']:
 if r['asset'].startswith('mint-'):
  new.append(rig(r));print(new[-1]['file'],new[-1]['joints'],new[-1]['walk_speed_m_s'],flush=True)
M['files']=[r for r in M['files'] if not r['asset'].startswith('rigged-')]+new;(D/'manifest.json').write_text(json.dumps(M,indent=2)+'\n',encoding='utf-8')
