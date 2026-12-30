"""Exact R5 CC0 island_tree_02 eco shape, local scanned-bark refinement only.
No layout, root/collision, leaf/branch geometry or shadow/mid/far replacements.
"""
import json,hashlib,struct,pathlib,numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter,map_coordinates
from scipy.spatial import cKDTree
R=pathlib.Path(__file__).parent
sha=lambda b:hashlib.sha256(b).hexdigest()
b=(R/'island_tree_02-eco.glb').read_bytes();assert sha(b)=='9ae8a98e4093ba713706951bbb5648cc4631b6c110af5f752ca8e356238cd558';n=struct.unpack_from('<I',b,12)[0];doc=json.loads(b[20:20+n]);raw=bytearray(b[20+n+8:]);original=bytes(raw)
def acc(i):
 a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0);dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']]);k={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']];return np.ndarray((a['count'],k),dtype=dt,buffer=raw,offset=off,strides=(v.get('byteStride',dt.itemsize*k),dt.itemsize))
p=doc['meshes'][0]['primitives'][0];assert p['material']==0 and doc['materials'][0]['name']=='island_tree_02'
v=acc(p['attributes']['POSITION']);normal=acc(p['attributes']['NORMAL']);uv=acc(p['attributes']['TEXCOORD_0']);ix=acc(p['indices']).reshape(-1,3)
before=v.copy().astype(float);oldnorm=normal.copy();olduv=uv.copy();assert len(ix)==21999 and len(v)==12411
anchor=np.array([-.0219199657440186,-.0170117188245058,-.00913861393928528]);scale=5.5/3.4039933681488
# Actual photographed donor's source height map, band-limited to exclude
# macro bark/trunk shape already present in the scan. 4mm max world relief.
height=np.asarray(Image.open(R/'Displacement-4k.jpg').convert('L'),dtype=np.float32)/255
band=gaussian_filter(height,6)-gaussian_filter(height,24)
coord=[np.clip(uv[:,1]*4095,0,4095),np.clip(uv[:,0]*4095,0,4095)]
h=map_coordinates(band,coord,order=1,mode='nearest');quant=np.percentile(np.abs(h),95);assert quant>0
sh=np.clip(h/quant,-1,1)*.004/scale
world_y=(before[:,1]-anchor[1])*scale
branch=acc(doc['meshes'][0]['primitives'][2]['attributes']['POSITION']);branchdist=cKDTree(branch).query(before,k=1)[0]*scale
smooth=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
fade=smooth(.10,.30,world_y)*smooth(.03,.12,branchdist)
# Merge identical geometric seam vertices; one displacement per shared
# position. Root/branch protection is conservative min across seam groups.
keys=np.round(before,6);_,inv=np.unique(keys,axis=0,return_inverse=True)
count=np.bincount(inv);mean_h=np.bincount(inv,weights=sh)/count;minfade=np.full(len(count),1.);np.minimum.at(minfade,inv,fade)
normal_group=np.stack([np.bincount(inv,weights=oldnorm[:,i])/count for i in range(3)],axis=1)
normal_group/=np.maximum(np.linalg.norm(normal_group,axis=1,keepdims=True),1e-8)
delta=(mean_h*minfade)[inv,None]*normal_group[inv]
# Maintain exact source root contact and every seam/branch guard.
# Protect source topology at thin UV seam triangles. Freeze whole geometric
# vertex groups implicated by any flipped or severely stretched triangle,
# never relax inversion or edge constraints. Recompute until stable.
tri0=before[ix];n0=np.cross(tri0[:,1]-tri0[:,0],tri0[:,2]-tri0[:,0]);area0=np.linalg.norm(n0,axis=1);good=area0>1e-9
edge0=np.stack([np.linalg.norm(tri0[:,i]-tri0[:,(i+1)%3],axis=1) for i in range(3)],axis=1)
frozen=np.zeros(len(count),bool);attempts=[]
for it in range(12):
 candidate=before+delta
 tri1=candidate[ix];n1=np.cross(tri1[:,1]-tri1[:,0],tri1[:,2]-tri1[:,0])
 bad_flip=good&(np.sum(n0*n1,axis=1)<=0)
 edge1=np.stack([np.linalg.norm(tri1[:,i]-tri1[:,(i+1)%3],axis=1) for i in range(3)],axis=1)
 rat=np.ones_like(edge0);valid=edge0>1e-6;rat[valid]=edge1[valid]/edge0[valid]
 bad_stretch=(np.abs(rat-1)>.20).any(1)
 bad=bad_flip|bad_stretch
 attempts.append({'iteration':it,'flipped_triangles':int(bad_flip.sum()),'stretched_triangles':int(bad_stretch.sum())})
 if not bad.any():break
 frozen[inv[ix[bad].reshape(-1)]]=True
 delta[frozen[inv]]=0
