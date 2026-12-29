extends Node
## Physical mattress occupancy for an explicitly abstracted sleep fade. The
## avatar remains locked at the exact reachable bedside position. This is NOT
## an authored lie-down animation or a claim of visible body contact.
var house:HouseA15Builder
var actor:EstatePlayer
var bed:Node3D
var mattress:MeshInstance3D
var coarse:StaticBody3D
var coarse_shape:CollisionShape3D
var target:PhysicsBody3D
var mattress_box:AABB
var mattress_pose:Transform3D
var bed_pose:Transform3D
var reservation_pose:Transform3D
var reservation_size=Vector3(.55,.30,1.76)
var reserved:StaticBody3D
var reserved_shape:CollisionShape3D
var enter_actor_pose:Transform3D
var actual_claims:int=0
var actual_releases:int=0
var actual_refusals:int=0
var last_reason:String=""
func install(h:HouseA15Builder,p:EstatePlayer,ray_target:PhysicsBody3D)->bool:
 house=h;actor=p;target=ray_target;bed=h.interior.get_node_or_null("master-bed") as Node3D
 if not is_instance_valid(bed) or not is_instance_valid(target):return false
 var a:Dictionary=h.call("anchor_a100","master-bed");var row:Dictionary=h.call("source_row_a100","master-bed");var width:float=row.w;var depth:float=row.d;var height:float=row.h
 for m in bed.get_children():
  if m is MeshInstance3D and absf(m.position.y-.51)<.0005:
   var b:AABB=m.transform*m.get_aabb()
   if absf(b.size.x-width*.97)<.006 and absf(b.size.y-.20)<.006 and absf(b.size.z-depth*.94)<.006:
    assert(mattress==null,"unique source mattress");mattress=m;mattress_box=b
 for n in h.interior.get_children():
  if not n is StaticBody3D:continue
  for c in n.get_children():
   if c is CollisionShape3D and c.shape is BoxShape3D:
    if c.global_position.distance_to(h.to_global((a.aabb as AABB).get_center()))<.012 and c.shape.size.distance_to(Vector3(width,height,depth))<.015:
     assert(coarse==null,"unique original bed coarse collider");coarse=n;coarse_shape=c
 if not is_instance_valid(mattress) or not is_instance_valid(coarse):return false
 mattress_pose=mattress.global_transform;bed_pose=bed.global_transform
 # A single adult sleeping berth on exact measured mattress, separate from
 # visible avatar and linen. Reservation is the mattress footprint, not a
 # human body shell; the upper bed visual headboard/pillow are not colliders.
 var center:=Vector3(-width*.23,mattress_box.end.y+reservation_size.y*.5+.002,.035)
 var b:=AABB(center-reservation_size*.5,reservation_size)
 if b.position.x<mattress_box.position.x+.015 or b.end.x>mattress_box.end.x-.015 or b.position.z<mattress_box.position.z+.015 or b.end.z>mattress_box.end.z-.015:return false
 reservation_pose=bed.global_transform*Transform3D(Basis.IDENTITY,center)
 reserved=StaticBody3D.new();reserved.name="AbstractPhysicalSleepBerthA115";reserved.collision_layer=0;reserved.collision_mask=0;add_child(reserved);reserved.global_transform=reservation_pose
 reserved_shape=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=reservation_size;reserved_shape.shape=s;reserved.add_child(reserved_shape)
 return true
func occupied()->bool:return is_instance_valid(reserved) and reserved.collision_layer==2
func clear_berth()->bool:
 if not is_instance_valid(mattress) or not is_instance_valid(coarse_shape) or not is_instance_valid(reserved):last_reason="Actual source bed unavailable";return false
 if not mattress.global_transform.is_equal_approx(mattress_pose) or not bed.global_transform.is_equal_approx(bed_pose):last_reason="Actual source bed moved";return false
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=reserved_shape.shape;q.transform=reservation_pose;q.collision_mask=3;q.margin=.002
 # Exclude only measured coarse whole-bed owner, own reservation, actual
 # station ray and player at the bedside. All other room geometry counts.
 q.exclude=[coarse.get_rid(),reserved.get_rid(),actor.get_rid(),target.get_rid()]
 var hits:=actor.get_world_3d().direct_space_state.intersect_shape(q,1)
 if not hits.is_empty():last_reason="Sleep berth blocked by "+str(hits[0].collider.name);return false
 return true
func claim()->bool:
 if occupied() or not actor.is_on_floor() or not clear_berth():actual_refusals+=1;return false
 enter_actor_pose=actor.global_transform;reserved.collision_layer=2;actual_claims+=1;last_reason="";return true
func active_valid()->bool:
 return occupied() and actor.global_transform.origin.distance_to(enter_actor_pose.origin)<.015 and clear_berth()
func release()->void:
 if not occupied():return
 reserved.collision_layer=0;actual_releases+=1
func proof()->Dictionary:
 return {"actual_mattress_local_bounds":str(mattress_box),"actual_mattress_support_y":bed.to_global(Vector3(0.,mattress_box.end.y,0.)).y,"actual_berth_world_transform":str(reservation_pose),"berth_size_m":reservation_size,"berth_lower_face_above_mattress_m":.002,"exact_source_coarse_bed_shape_preserved":true,"actual_claims":actual_claims,"actual_releases":actual_releases,"actual_refusals":actual_refusals,"currently_claimed":occupied(),"last_reason":last_reason,"visible_lying_body_animation":false,"actor_grounded_bedside_abstraction":true}
