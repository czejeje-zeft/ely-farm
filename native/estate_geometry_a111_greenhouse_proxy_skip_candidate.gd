extends "res://estate_geometry_a111_lazy_animals_candidate.gd"
## Source-only greenhouse proxy elimination. The previous A33 exact
## replacement removes every one of 8,624 temporary GPU instances.
## Retain the source prototype and exact existing shell filtering; only omit
## instantiation of records proven in the same replacement region/height.
var greenhouse_source_groups:Dictionary={}
var greenhouse_source_nodes:Dictionary={}
var proxy_load_ms:int=0
var proxy_filter_ms:int=0
func load_scene_model(n:String)->Node3D:
 if n!="greenhouse":return super.load_scene_model(n)
 var start:int=Time.get_ticks_msec()
 var packed:=load(WM+"models/greenhouse.glb") as PackedScene;assert(packed)
 var model:=packed.instantiate() as Node3D
 greenhouse_source_groups=read_data(WM+"models/greenhouse-instances.json")
 for key in greenhouse_source_groups:
  var source:=model.find_child(key,true,false) as MeshInstance3D
  assert(source and source.mesh,"missing exact source prototype "+str(key))
  greenhouse_source_nodes[key]=source;source.hide()
 proxy_load_ms=Time.get_ticks_msec()-start
 return model
func source_pose(record:Array)->Transform3D:
 var q:=Quaternion(record[1][0],record[1][1],record[1][2],record[1][3])
 var b:=Basis(q.normalized()).scaled_local(Vector3(record[2][0],record[2][1],record[2][2]))
 return Transform3D(b,Vector3(record[0][0],record[0][1],record[0][2]))
func replace_imported_greenhouse()->Dictionary:
 var start:int=Time.get_ticks_msec()
 var root:Node3D=roots["greenhouse"]
 var replacement:=EstateProxyReplacementA32.new(Rect2(69.65,74.65,40.7,25.7))
 var checked:int=0;var groups:Array=[]
 assert(root.find_children("*","MultiMeshInstance3D",true,false).is_empty())
 # Identical source prototype local transform and parent as the original
 # imported batch. The original A32 filter uses source JSON (not GPU reads).
 for key in greenhouse_source_groups:
  var src:MeshInstance3D=greenhouse_source_nodes[key]
  assert(is_instance_valid(src) and not src.visible)
  var source_bound:=src.mesh.get_aabb();var count:int=0
  for rec in greenhouse_source_groups[key]:
   var b:AABB=src.global_transform*source_pose(rec)*source_bound
   assert(b.end.y>replacement.min_height and b.end.y<=replacement.max_height and replacement.in_footprint(b),"unexpected retained greenhouse instance "+str(key))
   count+=1;checked+=1
  groups.append({"source":key,"validated_records":count,"bound":str(source_bound)})
 assert(checked==8624)
 # No fake removed count: actual branch allocated zero MultiMeshes, then
 # applies the unchanged exact A32 visible shell triangle filtering.
 replacement.apply(root,greenhouse_source_groups)
 assert(replacement.cleared_instances==0 and replacement.retained_instances==0 and replacement.cleared_triangles==16940 and replacement.retained_triangles==68)
 proxy_filter_ms=Time.get_ticks_msec()-start
 var d:=replacement.audit();d.merge({"validated_never_instantiated":checked,"source_groups":groups,"proxy_load_ms":proxy_load_ms,"proxy_filter_ms":proxy_filter_ms,"same_shell_source_filter":true},true)
 print("A111_GREENHOUSE_DISCARDED_PROXY_SKIP ",JSON.stringify(d))
 return d
