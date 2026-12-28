extends Node3D
const Before=preload("res://house_a100_interior_r4_candidate.gd")
const After=preload("res://house_a100_interior_r51_candidate.gd")
const Anchors=preload("res://house_station_anchors_a100.gd")
func near_vec(a:Vector3,b:Vector3)->bool:return a.distance_to(b)<.0002
func near_box(a:AABB,b:AABB)->bool:return near_vec(a.position,b.position) and near_vec(a.size,b.size)
func _ready()->void:
 var moving:Array[String]=["family-media-screen"]
 var a:=Before.new();a.position=Vector3(-70.5,.04,-90.);add_child(a);a.build()
 var old_sources:Dictionary=a.source_anchors.duplicate(true);var old_stations:Dictionary=Anchors.new().build(a);var old_plan:Dictionary=a.plan.duplicate(true)
 var old_collisions:int=a.find_children("*","CollisionShape3D",true,false).size();a.free()
 var h:=After.new();h.position=Vector3(-70.5,.04,-90.);add_child(h);h.build()
 assert(h.plan.walls==old_plan.walls and h.plan.rooms==old_plan.rooms and h.plan.footprint_rects==old_plan.footprint_rects and h.plan.roof==old_plan.roof)
 assert(h.doors.size()==12 and h.window_count==17 and h.furniture_count==51 and h.find_children("*","CollisionShape3D",true,false).size()==old_collisions)
 var preserved:int=0
 for k in old_sources:
  if k in moving:continue
  var q:Dictionary=h.anchor_a100(k);var o:Dictionary=old_sources[k]
  assert(near_box(q.aabb,o.aabb) and near_vec(q.position,o.position),"changed unrelated actual furniture "+str(k))
  preserved+=1
 var stations:=Anchors.new().build(h)
 for k in old_stations:
  assert(near_vec(stations[k].point,old_stations[k].point) and near_box(stations[k].actual_source_bounds,old_stations[k].actual_source_bounds),"changed station anchor "+str(k))
 assert(h.roof_r4_records.size()==7 and h.roof_furniture.size()==7 and h.measured_decoration.size()>=4 and h.r5_source_proofs.size()==2 and h.r51_curtain_records.size()==2)
 var result={"R51_actual_geometry":true,"same_structural_layout":true,"actual_colliders":old_collisions,"preserved_furniture_anchors":preserved,"unchanged_gameplay_stations":stations.size(),"changed_lounge_ids":moving,"measured_decoration":h.measured_decoration,"roof_furniture":h.roof_furniture,"r5_source_proofs":h.r5_source_proofs,"r51_curtain_records":h.r51_curtain_records}
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/house-interior-redesign");var f:=FileAccess.open(out.path_join("actual-r51-equivalence.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close()
 print("A100_R51_ACTUAL_GEOMETRY_EQUIVALENCE_PASS ",preserved," unchanged furniture ",stations.size()," exact stations ",old_collisions," collisions");get_tree().quit(0)
