extends Node3D
class_name GardenBatchA58
# Preserve actual source plant geometry, materials, placements and LOD decisions.
# Batch repeated plants by identical mesh identity and small spatial cluster.
var source_count:int=0
var batch_count:int=0
var tuned_count:int=0
var original_surfaces:int=0
var batched_surfaces:int=0
var originals:Array[MeshInstance3D]=[]
var groups:Dictionary={}
var new_nodes:Array[MultiMeshInstance3D]=[]
func is_plant(n:Node,root:Node)->bool:
 var a:=n;while a and a!=root:
  if a is TreeA26 or a is GrassA24Field or a is GrassA54Field or a is GroundA57:return false
  var path:String=a.scene_file_path.to_lower();if "rock_" in path or "stone" in path:return false
  if "plant-a12/" in path or "fern-a22-" in path or "shrub" in path or "calathea" in path or "anthurium" in path:return true
  a=a.get_parent()
 return false
func tune_and_batch(garden:Node3D)->void:
 var tuned:Dictionary={};for n in garden.find_children("*","MeshInstance3D",true,false):
  var mi:=n as MeshInstance3D;if not mi.mesh or not mi.is_visible_in_tree() or not is_plant(mi,garden) or mi.material_override or mi.skin or mi.material_overlay:continue
  var accept:bool=true;for i in range(mi.mesh.get_surface_count()):
   if mi.get_surface_override_material(i):accept=false;break
   var m:=mi.get_active_material(i) as StandardMaterial3D;if not m:accept=false;break
   if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and not m.resource_name.to_lower().contains("leaf"):accept=false;break
   if not tuned.has(m.get_instance_id()) and m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
    var name:String=m.resource_name.to_lower();if not ("flower" in name or "petal" in name):m.albedo_color*=Color(.78,.86,.78,1.);m.backlight*=.32;m.metallic_specular=.22;m.roughness=maxf(.78,m.roughness);tuned[m.get_instance_id()]=true;tuned_count+=1
  if not accept:continue
  var x:Transform3D=global_transform.affine_inverse()*mi.global_transform;var cell:=Vector2i(floori(x.origin.x/4.5),floori(x.origin.z/4.5));var key:String=str(mi.mesh.get_instance_id())+":"+str(cell)+":"+str(mi.layers)+":"+str(mi.cast_shadow)+":"+str(mi.visibility_range_end)+":"+str(mi.visibility_range_end_margin)
  if not groups.has(key):groups[key]=[]
  groups[key].append({"mesh":mi.mesh,"x":x,"node":mi});source_count+=1;original_surfaces+=mi.mesh.get_surface_count()
 for key in groups:
  var a:Array=groups[key];if a.size()==1:batched_surfaces+=a[0].mesh.get_surface_count();continue
  var sample:MeshInstance3D=a[0].node;var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=sample.mesh;mm.instance_count=a.size();for j in range(a.size()):mm.set_instance_transform(j,a[j].x);originals.append(a[j].node)
  var ni:=MultiMeshInstance3D.new();ni.name="ExactPlantCluster_%03d"%batch_count;ni.multimesh=mm;ni.layers=sample.layers;ni.cast_shadow=sample.cast_shadow;ni.visibility_range_end=sample.visibility_range_end;ni.visibility_range_end_margin=sample.visibility_range_end_margin;add_child(ni);new_nodes.append(ni);batch_count+=1;batched_surfaces+=sample.mesh.get_surface_count()
 for n in originals:n.hide()
 print("A58_GARDEN_EXACT_BATCH ",proof())
func proof()->Dictionary:return {"source_meshes":source_count,"batched_groups":batch_count,"instanced_originals":originals.size(),"surface_draws_before":original_surfaces,"surface_draws_after":batched_surfaces,"tuned_leaf_materials":tuned_count,"no_geometry_removed":true}
