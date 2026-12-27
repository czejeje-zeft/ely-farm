"""Retarget a small CC0 locomotion/action set on the clothed 163-joint farmer.
Source animation joints use the verified mannequin inverse-bind matrices as rest,
not the first animation frame. Bone directions are aligned before calculating
local rotation. Ground correction is a preliminary in-place shoe constraint,
not a substitute for a runtime foot IK system.
"""
from pathlib import Path
import struct,json,hashlib
import numpy as np
from scipy.spatial.transform import Rotation as R,Slerp
ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/'assets/foliage-cache/human/animation'
OUT=ROOT/'assets/source-human-candidate'
def glb(path):
    b=path.read_bytes(); n=struct.unpack_from('<I',b,12)[0]
    return json.loads(b[20:20+n]),bytearray(b[28+n:])
def access(doc,b,i):
    a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']]
    dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']])
    nc={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    return np.ndarray((a['count'],nc),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',nc*dt.itemsize),dt.itemsize)).copy()
def rest(doc,b):
    skin=doc['skins'][0];ib=access(doc,b,skin['inverseBindMatrices']).astype(float).reshape(-1,4,4).transpose(0,2,1)
    names=[doc['nodes'][i]['name'] for i in skin['joints']]
    return dict(zip(names,np.linalg.inv(ib))),ib
def basis(m):
    u,_,v=np.linalg.svd(m[:3,:3]);return u@v
def transform(node):
    if 'matrix' in node:return np.array(node['matrix']).reshape(4,4).T
    mat=np.eye(4);mat[:3,:3]=R.from_quat(node.get('rotation',[0,0,0,1])).as_matrix()@np.diag(node.get('scale',[1,1,1]));mat[:3,3]=node.get('translation',[0,0,0]);return mat
def parentmap(doc):
    return {c:i for i,n in enumerate(doc['nodes']) for c in n.get('children',[])}
def shortarc(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=np.dot(a,b);s=np.linalg.norm(v)
    if s<1e-7:
        if c>0:return np.eye(3)
        v=np.cross(a,[0,0,1] if abs(a[2])<.9 else [1,0,0]);return R.from_rotvec(v/np.linalg.norm(v)*np.pi).as_matrix()
    return R.from_rotvec(v/s*np.arctan2(s,c)).as_matrix()
d,b=glb(OUT/'farmer-adult-asian-rigged.glb'); sdoc,sbin=glb(CACHE/'KinemIQ_Mannequin.glb')
T,inv=rest(d,b);S,_=rest(sdoc,sbin)
joints=d['skins'][0]['joints'];names=[d['nodes'][i]['name'] for i in joints];parents=parentmap(d)
tlocal={i:transform(d['nodes'][i]) for i in joints}
mapping={'root':'pelvis','spine05':'spine_01','spine03':'spine_02','spine01':'spine_03','neck01':'neck_01','head':'Head'}
for side in ('L','R'):
    l=side.lower()
    for a,c in [('clavicle','clavicle'),('upperarm01','upperarm'),('lowerarm01','lowerarm'),('wrist','hand'),('upperleg01','thigh'),('lowerleg01','calf'),('foot','foot')]:
        mapping[a+'.'+side]=c+'_'+l
    for j,f in enumerate(['thumb','index','middle','ring','pinky'],1):
        for k in range(1,4):mapping[f'finger{j}-{k}.{side}']=f'{f}_{k:02}_{l}'
Q=np.diag([-1.,1.,-1.]);twists={}
for t,s in mapping.items():
    assert t in T and s in S,(t,s)
    a=Q@basis(S[s]);tb=basis(T[t]);aligned=shortarc(a[:,1],tb[:,1])@a
    c=aligned.T@tb
    twists[t]=R.from_euler('y',np.arctan2(c[0,2],c[0,0])).as_matrix()
shoe=next(p for p in d['meshes'][0]['primitives'] if d['materials'][p['material']]['name']=='Work shoes')
attrs=shoe['attributes'];xyz=access(d,b,attrs['POSITION']);shoev=np.c_[xyz,np.ones(len(xyz))]
sj=access(d,b,attrs['JOINTS_0']);sw=access(d,b,attrs['WEIGHTS_0'])
def append(a,typ):
    a=np.ascontiguousarray(a,dtype='<f4')
    while len(b)%4:b.append(0)
    vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(b),'byteLength':a.nbytes});b.extend(a.tobytes())
    ai=len(d['accessors']);v={'bufferView':vi,'componentType':5126,'count':len(a),'type':typ}
    if typ=='SCALAR':v.update(min=[float(a.min())],max=[float(a.max())])
    d['accessors'].append(v);return ai
def bake(path,label,loop,jog=False):
    sd,sb=glb(path);sn=sd['nodes'];sp=parentmap(sd);ani=sd['animations'][0];st={i:transform(n) for i,n in enumerate(sn)}
    si={n.get('name'):i for i,n in enumerate(sn)}
    tracks={};duration=0
    for ch in ani['channels']:
        a=ani['samplers'][ch['sampler']];target=ch['target'];tt=access(sd,sb,a['input']).ravel();vv=access(sd,sb,a['output'])
        duration=max(duration,float(tt[-1]))
        tracks[(target['node'],target['path'])]=(tt,vv,Slerp(tt,R.from_quat(vv)) if target['path']=='rotation' and len(tt)>1 else None)
    ts=np.linspace(0,duration,max(2,round(duration*30)+1));rotout={i:[] for i in joints if d['nodes'][i]['name'] in mapping};translation=[];corrections=[];ground=[]
    for at in ts:
        loc={i:v.copy() for i,v in st.items()}
        for (i,kind),(tt,vv,sl) in tracks.items():
            if kind=='rotation':
                loc[i][:3,:3]=(sl(np.clip(at,tt[0],tt[-1])).as_matrix() if sl else R.from_quat(vv[0]).as_matrix())
            elif kind=='translation':loc[i][:3,3]=[np.interp(at,tt,vv[:,k]) for k in range(3)]
        sg={}
        def calc(i):
            if i not in sg:sg[i]=(calc(sp[i])@loc[i]) if i in sp else loc[i]
            return sg[i]
        tg={0:np.eye(4)}
        rooti=joints[0]
        for i in joints:
            t=d['nodes'][i]['name'];parent=tg.get(parents.get(i),np.eye(4));lm=tlocal[i].copy()
            if t in mapping:
                s=mapping[t];pose=calc(si[s]);pr=basis(pose)
                # Root is a controller whose rest orientation is not pelvis-aligned.
                des=(Q@pr@basis(S[s]).T@Q.T@basis(T[t])) if t=='root' else Q@pr@twists[t]
                lm[:3,:3]=basis(parent).T@des
                if t=='root':
                    lm[1,3]+=(pose[1,3]-S[s][1,3])*.95
            tg[i]=parent@lm
            if i in rotout:
                quat=R.from_matrix(basis(lm)).as_quat()
                if rotout[i] and np.dot(quat,rotout[i][-1])<0:quat=-quat
                rotout[i].append(quat)
        skin=np.array([tg[i] for i in joints])@inv
        y=np.einsum('vki,vi->vk',skin[sj,1,:],shoev)
        min_y=float(np.min(np.sum(y*sw,axis=1)))
        corr=np.clip(-min_y,0 if jog else -.15,.15)
        corrections.append(float(corr));ground.append(min_y+float(corr))
        p=tg[rooti][:3,3].copy();p[1]+=corr;translation.append(p)
    ti=append(ts,'SCALAR');samplers=[];channels=[]
    def channel(i,kind,arr,typ):
        samplers.append({'input':ti,'output':append(arr,typ),'interpolation':'LINEAR'})
        channels.append({'sampler':len(samplers)-1,'target':{'node':i,'path':kind}})
    for i,a in rotout.items():channel(i,'rotation',a,'VEC4')
    channel(joints[0],'translation',translation,'VEC3')
    print(label,len(ts),duration,'ground',min(ground),max(ground),'correction',min(corrections),max(corrections),flush=True)
    return {'name':label,'samplers':samplers,'channels':channels},{'name':label,'source':path.name,'source_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'duration_s':duration,'sample_count':len(ts),'loop_intended':loop,'min_ground_m':min(ground),'max_ground_m':max(ground),'shoe_root_correction_range_m':[min(corrections),max(corrections)]}
d['animations']=[];reports=[]
for filename,label,loop,jog in [('Idle_relaxed','Idle',True,False),('Walk_forwards','Walk',True,False),('Run_jog_forwards','Jog',True,True),('Action_interact','Interact',False,False),('Action_pick_up_from_a_table','Pickup',False,False)]:
    a,r=bake(CACHE/'GLB'/f'{filename}.glb',label,loop,jog);d['animations'].append(a);reports.append(r)
while len(b)%4:b.append(0)
d['buffers'][0]['byteLength']=len(b)
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
target=OUT/'farmer-adult-asian-animated.glb';target.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(b))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(b),b'BIN\0')+b)
report={'artifact':target.name,'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'bytes':target.stat().st_size,'license':'CC0 MakeHuman and Quaternius Universal Animation Library, source archive verified via KinemIQ redistribution','source_provenance':json.loads((CACHE/'source-manifest.json').read_text()),'mapped_bones':mapping,'clips':reports,'notes':'In-place retarget and approximate shoe contact only; not runtime IK or full controller.'}
(OUT/'manifest-motion.json').write_text(json.dumps(report,indent=2))
