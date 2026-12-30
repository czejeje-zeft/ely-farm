"""R26 independent scalp-rooted procedural guide groom, not original card edits.
Exact original head texture/rig/body and hair atlas unchanged; geometry-only derivative.
"""
from pathlib import Path
import struct,json,hashlib,sys,math,copy
import numpy as np
from PIL import Image
import io
from collections import defaultdict
R=Path(__file__).resolve().parent
src=Path(sys.argv[1]) if len(sys.argv)>1 else R.parent/'r21-recipe/recipe-test-output/Rocketbox.glb'
atlas=Path(sys.argv[2]) if len(sys.argv)>2 else R.parent/'r17/fixture/Rocketbox_m002_opacity_color.png'
out=Path(sys.argv[2]) if len(sys.argv)>2 else R/'R26R2-Near.glb'
S=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
assert S(src)=='81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b'

b=src.read_bytes();n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);data=bytearray(b[28+n:])
orig=copy.deepcopy(g);DT={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def raw(v,dt,count,off=0):
 bv=g['bufferViews'][v];return np.frombuffer(data,dtype=dt,count=count,offset=bv.get('byteOffset',0)+off).copy()
def acc(i):
 a=g['accessors'][i];dt=DT[a['componentType']];c=N[a['type']];v=raw(a['bufferView'],dt,a['count']*c,a.get('byteOffset',0)).reshape(-1,c) if 'bufferView'in a else np.zeros((a['count'],c),dt)
 if 'sparse' in a:
  s=a['sparse'];si=s['indices'];sv=s['values'];idx=raw(si['bufferView'],DT[si['componentType']],s['count'],si.get('byteOffset',0));v[idx]=raw(sv['bufferView'],dt,s['count']*c,sv.get('byteOffset',0)).reshape(-1,c)
 return v
h=g['meshes'][0]['primitives'][2];attrs={k:acc(v) for k,v in h['attributes'].items()};pos=attrs['POSITION'];uv=attrs['TEXCOORD_0'];ix=acc(h['indices']).reshape(-1,3);mp=[{k:acc(a) for k,a in t.items()} for t in h['targets']]

key=lambda i:tuple(pos[i])+tuple(uv[i])

rng=np.random.default_rng(20261230)
hp=g['meshes'][0]['primitives'][1];ha={k:acc(v) for k,v in hp['attributes'].items()};hv=ha['POSITION'];hu=ha['TEXCOORD_0'];ht=acc(hp['indices']).reshape(-1,3);hm=[{k:acc(a) for k,a in t.items()} for t in hp['targets']]
# Decode exact source PNGs straight from original pinned GLB (no runtime source staging dependency).
def get_png(name):
 image=next(i for i in g['images'] if i['name']==name)
 bv=g['bufferViews'][image['bufferView']];raw=bytes(data[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']])
 return raw
head_raw=get_png('m002_head_color');hair_raw=get_png('m002_opacity_color')
head_sha=hashlib.sha256(head_raw).hexdigest();hair_sha=hashlib.sha256(hair_raw).hexdigest()
assert head_sha=='281e1739d23919defe6b9bc18b69a320feb6dde3acea20bbf0fa785ad403744b'
assert hair_sha=='45eaee0f3c986da9582b3684a7ee329f8d43cb455bf837bb76560f310f7ecfe8'
head_color=np.asarray(Image.open(io.BytesIO(head_raw)).convert('RGB'))
hair_rgba=np.asarray(Image.open(io.BytesIO(hair_raw)).convert('RGBA'))
center=np.array([0.,1.704,0.006])
def norm(v):
 n=np.linalg.norm(v);return v/n if n>1e-10 else v
def pixel(im,q):
 x,y=np.clip(np.round(q*2048-.5).astype(int),0,2047);return im[y,x]
# Outer source hair envelope, never use original sheets as new geometry.
def ray_setup(p,t):
 a=p[t[:,0]];e1=p[t[:,1]]-a;e2=p[t[:,2]]-a
 return a.astype(float),e1.astype(float),e2.astype(float)
H=ray_setup(hv,ht);F=ray_setup(pos,ix)
def ray_outer(direction,mesh,want_hit=False):
 a,e1,e2=mesh;d=np.broadcast_to(direction,e2.shape)
 p=np.cross(d,e2);det=np.einsum('ij,ij->i',e1,p);valid=np.abs(det)>1e-10
 inv=np.divide(1.,det,out=np.zeros_like(det),where=valid)
 s=center-a;u=inv*np.einsum('ij,ij->i',s,p);q=np.cross(s,e1);v=inv*np.einsum('ij,ij->i',d,q);t=inv*np.einsum('ij,ij->i',e2,q)
 valid&=(u>=-1e-6)&(v>=-1e-6)&((u+v)<=1+1e-6)&(t>0)
 if not valid.any():return (0.,None,None) if want_hit else 0.
 idx=np.flatnonzero(valid);i=idx[np.argmax(t[idx])]
 return (float(t[i]),int(i),np.array([1-u[i]-v[i],u[i],v[i]])) if want_hit else float(t[i])
# Exact dark scalp area and source exterior geometry.
p0,p1,p2=(hv[ht[:,i]] for i in range(3));areas=np.linalg.norm(np.cross(p1-p0,p2-p0),axis=1)/2
# Use only unique position triangles to avoid duplicated seams in root area.
seen=set();valid_t=[]
for i,t in enumerate(ht):
 k=tuple(sorted(tuple(np.round(hv[v],7)) for v in t))
 if k in seen:continue
 seen.add(k)
 if max(hv[t,1])>1.594 and areas[i]>1e-10:valid_t.append(i)
valid_t=np.array(valid_t);prob=areas[valid_t]/areas[valid_t].sum()
def scalp_region(p,q):
 x,y,z=p;c=pixel(head_color,q).astype(float)
 # dark photo scalp only; reject dark eyebrows/eye/ears via geometric hairline bounds.
 front=np.clip((z-.012)/.075,0,1);side=np.clip(abs(x)/.085,0,1)
 threshold=1.605+.118*front*(1-.53*side)+.024*side
 return y>=threshold and y>=1.594 and c[0]<122 and c[1]<95 and c[2]<82 and c.mean()<93
# Uniform surface area roots with minimum spacing enforcement.
roots=[];rejected=defaultdict(int);min_spacing=.0017
for tries in range(44000):
 if len(roots)>=950:break
 i=int(rng.choice(valid_t,p=prob));t=ht[i];u,v=rng.random(2)
 if u+v>1:u,v=1-u,1-v
 w=np.array([1-u-v,u,v]);p=w@hv[t];q=w@hu[t]
 if not scalp_region(p,q):rejected['not_scalp']+=1;continue
 if roots and min(np.linalg.norm(p-r[0]) for r in roots[-200:])<min_spacing:rejected['spacing']+=1;continue
 roots.append((p,t,w))
assert len(roots)>=850,len(roots)
# Actual opaque hair pigment samples; no synthesized colors or altered texture.
# Texture UV paths in three reviewed directional source atlas regions.
patches=[]
for _ in range(10000):
 if len(patches)>=400:break
 k=int(rng.integers(0,3))
 if k==0:q=np.array([rng.uniform(.095,.31),rng.uniform(.575,.64)]);d=norm(np.array([.6,-1.]))
 elif k==1:q=np.array([rng.uniform(.44,.59),rng.uniform(.27,.40)]);d=norm(np.array([1.,.25]))
 else:q=np.array([rng.uniform(.49,.89),rng.uniform(.658,.692)]);d=norm(np.array([0.,-1.]))
 d2=np.array([-d[1],d[0]]);length=rng.uniform(.006,.018);width=rng.uniform(.001,.0023)
 samples=[pixel(hair_rgba,q+d*length*t+d2*width*u) for t in np.linspace(0,1,6) for u in [-1,0,1]]
 a=np.asarray(samples)
 if a[:,3].min()<220 or np.max(a[:,:3].mean(1))>105:continue
 patches.append((q,d,d2,length,width))
assert len(patches)>=150,len(patches)
extra={k:[] for k in attrs};mextra=[{k:[] for k in t} for t in hm];newtris=[];records=[];bad=defaultdict(int)
for ri,(root,ids,w) in enumerate(roots):
 x,y,z=root;rad=norm(root-center);sn=norm(w@ha['NORMAL'][ids]);sn=sn if np.dot(sn,rad)>0 else -sn
 # Independently authored scalp tangent flow: part near right crown, sweep left-front over forehead,
 # right side/back laid downward. Shape length and sweep fit original short hairstyle.
 front=np.clip((z+.035)/.12,0,1);top=np.clip((y-1.725)/.067,0,1)
 if top>.25 and (x<.038 or z>.045):
  dir0=norm(np.array([-1.0,-.28,.48+.35*front]));length=rng.uniform(.031,.066)*(0.75+.25*top)
 elif top>.25:
  dir0=norm(np.array([.82,-.5,-.32]));length=rng.uniform(.026,.047)
 else:
  dir0=norm(np.array([-.10*np.sign(x),-1.,-.22]));length=rng.uniform(.018,.035)
 tangent=norm(dir0-rad*np.dot(dir0,rad))
 if np.linalg.norm(tangent)<.9:bad['tangent']+=1;continue
 phase=rng.uniform(0,2*np.pi);angle=length/max(np.linalg.norm(root-center),.075)
 width=float(rng.uniform(.00055,.00145))*(1+.25*top);lift=float(rng.uniform(.0022,.0065))*(.7+.45*top)
 # True curved guide on surface, not original hair sheet projection. Raycast scalp each control point.
 points=[];rads=[];scales=[];clipped=0
 for j,t in enumerate(np.linspace(0,1,7)):
  turn=.10*np.sin(np.pi*t)*np.sin(phase);binorm=norm(np.cross(rad,tangent))
  r=norm(rad*np.cos(angle*t)+tangent*np.sin(angle*t)+binorm*turn*np.sin(angle*t))
  hr,hit,hw=ray_outer(r,H,True);fr=ray_outer(r,F)
  if hr<=0:bad['head_ray']+=1;break
  surface=center+r*hr
  if j>0 and abs(surface[0])>.060 and surface[1]<1.716:
   surf_uv=hw@hu[ht[hit]]
   # Source skin hit outside the dark scalp region is an anatomical boundary (temple/ear).
   # Stop before crossing the actual head skin. Front swept bangs remain allowed separately.
   if not scalp_region(surface,surf_uv):bad['lateral_skin_stop']+=1;break
  # Geometric hairline limit outside front scalp: swept bangs may extend over forehead
  # but never below original reference front silhouette/global envelope.
  if surface[2]>.055 and abs(surface[0])<.07 and surface[1]<1.724:break
  # Use original envelope only as a bound, not a surface projection.
  off=(-.00015 if j==0 else (.00065+lift*np.sin(np.pi*t)**.8))
  lim=max(.0005,min(.008,fr-hr+.0015)) if fr>0 else .0028
  if off>lim:off=lim;clipped+=1
  p=surface+r*off
  if p[1]<1.594 or p[1]>1.8244 or abs(p[0])>.1058 or p[2]<-.1183 or p[2]>.1222:break
  points.append(p);rads.append(r);scales.append(t)
 if len(points)<4:bad['short']+=1;continue
 # Full strand is one tapered curved narrow ribbon. 950*6*2 ≤11400 triangles.
 p=np.array(points);rads=np.array(rads);q,d,d2,uvlength,uvwidth=patches[int(rng.integers(len(patches)))]
 base=len(extra['POSITION'])
 # Root-based skin and morph transfer. Original head morphs remain exact; all strand points follow its root.
 ww=defaultdict(float)
 for vi,v in zip(ids,w):
  for bone,bw in zip(ha['JOINTS_0'][vi],ha['WEIGHTS_0'][vi]):ww[int(bone)]+=float(bw)*v
 nz=sorted([(r,s) for r,s in ww.items() if s>1e-8],key=lambda v:-v[1])
 if len(nz)>4:bad['root_weights']+=1;continue
 js=np.zeros(4,np.uint16);ws=np.zeros(4,np.float32)
 for i,(bone,val) in enumerate(nz):js[i]=bone;ws[i]=val
 ws/=ws.sum()
 root_pos_morph=[w@m['POSITION'][ids] for m in hm]
 # Hair ribbon normals rotate with rig; original face morph normal stays on head, no arbitrary face change.
 for j,pt in enumerate(p):
  t=j/(len(p)-1);tan=norm(p[min(j+1,len(p)-1)]-p[max(0,j-1)]);side=norm(np.cross(rads[j],tan));nn=norm(np.cross(tan,side));nn=nn if np.dot(nn,rads[j])>0 else -nn
  # broad root coverage, smooth location-dependent tapered tip.
  wd=width*(.7+.3*np.sin(np.pi*t))*(1-.88*t**3)
  for sign in [-1,1]:
   extra['POSITION'].append(pt+side*wd*.5*sign);extra['NORMAL'].append(nn);extra['TEXCOORD_0'].append(q+d*uvlength*t+d2*uvwidth*sign);extra['JOINTS_0'].append(js);extra['WEIGHTS_0'].append(ws)
   for dd,mpv in zip(mextra,root_pos_morph):dd['POSITION'].append(mpv);dd['NORMAL'].append(np.zeros(3))
 nt=0
 for j in range(len(p)-1):
  a=base+2*j;b=a+1;c=a+2;d=c+1
  for tri in [[a,c,b],[b,c,d]]:
   vv=np.array([extra['POSITION'][k] for k in tri]);n=np.cross(vv[1]-vv[0],vv[2]-vv[0])
   if np.linalg.norm(n)<1e-10:continue
   if np.dot(n,extra['NORMAL'][tri[0]])<0:tri=[tri[0],tri[2],tri[1]]
   newtris.append(tri);nt+=1
 records.append({'vertex_start':base,'vertex_count':len(p)*2,'root':root.tolist(),'length_m':float(np.linalg.norm(np.diff(p,axis=0),axis=1).sum()),'triangles':nt,'control_points':len(p),'clipped_envelope_points':clipped,'width_mm':width*1000,'region':('front_top_sweep' if top>.25 and (x<.038 or z>.045) else 'right_top' if top>.25 else 'side_back')})
assert len(records)>650 and len(newtris)<12000,(len(records),len(newtris))
def push(arr,typ,component,include_min=False,sparse=False):
 arr=np.ascontiguousarray(arr,dtype=DT[component]);arr=arr.reshape(-1,N[typ]);count=len(arr)
 def bv(bytes_):
  while len(data)%4:data.append(0)
  off=len(data);data.extend(bytes_);i=len(g['bufferViews']);g['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(bytes_)});return i
 a={'componentType':component,'count':count,'type':typ}
 if include_min:a.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
 if sparse:
  nz=np.flatnonzero(np.any(arr!=0,axis=1))
  if not len(nz):nz=np.array([0])
  a['sparse']={'count':len(nz),'indices':{'bufferView':bv(nz.astype('<u2').tobytes()),'componentType':5123},'values':{'bufferView':bv(arr[nz].tobytes())}}
 else:a['bufferView']=bv(arr.tobytes())
 i=len(g['accessors']);g['accessors'].append(a);return i

# Freeze near and mid from identical root/guide bake. Mid retains deterministic stratified 1/3
# of each spatial region and widens each pair 1.50x; no pose/material changes.
base_g=copy.deepcopy(orig);base_data=bytes(data)
all_extra={k:np.asarray(v,dtype=attrs[k].dtype) for k,v in extra.items()}
all_mextra=[{k:np.asarray(v,dtype=np.float32) for k,v in d.items()} for d in mextra]
all_tri=np.asarray(newtris);source_sha=S(src)
def make_model(dst,selected,width_scale):
 global g,data,h
 g=copy.deepcopy(base_g);data=bytearray(base_data);h=g['meshes'][0]['primitives'][2]
 selected=np.asarray(selected,dtype=int);vs=[]
 for i in selected:
  rr=records[i];vs.extend(range(rr['vertex_start'],rr['vertex_start']+rr['vertex_count']))
 vs=np.asarray(vs,dtype=int);remap=np.full(len(all_extra['POSITION']),-1,dtype=int);remap[vs]=np.arange(len(vs));tri=remap[all_tri];tri=tri[np.all(tri>=0,axis=1)]
 for k,v in attrs.items():
  old=h['attributes'][k];a=g['accessors'][old];arr=all_extra[k][vs].copy()
  if k=='POSITION' and width_scale!=1.:
   pairs=arr.reshape(-1,2,3);c=pairs.mean(1,keepdims=True);arr=(c+(pairs-c)*width_scale).reshape(-1,3)
  h['attributes'][k]=push(arr,a['type'],a['componentType'],k=='POSITION')
 for t,d in zip(h['targets'],all_mextra):
  for k,a in t.copy().items():t[k]=push(d[k][vs],'VEC3',5126,True,True)
 h['indices']=push(tri,'SCALAR',5123)
 assert g['meshes'][0]['primitives'][:2]==orig['meshes'][0]['primitives'][:2]
 for k in ['nodes','materials','textures','images','skins','samplers']:assert g[k]==orig[k]
 assert g['accessors'][:len(orig['accessors'])]==orig['accessors'] and g['bufferViews'][:len(orig['bufferViews'])]==orig['bufferViews']
 assert len(vs)<20000
 while len(data)%4:data.append(0)
 g['buffers'][0]['byteLength']=len(data);j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
 dst.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(data))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\x00')+data)
 return {'sha256':S(dst),'bytes':dst.stat().st_size,'triangles':len(tri),'vertices':len(vs),'guides':len(selected),'width_scale':width_scale}
mid=[]
for region in sorted(set(r['region'] for r in records)):
 ids=[i for i,r in enumerate(records) if r['region']==region]
 mid.extend(ids[::3])
near=make_model(out,range(len(records)),1.)
mid_path=out.with_name(out.name.replace('Near','Mid'))
assert mid_path!=out
mid_result=make_model(mid_path,sorted(mid),1.50)
assert near['triangles']<=12000 and mid_result['triangles']<=4000
receipt={'source_sha':source_sha,'source_atlas_sha':hair_sha,'source_head_atlas_sha':head_sha,'near':near,'mid':mid_result,'roots_sampled':len(roots),'source_pigment_patches':len(patches),'root_reject':dict(rejected),'guide_reject':dict(bad),'head_body_rig_material_exact':True,'independent_scalp_groom':True,'source_sheets_not_used_as_new_geometry':True,'visual_acceptance':False,'records':records}
out.with_suffix('.json').write_text(json.dumps(receipt,indent=2));print({k:v for k,v in receipt.items() if k!='records'})
