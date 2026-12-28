extends Node3D
## Isolated imported proxy equivalence, no full estate or simulated draws.
const Eager=preload("res://estate_geometry_a100_r51_candidate.gd")
const Skip=preload("res://estate_geometry_a111_greenhouse_proxy_skip_candidate.gd")
func visible_shell(root:Node3D)->Dictionary:
 var result:Dictionary={}
 for n in root.find_children("*","MeshInstance3D",true,false):
  if not n.is_visible_in_tree() or not n.mesh:continue
  result[str(root.get_path_to(n))]={"transform":n.global_transform,"mesh":n.mesh,"layers":n.layers,"shadows":n.cast_shadow}
 return result
func equal_shell(a:Dictionary,b:Dictionary)->int:
 assert(a.keys()==b.keys())
 var triangles:int=0
 for k in a:
  var m:Mesh=a[k].mesh;var n:Mesh=b[k].mesh
  assert(a[k].transform.is_equal_approx(b[k].transform) and a[k].layers==b[k].layers and a[k].shadows==b[k].shadows and m.get_surface_count()==n.get_surface_count())
  for i in range(m.get_surface_count()):
   var arr:Array=m.surface_get_arrays(i)
   assert(arr==n.surface_get_arrays(i) and m.surface_get_material(i)==n.surface_get_material(i))
   triangles+=int((arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null and not arr[Mesh.ARRAY_INDEX].is_empty() else arr[Mesh.ARRAY_VERTEX].size())/3)
 return triangles
func _ready()->void:
 assert("--a111-greenhouse-proxy-qa" in OS.get_cmdline_user_args())
 var baseline:=Eager.new();add_child(baseline)
 var start:int=Time.get_ticks_msec()
 var old:=baseline.load_scene_model("greenhouse");old.position=baseline.v(129.,35.);baseline.add_child(old);baseline.roots["greenhouse"]=old
 var eager_load_ms:int=Time.get_ticks_msec()-start
 var before:int=0
 for n in old.find_children("*","MultiMeshInstance3D",true,false):before+=n.multimesh.instance_count
 assert(before==8624)
 start=Time.get_ticks_msec();var eager:=baseline.replace_imported_greenhouse();var eager_filter_ms:int=Time.get_ticks_msec()-start
 for n in old.find_children("*","MultiMeshInstance3D",true,false):assert(not n.visible)
 var alternate:=Skip.new();add_child(alternate);start=Time.get_ticks_msec()
 var next:=alternate.load_scene_model("greenhouse");next.position=alternate.v(129.,35.);alternate.add_child(next);alternate.roots["greenhouse"]=next
 var lazy_load_ms:int=Time.get_ticks_msec()-start
 start=Time.get_ticks_msec();var skipped:=alternate.replace_imported_greenhouse();var lazy_filter_ms:int=Time.get_ticks_msec()-start
 assert(skipped.validated_never_instantiated==eager.removed_instances and skipped.removed_instances==0 and skipped.removed_triangles==eager.removed_triangles and skipped.retained_triangles==eager.retained_triangles)
 var triangles:=equal_shell(visible_shell(old),visible_shell(next));assert(triangles==68)
 assert(next.find_children("*","MultiMeshInstance3D",true,false).is_empty())
 print("A111_GREENHOUSE_PROXY_EXACT_PASS ",JSON.stringify({"eager_allocated_and_removed":before,"never_instantiated":skipped.validated_never_instantiated,"exact_retained_shell_triangles":triangles,"eager_load_ms":eager_load_ms,"eager_filter_ms":eager_filter_ms,"skip_load_ms":lazy_load_ms,"skip_filter_ms":lazy_filter_ms,"headless":DisplayServer.get_name()=="headless","component_only":true,"no_full_world_claim":true}))
 get_tree().quit()

