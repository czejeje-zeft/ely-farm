extends Node3D
class_name StaticBatchA53
# Exact static opaque/scissor surfaces; original colliders, any movable doors,
# glass, animations and source models remain. Batch groups retain 6m spatial
# clustering, shadow and layer flags; no material similarity approximation.
var originals:Array[MeshInstance3D]=[]
var merged:Array[MeshInstance3D]=[]
var stats:Dictionary={}
func has_dynamic_parent(n:Node,root:Node)->bool:
 var a:Node=n
 while a and a!=root:
  if a is EstateInteractable or a is AnimatableBody3D or a is CharacterBody3D or a is TreeA26 or a is GrassA24Field:return true
  for child in a.get_children():
   if child is AnimationPlayer or child is Skeleton3D:return true
  a=a.get_parent()
 return false
func batch(root:Node3D,cell_size:float=6.)->Dictionary:
 var groups:Dictionary={};var initial_draws:int=0;var original_triangles:int=0;var rejected:int=0
 for n in root.find_children("*","MeshInstance3D",true,false):
  var mi:=n as MeshInstance3D
  if not mi.mesh or not mi.is_visible_in_tree() or mi.skin or mi.material_overlay or has_dynamic_parent(mi,root):continue
  var ok:bool=true;var entries:Array=[];var xform:=global_transform.affine_inverse()*mi.global_transform;var center:=xform*mi.mesh.get_aabb().get_center();var cell:=Vector3i(floori(center.x/cell_size),floori(center.y/4.),floori(center.z/cell_size))
  for i in range(mi.mesh.get_surface_count()):
   var mat:=mi.get_active_material(i)
   if not mat is StandardMaterial3D or (mat.transparency not in [BaseMaterial3D.TRANSPARENCY_DISABLED,BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]) or (mat.uv1_triplanar and not mat.uv1_world_triplanar):ok=false;break
   var a:Array=mi.mesh.surface_get_arrays(i);if a.is_empty() or a[Mesh.ARRAY_VERTEX]==null:ok=false;break
   if a[Mesh.ARRAY_BONES]!=null and a[Mesh.ARRAY_BONES].size()>0:ok=false;break
   var format:int=0
   for k in range(Mesh.ARRAY_MAX):
    if a[k]!=null and a[k].size()>0:format|=1<<k
   var t:int=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and a[Mesh.ARRAY_INDEX].size()>0 else a[Mesh.ARRAY_VERTEX].size())/3
   var id:String=str(mat.get_instance_id())+":"+str(cell)+":"+str(format)+":"+str(mi.layers)+":"+str(mi.cast_shadow);entries.append({"mesh":mi.mesh,"surface":i,"transform":xform,"mat":mat,"key":id,"tris":t,"layers":mi.layers,"shadow":mi.cast_shadow})
  if not ok or entries.is_empty():rejected+=1;continue
  originals.append(mi)
  for e in entries:
   if not groups.has(e.key):groups[e.key]=[]
   groups[e.key].append(e);original_triangles+=e.tris;initial_draws+=1
 var result_triangles:int=0
 for key in groups:
  var items:Array=groups[key];var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for e in items:st.append_from(e.mesh,e.surface,e.transform)
  st.set_material(items[0].mat);var mesh:=st.commit();assert(mesh and mesh.get_surface_count()==1)
  var a:Array=mesh.surface_get_arrays(0);var tri:int=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and a[Mesh.ARRAY_INDEX].size()>0 else a[Mesh.ARRAY_VERTEX].size())/3;result_triangles+=tri
  var mi:=MeshInstance3D.new();mi.mesh=mesh;mi.layers=items[0].layers;mi.cast_shadow=items[0].shadow;mi.name="ExactStaticGroup_%04d"%merged.size();add_child(mi);merged.append(mi)
 assert(original_triangles==result_triangles,"all static surface triangles retained")
 stats={"original_mesh_instances":originals.size(),"original_surfaces":initial_draws,"merged_surfaces":merged.size(),"original_triangles":original_triangles,"merged_triangles":result_triangles,"unbatched_rejected":rejected}
 print("A53_STATIC_BATCH ",root.name," ",stats);set_batched(false);return stats
func set_batched(enabled:bool)->void:
 for n in originals:n.visible=not enabled
 for n in merged:n.visible=enabled
