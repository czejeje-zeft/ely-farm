"""Bake validated A81 leaf-only coverage adjustment into original GLB copies.
No new geometry, texture, material, UV, normal, index, trunk or branch data.
"""
from pathlib import Path
import hashlib,json,struct,shutil
import numpy as np
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'assets/source-tree-a26'
DST=ROOT/'assets/source-tree-a81-baked'
RUNTIME=ROOT/'native/assets/generated/tree-a26'
QA=ROOT/'qa/quality/M1/tree-coverage-a81-baked'
FACTORS={'eco':1.209,'mid':1.271}
sha=lambda b:hashlib.sha256(b).hexdigest()
def read_glb(path):
 b=path.read_bytes();magic,ver,total=struct.unpack_from('<4sII',b); assert magic==b'glTF' and ver==2 and total==len(b)
 n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a
 j=json.loads(b[20:20+n]);n2,t2=struct.unpack_from('<II',b,20+n);assert t2==0x004e4942 and 28+n+n2==len(b)
 return b,j,bytearray(b[28+n:])
def getarr(j,buf,idx,dim):
 a=j['accessors'][idx];v=j['bufferViews'][a['bufferView']];dt=np.dtype({5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]);offset=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',dim*dt.itemsize)
 return np.ndarray((a['count'],dim),dtype=dt,buffer=buf,offset=offset,strides=(stride,dt.itemsize))
def pack(j,bin):
 a=json.dumps(j,separators=(',',':')).encode();a+=b' '*((-len(a))%4);bin+=bytes((-len(bin))%4)
 return struct.pack('<4sII',b'glTF',2,28+len(a)+len(bin))+struct.pack('<II',len(a),0x4e4f534a)+a+struct.pack('<II',len(bin),0x004e4942)+bin
def bake(mode,f):
 src=SRC/f'island_tree_01-{mode}.glb';dst=DST/f'island_tree_01-{mode}-a81-baked.glb'
 raw,j,b=read_glb(src);original=bytes(b);prims=j['meshes'][0]['primitives'];p=next(x for x in prims if 'leav' in j['materials'][x['material']]['name']);ai=p['attributes']['POSITION'];acc=j['accessors'][ai]
 ref=json.loads((SRC/'root-metrics-native.json').read_text())['trees']['island_tree_01'];lo=np.array(ref['bounds_position']);hi=lo+np.array(ref['bounds_size']);lo=np.minimum(lo,np.min([j['accessors'][x['attributes']['POSITION']]['min'] for x in prims],axis=0));hi=np.maximum(hi,np.max([j['accessors'][x['attributes']['POSITION']]['max'] for x in prims],axis=0))
 v=getarr(j,b,ai,3);before=v.astype(np.float64).copy();ind=getarr(j,b,p['indices'],1).reshape(-1,6).astype(np.int64); ids=np.sort(ind,axis=1); unique=np.ones(ids.shape,dtype=bool);unique[:,1:]=ids[:,1:]!=ids[:,:-1];assert np.all(unique.sum(axis=1)==4); ids=ids[unique].reshape(-1,4);assert np.unique(ids).size==v.size//3 and ids.size==v.size//3
 pts=before[ids];centres=pts.mean(axis=1);d=pts-centres[:,None,:];limits=np.full_like(d,np.inf);np.divide(hi-centres[:,None,:],d,out=limits,where=d>1e-7);np.divide(lo-centres[:,None,:],d,out=limits,where=d<-1e-7);factors=np.maximum(1,np.minimum(f,limits.min(axis=(1,2))));after=centres[:,None,:]+d*factors[:,None,None];v[ids]=after.astype(np.float32);assert np.max(np.abs(v[ids].mean(axis=1)-centres))<1e-6
 t=before[ind].reshape(-1,2,3,3);area=np.linalg.norm(np.cross(t[:,:,1]-t[:,:,0],t[:,:,2]-t[:,:,0]),axis=-1).sum(axis=1)*.5;ratio=(area*factors*factors).sum()/area.sum()
 acc['min']=v.min(axis=0).astype(float).tolist();acc['max']=v.max(axis=0).astype(float).tolist();assert np.all(v.min(0)>=lo-5e-7) and np.all(v.max(0)<=hi+5e-7)
 # Verify after undoing the positional edits, every binary byte equals the source.
 check=bytearray(b);getarr(j,check,ai,3)[:]=before.astype(np.float32);assert check==original
 baked=pack(j,b);dst.write_bytes(baked);RUNTIME.mkdir(exist_ok=True,parents=True);runtime=RUNTIME/dst.name;shutil.copyfile(dst,runtime);assert sha(runtime.read_bytes())==sha(baked);_,rj,rb=read_glb(dst);assert np.array_equal(getarr(rj,rb,ai,3),v)
 return {'mode':mode,'input':str(src.relative_to(ROOT)).replace('\\','/'),'output':str(dst.relative_to(ROOT)).replace('\\','/'),'source_sha256':sha(raw),'output_sha256':sha(baked),'runtime':str(runtime.relative_to(ROOT)).replace('\\','/'),'shared_textures':[{'file':x['uri'],'sha256':sha((SRC/x['uri']).read_bytes())} for x in j['images']],'factor':f,'leaf_components':len(ids),'bounds_capped':int(np.sum(factors<f-.001)),'original_triangle_count':sum(j['accessors'][x['indices']]['count']//3 for x in prims),'area_ratio':float(ratio),'leaf_area_m2_before':float(area.sum()),'leaf_area_m2_after':float((area*factors*factors).sum()),'binary_only_positions_changed':True,'centres_preserved':True,'bounds_preserved':True,'texture_uv_material_normal_index_nonleaf_binary_unchanged':True,'bytes':len(baked)}
DST.mkdir(exist_ok=True,parents=True);QA.mkdir(exist_ok=True,parents=True)
r={'source':'Poly Haven island_tree_01 CC0','method':'A81 measured projected foliage area recovery; source original reference qa/quality/M6/vegetation-a73/source-projected-coverage.json','baked_native_visual_test_pending':True,'stage':'Run python tools/bake_a81_leaf_coverage.py; identical verified GLBs are copied into native/assets/generated/tree-a26 beside existing shared A26 textures; source GLBs intentionally reference shared textures from source-tree-a26 when staged. No duplicate images.','assets':[bake(mode,factor) for mode,factor in FACTORS.items()]};(DST/'provenance.json').write_text(json.dumps(r,indent=2));(QA/'bake-proof.json').write_text(json.dumps(r,indent=2));print(json.dumps(r,indent=2))
