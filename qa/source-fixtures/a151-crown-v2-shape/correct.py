import struct,json,numpy as np,hashlib,pathlib,copy
from scipy.spatial import cKDTree
old_path=pathlib.Path('../crown-island02-hierarchy/candidate.glb');original=pathlib.Path('../island02-card-rebake/island_tree_02-eco.glb');old=old_path.read_bytes();assert hashlib.sha256(old).hexdigest()=='b12bd3d1de87bf532142ca046ff2b37c03a2a27d09dffdf3210c15991c7cb402';assert hashlib.sha256(original.read_bytes()).hexdigest()=='9ae8a98e4093ba713706951bbb5648cc4631b6c110af5f752ca8e356238cd558'
prior=json.load(open('../crown-island02-winding-review/receipt.json'));affected=np.asarray(prior['affected_tubes'],dtype=int);assert len(affected)==37
jlen,jtype=struct.unpack_from('<II',old,12);doc=json.loads(old[20:20+jlen]);blen,btype=struct.unpack_from('<II',old,20+jlen);oldbin=old[28+jlen:28+jlen+blen];newbin=bytearray(oldbin);pre_doc=copy.deepcopy(doc)
def ar(idx,buf):
 a=doc['accessors'][idx];v=doc['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0);dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]);n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];return np.ndarray((a['count'],n),dtype=dt,buffer=buf,offset=off,strides=(v.get('byteStride',n*dt.itemsize),dt.itemsize)),off
prims=doc['meshes'][0]['primitives'];p=prims[4];pi=p['attributes']['POSITION'];ni=p['attributes']['NORMAL'];v,voff=ar(pi,newbin);n,noff=ar(ni,newbin);v0,_=ar(pi,oldbin);n0,_=ar(ni,oldbin);idx,_=ar(p['indices'],oldbin);ix=idx.reshape(-1,3)
# Exact author layout 1792 tubes x3 rings x5 vertices (4 unique + seam), 16 indexed faces/tube.
v0r=v0.reshape(-1,3,5,3).astype(float);n0r=n0.reshape(-1,3,5,3).astype(float);vr=v.reshape(-1,3,5,3);nr=n.reshape(-1,3,5,3);assert len(vr)==1792 and len(ix)==28672
cent=v0r[:,:,:4].mean(2);rad=v0r-cent[:,:,None,:]
def unit(x):return x/np.linalg.norm(x)
def skew(x):return np.array([[0,-x[2],x[1]],[x[2],0,-x[0]],[-x[1],x[0],0]])
def rot_axis(axis,theta):
 k=skew(axis);return np.eye(3)+np.sin(theta)*k+(1-np.cos(theta))*(k@k)
def transport(a,b):
 cos=float(np.clip(a@b,-1,1));x=np.cross(a,b);sn=np.linalg.norm(x)
 if sn<1e-12:
  if cos>0:return np.eye(3)
  q=unit(np.cross(a,[1,0,0] if abs(a[0])<.8 else [0,1,0]));return rot_axis(q,np.pi)
 return rot_axis(x/sn,np.arctan2(sn,cos))
changes=[]
for ti in affected:
 points=cent[ti];tans=np.array([unit(points[1]-points[0]),unit(points[2]-points[0]),unit(points[2]-points[1])]);u=unit(n0r[ti,0,0]-tans[0]*(n0r[ti,0,0]@tans[0]))
 for k in (1,2):
  transported=transport(tans[k-1],tans[k])@u;u=unit(transported-tans[k]*(transported@tans[k]));old_u=unit(n0r[ti,k,0]-tans[k]*(n0r[ti,k,0]@tans[k]));theta=float(np.arctan2(tans[k]@np.cross(old_u,u),np.clip(old_u@u,-1,1)));R=rot_axis(tans[k],theta)
  vr[ti,k]=(cent[ti,k]+rad[ti,k]@R.T).astype(np.float32);nr[ti,k]=(n0r[ti,k]@R.T).astype(np.float32);changes.append({'tube':int(ti),'ring':k,'rotation_deg':np.degrees(theta)})
# Strict binary ownership: only affected authored ring1/2 positions + normals may change.
allowed=np.zeros(len(oldbin),dtype=bool);stride=12
for ti in affected:
 for k in (1,2):
  start=(ti*15+k*5)*stride
  for off in (voff,noff):allowed[off+start:off+start+5*stride]=True
changed=np.frombuffer(oldbin,dtype=np.uint8)!=np.frombuffer(newbin,dtype=np.uint8);assert not np.any(changed&~allowed)
assert np.array_equal(vr[:,0],v0r[:,0].astype(np.float32));unchanged=np.setdiff1d(np.arange(len(vr)),affected);assert np.array_equal(vr[unchanged],v0r[unchanged].astype(np.float32));assert np.array_equal(nr[unchanged],n0r[unchanged].astype(np.float32));assert np.array_equal(nr[:,0],n0r[:,0].astype(np.float32))
# Respect exact accessor declared extrema, changing only generated wood POSITION/NORMAL extrema if needed.
for ai,arr in [(pi,v),(ni,n)]:
 for key,val in [('min',arr.min(0).tolist()),('max',arr.max(0).tolist())]:
  if key in doc['accessors'][ai]:doc['accessors'][ai][key]=val
assert doc['materials']==pre_doc['materials'] and doc['images']==pre_doc['images'] and doc['textures']==pre_doc['textures'];assert doc['meshes']==pre_doc['meshes'];assert doc['bufferViews']==pre_doc['bufferViews']
# Two independent inversion checks: face geometric vs averaged normals; true outward radial vs given centerline.
def metrics(vx,nx):
 vx=vx.astype(float);nx=nx.astype(float);fn=np.cross(vx[ix[:,1]]-vx[ix[:,0]],vx[ix[:,2]]-vx[ix[:,0]]);alen=np.linalg.norm(fn,axis=1);fnu=fn/alen[:,None];dot=np.einsum('ik,ijk->ij',fnu,nx[ix]);mean=nx[ix].mean(1);mean/=np.linalg.norm(mean,axis=1)[:,None];mean_dot=np.einsum('ij,ij->i',fnu,mean)
 rings=vx.reshape(-1,3,5,3)[:,:,:4];c=rings.mean(2);rv=rings-c[:,:,None,:];rn=np.linalg.norm(rv,axis=-1);ur=rv/rn[:,:,:,None];adj=(ur[:,:-1]*ur[:,1:]).sum(-1);ratio=np.linalg.norm((rv[:,:-1]+rv[:,1:])*.5,axis=-1)/((rn[:,:-1]+rn[:,1:])*.5)
 ti=np.arange(len(ix))//16;seg=(np.arange(len(ix))%16)//8;a=c[ti,seg];b=c[ti,seg+1];fc=vx[ix].mean(1);delta=b-a;t=np.clip(np.sum((fc-a)*delta,axis=1)/np.sum(delta**2,axis=1),0,1);radial=fc-(a+delta*t[:,None]);rdot=np.sum(fnu*radial,axis=1)/np.linalg.norm(radial,axis=1);sel=np.isin(ti,affected)
 return {'all_avg_normal_negative':int((mean_dot<0).sum()),'all_avg_dot_min':float(mean_dot.min()),'selected_avg_dot_min':float(mean_dot[sel].min()),'all_corner_neg_counts':np.sum(dot<0,axis=0).tolist(),'selected_corner_dot_min':float(dot[sel].min()),'all_radial_negative':int((rdot<0).sum()),'selected_radial_negative':int((rdot[sel]<0).sum()),'selected_radial_dot_min':float(rdot[sel].min()),'all_degenerate':int((alen<=1e-12).sum()),'minimum_area':float(alen.min()/2),'selected_ring_radial_adj_min':float(adj[affected].min()),'selected_midradius_ratio_min':float(ratio[affected].min()),'selected_midradius_under_0_6':int((ratio[affected]<.6).sum()),'all_midradius_under_0_6':int((ratio<.6).sum()),'unaffected_midradius_under_0_6':int((ratio[unchanged]<.6).sum())},c,rn
before,c0,r0=metrics(v0,n0);after,c1,r1=metrics(v,n);centerline_max=float(np.linalg.norm(c1-c0,axis=-1).max());radius_max=float(np.max(abs(r1-r0)))
assert before['all_radial_negative']==96 and before['selected_midradius_under_0_6']==40
assert after['selected_radial_negative']==0 and after['all_radial_negative']==0 and after['all_avg_normal_negative']==0 and after['all_degenerate']==0
assert after['all_corner_neg_counts']==[0,0,0] and after['selected_midradius_under_0_6']==0 and after['unaffected_midradius_under_0_6']==before['unaffected_midradius_under_0_6']
assert centerline_max<1e-6 and radius_max<1e-6
# Verify new source-authored leaf bases remain attached to actual generated centerlines.
lv,_=ar(prims[3]['attributes']['POSITION'],oldbin);lu,_=ar(prims[3]['attributes']['TEXCOORD_0'],oldbin);leaf=lv.reshape(-1,4,3);uv=lu.reshape(-1,4,2);li=np.argsort(uv[:,:,1],axis=1)[:,2:];bases=np.take_along_axis(leaf,li[:,:,None],axis=1).mean(1)
pairs=np.concatenate([c1[:,[0,1]],c1[:,[1,2]]]);a,b=pairs[:,0],pairs[:,1];tree=cKDTree((a+b)/2);_,near=tree.query(bases,k=20);aa=a[near];bb=b[near];dd=bb-aa;ts=np.clip(np.sum((bases[:,None,:]-aa)*dd,axis=-1)/np.sum(dd**2,axis=-1),0,1);dist=np.linalg.norm(bases[:,None,:]-(aa+ts[:,:,None]*dd),axis=-1).min(1);assert float(dist.max())<1e-6
# No source prefix or non-selected buffer bytes changed, no source mesh/repaint.
source=original.read_bytes();sj=struct.unpack_from('<I',source,12)[0];sb=struct.unpack_from('<I',source,20+sj)[0];srcbin=source[28+sj:28+sj+sb];assert bytes(newbin[:len(srcbin)])==srcbin
raw=json.dumps(doc,separators=(',',':')).encode();raw+=b' '*((-len(raw))%4);out=struct.pack('<III',0x46546c67,2,12+8+len(raw)+8+len(newbin))+struct.pack('<II',len(raw),0x4E4F534A)+raw+struct.pack('<II',len(newbin),0x004E4942)+newbin
pathlib.Path('candidate-v2-twig-frame.glb').write_bytes(out);receipt={'scope':'local generated twig correction only; no source material/leaf/root changes; no native or CI','source_sha256':hashlib.sha256(source).hexdigest(),'prior_candidate_sha256':hashlib.sha256(old).hexdigest(),'corrected_candidate_sha256':hashlib.sha256(out).hexdigest(),'affected_tube_ids':affected.tolist(),'affected_rings':changes,'position_normal_binary_changed_bytes':int(changed.sum()),'allowed_bytes':int(allowed.sum()),'outside_selected_binary_delta':0,'source_binary_prefix_exact':True,'all_leaf_buffers_exact':True,'root_ring0_exact_for_all_tubes':True,'other_tubes_exact':True,'all_original_materials_and_geometry_exact_vs_prior':True,'all_indices_and_uv_exact':True,'centerline_displacement_max_m':centerline_max,'ring_vertex_radius_delta_max_m':radius_max,'leaf_base_centerline_max_m':float(dist.max()),'leaf_bases_over_1mm':int((dist>.001).sum()),'before':before,'after':after,'remaining_unaffected_4_midspans_below_0_6_preserved_by_scope':True,'visual_or_native_acceptance':False}
pathlib.Path('receipt.json').write_text(json.dumps(receipt,indent=2));print(json.dumps({k:v for k,v in receipt.items() if k not in ('affected_rings','affected_tube_ids')},indent=2))
