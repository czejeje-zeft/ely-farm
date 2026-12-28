"""A94 source authored CC0 blink morph: use exact MakeHuman base topology
and official Mika Suominen Faceunits01 targets; retain original A80 source
positions, indices, UV, skin weights, rig, eyes, textures and animations.
Propagate authored morph through original proxy barycentric mappings for
eyelashes/eyebrows. No bone rotation approximation and no new identity."""
from pathlib import Path
import json,struct,hashlib,sys
import numpy as np
ROOT=Path(__file__).resolve().parents[1]
source_builder=Path(__file__).with_name("build-human-candidate.py")
ns={"__file__":str(source_builder),"__name__":"__source_geometry__"}
exec(compile(source_builder.read_text().split("binary=bytearray()")[0],str(source_builder),"exec"),ns)
assert not ns["DETAIL"]
base=ns["base"];scale=ns["scale"];mesh_arrays=ns["mesh_arrays"];world=ns["world"];body_pos=ns["body_pos"];body_uv=ns["body_uv"];visible=ns["visible_body"];body_faces=ns["body_faces"];weights=ns["weights"]
detail="--stable-detail" in sys.argv
tag="detail" if detail else "eco"
source=ROOT/f"native/assets/generated/human-a28/farmer-a28-{tag}.glb"
raw=source.read_bytes();l=struct.unpack_from("<I",raw,12)[0];doc=json.loads(raw[20:20+l]);binary=bytearray(raw[28+l:]);srcdir=ROOT/"assets/source-faceunits-a94"
manifest=json.loads((srcdir/"source-manifest.json").read_text())
def ac(i):
 a=doc["accessors"][i];v=doc["bufferViews"][a["bufferView"]];dt=np.dtype({5126:"<f4",5123:"<u2",5125:"<u4",5121:"u1"}[a["componentType"]]);c={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]]
 return np.ndarray((a["count"],c),dtype=dt,buffer=binary,offset=v.get("byteOffset",0)+a.get("byteOffset",0),strides=(v.get("byteStride",c*dt.itemsize),dt.itemsize)).copy()
def add(a):
 a=np.ascontiguousarray(a,dtype="<f4");binary.extend(b"\0"*((-len(binary))%4));start=len(binary);binary.extend(a.tobytes());vi=len(doc["bufferViews"]);doc["bufferViews"].append({"buffer":0,"byteOffset":start,"byteLength":a.nbytes,"target":34962});idx=len(doc["accessors"]);doc["accessors"].append({"bufferView":vi,"componentType":5126,"count":len(a),"type":"VEC3","min":a.min(0).astype(float).tolist(),"max":a.max(0).astype(float).tolist()});return idx
delta={}
for n in ["eyeBlinkLeft","eyeBlinkRight"]:
 f=srcdir/(n+".target");exact=next(x for x in manifest["entries"].values() if x["file"]==f.name)
 assert hashlib.sha256(f.read_bytes()).hexdigest()==exact["sha256"]
 out=np.zeros_like(base)
 for line in f.read_text().splitlines():
  a=line.split()
  if len(a)!=4 or not a[0].isdigit():continue
  i=int(a[0]);assert 0<=i<len(base);out[i]=[float(x) for x in a[1:]]
 delta[n]=out*np.array([-scale,scale,-scale])
 print(n,"base nonzero",int(np.sum(np.linalg.norm(delta[n],axis=1)>0)),"max mm",np.linalg.norm(delta[n],axis=1).max()*1000)
# Exact source body/proxy emitted ordering reconstructed from original arrays.
# Proxy offsets are unchanged; deform only barycentrically interpolated source
# vertex deltas, as official MPFB export propagates child shape keys.
original_body=(body_pos,body_uv,visible,weights,body_faces)
if detail:
 body_pos,body_uv,body_faces,weights,visible=ns["loop_body_detail"](body_pos,body_uv,body_faces,weights,visible)
