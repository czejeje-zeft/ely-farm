extends Node3D
const Builder=preload("res://house_a100_interior_r51_candidate.gd")
const AnchorMap=preload("res://house_station_anchors_a100.gd")
const Target=preload("res://kitchen_station_interactable_s4.gd")
var h:HouseA15Builder
var actor:EstatePlayer
var anchors:Dictionary
var targets:Dictionary={}
var results:Array=[]
func _ready()->void:
 h=Builder.new();h.position=Vector3(-70.5,.04,-90.);add_child(h);h.build();anchors=AnchorMap.new().build(h)
 for d in h.doors.values():assert(d.restore({"version":1,"open":true,"direction":d.fixed_swing if d.fixed_swing!=0. else 1.}))
 for id in anchors:
  var r:Dictionary=anchors[id];var n:=Target.new();n.name=id;h.add_child(n);n.position=r.point;n.configure(id,id,r.size,func(_i):pass);targets[id]=n
 actor=EstatePlayer.new();actor.interaction_enabled=true;actor.position=h.to_global(h.at(3.35,8.35,h.floor_y+.035));add_child(actor);call_deferred("run")
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func can_stand(p:Vector3)->bool:
 var shape:=CapsuleShape3D.new();shape.radius=.30;shape.height=1.80;var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.90);q.collision_mask=1;q.exclude=[actor.get_rid()];return actor.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func run()->void:
 await frames(8)
 for id in anchors:
  var r:Dictionary=anchors[id];var a:Vector2=r.approach_plan;var pos:=h.to_global(h.at(a.x,a.y,h.floor_y+.035));var clear:bool=can_stand(pos)
  if not clear:push_error("Actual standing approach collision "+str(id)+" "+str(a));get_tree().quit(3);return
  actor.global_position=pos;actor.velocity=Vector3.ZERO;await frames(3);var target:Node3D=targets[id];var d:=target.global_position-actor.head.global_position;actor.set_orientation(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()));await frames(8)
  var inside:bool=false;for rect in r.room_rects:
   if Rect2(float(rect[0]),float(rect[1]),float(rect[2]),float(rect[3])).has_point(a):inside=true
  if actor.focused_interactable!=target or not inside:push_error("Actual source station ray failed "+str(id)+" focused "+str(actor.focused_interactable)+" in-room "+str(inside));get_tree().quit(4);return
  results.append({"id":id,"source_id":r.source_id,"room":r.room,"room_rects":r.room_rects,"actual_source_aabb":str(r.actual_source_bounds),"actual_source_transform":str(r.actual_source_transform),"actual_ray_point_house_local":str(r.point),"target_size":str(r.size),"actual_approach_plan":str(a),"point_inside_reach":true,"actual_player_focus":true,"stand_capsule_clear":clear});print("A100_ACTUAL_SOURCE_RAY ",id)
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/house-interior-redesign");var f:=FileAccess.open(out.path_join("actual-r51-station-anchors.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_source_anchors":results,"actual_physics_rays":true,"no_duplicate_runtime":true},"\t"));f.close();print("A100_R51_ACTUAL_SOURCE_ANCHOR_RAYS_PASS ",results.size());get_tree().quit(0)