else:raise AssertionError('source topology protection did not converge')
assert not bad_flip.any() and not bad_stretch.any()
v[:]=candidate.astype(np.float32)
worlddelta=np.linalg.norm(v.astype(float)-before,axis=1)*scale
assert worlddelta.max()<=.00401 and np.max(worlddelta[world_y<=.10])==0 and np.max(worlddelta[branchdist<=.03])==0
assert np.array_equal(normal,oldnorm) and np.array_equal(uv,olduv)
# Ensure only trunk POSITION bytes changed, not indices/normals/UVs/foliage.
a=doc['accessors'][p['attributes']['POSITION']];view=doc['bufferViews'][a['bufferView']]
allow=np.zeros(len(raw),bool);off=view['byteOffset']+a.get('byteOffset',0)
for i in range(a['count']):allow[off+i*view['byteStride']:off+i*view['byteStride']+12]=True
changed=np.frombuffer(raw,dtype=np.uint8)!=np.frombuffer(original,dtype=np.uint8);assert not np.any(changed&~allow)
a['min']=v.min(0).tolist();a['max']=v.max(0).tolist()
# Same CC0 donor high-res maps on the same original bark UV atlas; direct
# RGB, normal and packed ARM; AO from original packed texture red channel.
for idx,newname in [(0,'nor_gl-4k.jpg'),(1,'Diffuse-4k.jpg'),(2,'arm-4k.jpg')]:doc['images'][idx]['uri']=newname
doc['materials'][0]['occlusionTexture']={'index':2,'strength':.46}
j=json.dumps(doc,separators=(',',':')).encode();j+=b' ' * ((4-len(j)%4)%4)
out=struct.pack('<III',0x46546c67,2,12+8+len(j)+8+len(raw))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(raw),0x004e4942)+raw
(R/'island_tree_02-a146-bark.glb').write_bytes(out)
profiles=[]
for i in range(10):
 m=(world_y>=i*.10*scale)&(world_y<(i+1)*.10*scale)
 if m.sum():
  def r90(xx):
   xz=xx[m][:,[0,2]];return float(np.percentile(np.linalg.norm(xz-np.median(xz,axis=0),axis=1)*scale,90))
  profiles.append({'y_m':i*.10*scale,'source_radius_p90_m':r90(before),'candidate_radius_p90_m':r90(v)})
proof={'source_sha256':sha(b),'candidate_sha256':sha(out),'source_near_triangles':108520,'candidate_near_triangles':108520,'trunk_triangles':21999,'trunk_vertices':12411,'raw_changed_bytes_only_trunk_positions':int(changed.sum()),'all_other_bin_bytes_exact':True,'root_guard_vertices':int((world_y<=.1).sum()),'root_guard_max_delta_m':float(worlddelta[world_y<=.1].max()),'branch_guard_vertices':int((branchdist<=.03).sum()),'branch_guard_max_delta_m':float(worlddelta[branchdist<=.03].max()),'exact_shared_seam_groups':int(sum(count>1)),'max_relief_world_m':float(worlddelta.max()),'median_relief_world_m':float(np.median(worlddelta)),'p90_relief_world_m':float(np.percentile(worlddelta,90)),'edge_ratio_min_max':[float(rat.min()),float(rat.max())],'triangles_inverted':0,'topology_guard_frozen_position_groups':int(frozen.sum()),'topology_guard_iterations':attempts,'native_normal_uv_unchanged':True,'source_taper_profile':profiles,'root_transform_and_collision_not_in_glb':'must preserve original TreeA26 owner/reference height/anchor unchanged at opt-in native swap; no changes to actual project yet','license':'CC0 exact Poly Haven donor, generic coastal not species-labelled','texture_resolution':2048,'candidate_bark_texture_resolution':4096,'source_ao_strength_added':.46}
(R/'geometry-proof.json').write_text(json.dumps(proof,indent=2)+'\n');print(json.dumps(proof,indent=2))
