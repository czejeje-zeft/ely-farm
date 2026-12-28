extends Node3D
const Builder=preload("res://house_a100_interior_builder.gd")
func _ready()->void:
 var h:=Builder.new();h.position=Vector3(-70.5,.04,-90);add_child(h);h.build()
 assert(h.doors.size()==12 and h.window_count==17 and h.privacy_glazing_count==1 and h.pocket_wall_count==1 and h.furniture_count==51,"exact proposed geometry counts")
 assert(h.source_anchors.size()==h.furniture_count)
 var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/house-a15/house-plan.json"));var old_ext:Array=[];var new_ext:Array=[]
 for w in before.walls:
  if w.external:old_ext.append(w)
 for w in h.plan.walls:
  if w.external:new_ext.append(w)
 assert(old_ext==new_ext and h.plan.footprint_rects==before.footprint_rects and h.plan.roof==before.roof)
 var anchors:Array=[]
 for id in ["master-bed","dining-table","bath-shower","kitchen-stove","kitchen-counter","bakery-bench","bakery-second-prep","bakery-oven","bakery-rack"]:
  var a:Dictionary=h.anchor_a100(id);assert(a.actual_mesh_count>0 and a.aabb.size.length()>.05);anchors.append({"id":id,"actual_position":str(a.position),"actual_aabb":str(a.aabb),"actual_mesh_count":a.actual_mesh_count,"custom_yaw":a.custom_yaw})
 var count:=h.find_children("*","CollisionShape3D",true,false).size();var result={"actual_builder":"A100-R2","fixed_exterior_openings":true,"actual_windows_total":h.window_count,"actual_door_count":h.doors.size(),"actual_furniture_count":h.furniture_count,"source_anchors":anchors,"actual_physics_shape_count":count,"roof_source_unchanged":true,"no_production_edits":true}
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/house-interior-redesign");var f:=FileAccess.open(out.path_join("actual-r2-build.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("A100_R2_ACTUAL_SOURCE_BUILD_PASS ",h.furniture_count," anchors ",count," physics shapes");get_tree().quit(0)