maps={"Human skin - genuine MakeHuman CC0 texture":(body_pos,body_uv,visible,weights,body_faces,None)}
for part,stem,mat in [("eyelashes",ns["lashes"],"Eyelashes"),("eyebrows",ns["brow"],"Eyebrow hairs")]:
 q=ns["assets"][part];rows,_=ns["parse_proxy"](stem.with_suffix(".mhclo"));maps[mat]=(q[0],q[1],q[2],q[3],q[2],rows)
report={}
for p in doc["meshes"][0]["primitives"]:
 attr=p["attributes"];name=doc["materials"][p["material"]]["name"];orig=ac(attr["POSITION"]);normal=ac(attr["NORMAL"]);idx=ac(p["indices"]).reshape(-1)
 p["targets"]=[]
 if name in maps:
  pos,uv,faces,skin,normal_faces,rows=maps[name]
  orig_arrays=mesh_arrays(pos,uv,faces,skin,normal_faces);assert np.max(abs(orig_arrays[0]-orig))<1e-6,(name,"source positions mismatch")
  assert np.array_equal(orig_arrays[-1],idx),(name,"source triangles mismatch")
  assert np.max(abs(orig_arrays[1]-normal))<1e-5,(name,"source normals mismatch")
  report[name]={"positions_unchanged":True,"indices_unchanged":True,"normal_unchanged":True,"targets":{}}
  for k,src_delta in delta.items():
   local=src_delta if rows is None else np.array([np.sum(src_delta[ids]*np.asarray(coef)[:,None],axis=0) for ids,coef,_ in rows])
   if detail and rows is None:
    bp,bu,bv,bw,bf=original_body
    changed_pos,changed_uv,changed_faces,changed_weights,changed_visible=ns["loop_body_detail"](bp+src_delta,bu,bf,bw,bv)
    changed=mesh_arrays(changed_pos,changed_uv,changed_visible,changed_weights,changed_faces)
   else:changed=mesh_arrays(pos+local,uv,faces,skin,normal_faces)
   dd=changed[0]-orig;dn=changed[1]-normal
   dist=np.linalg.norm(dd,axis=1)
   p["targets"].append({"POSITION":add(dd),"NORMAL":add(dn)})
   report[name]["targets"][k]={"affected_vertices":int(np.sum(dist>1e-7)),"max_offset_mm":float(dist.max()*1000),"p95_nonzero_mm":float(np.quantile(dist[dist>1e-7],.95)*1000) if np.any(dist>1e-7) else 0}
 else:
  # glTF requires same target count every primitive; zero deltas preserve all
  # workwear, eyes, hair, original skin bones and equipment geometry exactly.
  zero=np.zeros_like(orig)
  a=add(zero)
  for k in delta:p["targets"].append({"POSITION":a,"NORMAL":a})
doc["meshes"][0]["weights"]=[0.,0.]
doc["meshes"][0].setdefault("extras",{})["targetNames"]=list(delta)
doc["asset"]["generator"]="ELY Farm original A28 + exact source Faceunits01 blink morph"
binary.extend(b"\0"*((-len(binary))%4));doc["buffers"][0]["byteLength"]=len(binary)
s=json.dumps(doc,separators=(",",":")).encode();s+=b" "*((-len(s))%4)
outdir=ROOT/"native/assets/avatar-a94-stable";outdir.mkdir(exist_ok=True)
target=outdir/f"farmer-a28-blink-{tag}.glb";target.write_bytes(struct.pack("<4sII",b"glTF",2,28+len(s)+len(binary))+struct.pack("<I4s",len(s),b"JSON")+s+struct.pack("<I4s",len(binary),b"BIN\0")+binary)
proof={"source_original_a28_sha256":hashlib.sha256(raw).hexdigest(),"morph_source":manifest,"candidate_sha256":hashlib.sha256(target.read_bytes()).hexdigest(),"candidate_bytes":target.stat().st_size,"shape_targets":list(delta),"source_rig_joints":len(doc["skins"][0]["joints"]),"source_animation_count":len(doc["animations"]),"same_base_silhouette_weights_uv_materials":True,"actual_reconstructed_geometry_checks":report,"native_review_pending":True}
(outdir/f"manifest-{tag}.json").write_text(json.dumps(proof,indent=2))
print(json.dumps(proof,indent=2))
