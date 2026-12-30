extends RefCounted
## Stage-only exact R21 visual mesh swap, original skin/skeleton/material pointers retained.
const BASE="res://assets/avatar-r21/Rocketbox.glb"
const RECEIPT="res://assets/avatar-r26/R26R2-receipt.json"
const PATHS={"R26-near":"res://assets/avatar-r26/R26R2-Near.glb","R26-mid":"res://assets/avatar-r26/R26R2-Mid.glb"}
const HASHES={"R26-near":"2c9636da7c121f7599600605861984230f5017db053fe144f8a556270d268ce2","R26-mid":"dbfeb939f2fe0a781015eba1f093d8f778b860790bbcab05e523d6063e1ff6aa"}
var mi:MeshInstance3D
var rig:Skeleton3D
var original:Mesh
var original_skin:Skin
var original_path:NodePath
var variants:Dictionary={}
var setup_proof:Dictionary={}
var current:String="R21"
var old_blends:Array=[]
func collect(n:Node,cls:StringName,found:Array)->void:
 if n.is_class(cls):found.append(n)
 for c in n.get_children():collect(c,cls,found)
func digest(v:Variant)->String:return var_to_bytes(v).hex_encode().sha256_text()
func surface_exact(a:Mesh,b:Mesh,i:int)->bool:
 return digest(a.surface_get_arrays(i))==digest(b.surface_get_arrays(i)) and digest(a.surface_get_blend_shape_arrays(i))==digest(b.surface_get_blend_shape_arrays(i))
func rig_exact(a:Skeleton3D,b:Skeleton3D)->bool:
 if a.get_bone_count()!=80 or b.get_bone_count()!=80:return false
 for i in range(80):
  if a.get_bone_name(i)!=b.get_bone_name(i) or a.get_bone_parent(i)!=b.get_bone_parent(i) or a.get_bone_rest(i)!=b.get_bone_rest(i):return false
 return true
func skin_exact(a:Skin,b:Skin)->bool:
 if a==null or b==null or a.get_bind_count()!=b.get_bind_count():return false
 for i in range(a.get_bind_count()):
  if a.get_bind_bone(i)!=b.get_bind_bone(i) or a.get_bind_name(i)!=b.get_bind_name(i) or a.get_bind_pose(i)!=b.get_bind_pose(i):return false
 return true
func install(model:Node3D)->bool:
 if FileAccess.get_sha256(BASE)!="81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b":return false
 var receipt:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RECEIPT))
 var mm:Array=[];var ss:Array=[];collect(model,"MeshInstance3D",mm);collect(model,"Skeleton3D",ss)
 if mm.size()!=1 or ss.size()!=1:return false
 mi=mm[0];rig=ss[0];original=mi.mesh;original_skin=mi.skin;original_path=mi.skeleton
 if original.get_surface_count()!=3 or original.get_blend_shape_count()!=175:return false
 variants["R21"]=original
 var proofs:Dictionary={}
 for id in PATHS:
  if FileAccess.get_sha256(PATHS[id])!=HASHES[id]:return false
  var packed:=load(PATHS[id]) as PackedScene
  if packed==null:return false
  var root:=packed.instantiate();var ms:Array=[];var rs:Array=[];collect(root,"MeshInstance3D",ms);collect(root,"Skeleton3D",rs)
  if ms.size()!=1 or rs.size()!=1:root.free();return false
  var other:MeshInstance3D=ms[0];var sk:Skeleton3D=rs[0];var mesh:Mesh=other.mesh
  if mesh.get_surface_count()!=3 or mesh.get_blend_shape_count()!=175 or not rig_exact(rig,sk) or not skin_exact(original_skin,other.skin):root.free();return false
  for i in range(175):
   if original.get_blend_shape_name(i)!=mesh.get_blend_shape_name(i):root.free();return false
  if not surface_exact(original,mesh,0) or not surface_exact(original,mesh,1):root.free();return false
  # Exact original source material resource, not merely visually similar duplicate.
  for i in range(3):mesh.surface_set_material(i,original.surface_get_material(i))
  var ar:Array=mesh.surface_get_arrays(2);var htris:int=ar[Mesh.ARRAY_INDEX].size()/3
  var rec:Dictionary=receipt.near if id=="R26-near" else receipt.mid
  if htris!=int(rec.triangles) or ar[Mesh.ARRAY_VERTEX].size()!=int(rec.vertices):root.free();return false
  proofs[id]={"source_sha":HASHES[id],"same_rig_rest":true,"same_skin_binds":true,"body_head_arrays_and_morphs_exact":true,"original_material_pointer_all_surfaces":true,"hair_triangles":htris,"hair_vertices":ar[Mesh.ARRAY_VERTEX].size(),"source_mesh_bytes":rec.bytes}
  variants[id]=mesh;root.free()
 var oa:Array=original.surface_get_arrays(2);proofs["R21"]={"hair_triangles":oa[Mesh.ARRAY_INDEX].size()/3,"hair_vertices":oa[Mesh.ARRAY_VERTEX].size(),"source_sha":FileAccess.get_sha256(BASE)}
 setup_proof={"variants":proofs,"same_identity_face_body":true,"same_original_skin":true,"no_material_override":true,"mid_budget_pass":int(receipt.mid.triangles)<=4000,"near_budget_pass":int(receipt.near.triangles)<=12000}
 return mode("R21")
func mode(id:String)->bool:
 if not variants.has(id):return false
 var blend:Array=[]
 for i in range(mi.mesh.get_blend_shape_count()):blend.append(mi.get_blend_shape_value(i))
 mi.mesh=variants[id]
 for i in range(blend.size()):mi.set_blend_shape_value(i,float(blend[i]))
 current=id
 return unchanged()
func unchanged()->bool:
 if mi.skin!=original_skin or mi.skeleton!=original_path:return false
 for i in range(3):
  if mi.mesh.surface_get_material(i)!=original.surface_get_material(i):return false
 return mi.mesh==variants[current]
func evidence()->Dictionary:
 var blends:Array=[]
 for i in range(mi.mesh.get_blend_shape_count()):blends.append(mi.get_blend_shape_value(i))
 return {"mode":current,"mesh_same_as_selected":mi.mesh==variants[current],"skin_and_skeleton_and_materials_exact":unchanged(),"blend_digest":digest(blends),"original_R21_restored":mi.mesh==original,"hair_triangles":setup_proof.variants[current].hair_triangles,"hair_vertices":setup_proof.variants[current].hair_vertices}
