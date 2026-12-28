extends Node3D
const Builder=preload("res://house_a100_interior_r4_candidate.gd")
var h:HouseA15Builder
var actor:EstatePlayer
var events:Array=[]
var travel:float=0.
var wall_checks:int=0
var data:Dictionary
func _ready()->void:
 h=Builder.new();h.position=Vector3(-70.5,.04,-90.);add_child(h);h.build()
 h.body_box(h.shell,Vector3(60,.10,60),Vector3(0,-.05,0))
 actor=EstatePlayer.new();actor.position=h.to_global(h.at(3.35,8.35,h.floor_y+.03));actor.interaction_enabled=true;add_child(actor);actor.set_pov(false)
 data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/house-interior-a100/r4-actual-engine-waypoints.json"));call_deferred("run")
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func xy()->Vector2:
 var l:=h.to_local(actor.global_position);return Vector2(l.x+7.5,l.z+9.)
func at(p:Vector2)->Vector3:return h.to_global(h.at(p.x,p.y,h.floor_y+.035))
func stand_clear(pos:Vector3)->bool:
 var caps:=CapsuleShape3D.new();caps.radius=.30;caps.height=1.80;var q:=PhysicsShapeQueryParameters3D.new();q.shape=caps;q.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.90);q.collision_mask=1;q.exclude=[actor.get_rid()];return actor.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func aim(target:Vector3)->void:
 var d:=target-actor.head.global_position;actor.set_orientation(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()));await frames(8)
func tap()->void:
 Input.action_press("interact");await frames(2);Input.action_release("interact");await frames(4)
func door_focus(d:EstateDoor)->bool:
 await aim(d.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0)));return actor.focused_interactable==d
func doorway_ray(d:EstateDoor)->bool:
 var a:=d.to_global(Vector3(0,1.15,-.30));var b:=d.to_global(Vector3(0,1.15,.30));var q:=PhysicsRayQueryParameters3D.create(a,b,1,[actor.get_rid()]);return actor.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func open_actual(row:Dictionary)->bool:
 var d:EstateDoor=h.doors[row.id];assert(not d.opened and not d.moving);var ready:bool=false
 for x in row.approaches:
  var p:=Vector2(float(x[0]),float(x[1]));var world:=at(p);if not stand_clear(world):continue
  actor.global_position=world;actor.velocity=Vector3.ZERO;await frames(3)
  var local:=d.to_local(actor.global_position);var planned_sign:float=d.fixed_swing if d.fixed_swing!=0. else (1. if local.z>=0. else -1.);var side:float=-local.z*planned_sign
  var safe:bool=d.safe(actor.global_position) if row.style=="pocket-slide" else not (side>-.10 and side<EstateDoor.WIDTH+.42 and absf(local.x)<EstateDoor.WIDTH*.6)
  if not safe:continue
  if await door_focus(d):ready=true;break
 if not ready:push_error("No actual clear approach/correct ray for "+str(row.id));return false
 var closed_blocked:bool=not doorway_ray(d);assert(closed_blocked,"closed door collision "+str(row.id));var old:=d.panel.position;await tap();await frames(62)
 if not d.opened or d.moving or not doorway_ray(d):push_error("Actual open door blocked "+str(row.id)+" moving "+str(d.moving));return false
 var moved:float=d.panel.position.distance_to(old);events.append({"door_real_E":row.id,"style":row.style,"clear_approach":str(xy()),"closed_collision":closed_blocked,"opened_aperture_clear":true,"panel_translation_m":moved,"actor_swing_clear":true})
 if row.style=="pocket-slide":
  assert(moved>.89)
  # Closing uses the actual exposed jamb ray, not concealed panel or direct method.
  var focus:bool=false
  for side in [-1.,1.]:
   await aim(d.to_global(Vector3(side*.495,1.15,0)));if actor.focused_interactable==d:focus=true;break
  if not focus:push_error("Pocket jamb close ray not accessible");return false
  await tap();await frames(62);assert(not d.opened and not d.moving and not doorway_ray(d) and d.panel.position.distance_to(old)<.001,"physical pocket close")
  assert(await door_focus(d));await tap();await frames(62);assert(d.opened and not d.moving and doorway_ray(d));events.append({"actual_pocket_open_close_reopen":true,"translation_m":moved,"save_state":d.state()})
 return true
func intersects_wall(w:Dictionary,a:float,b:float)->bool:
 if b-a<.18:return true
 var middle:float=(a+b)*.5;var x:float=middle if w.axis=="x" else float(w.fixed);var z:float=float(w.fixed) if w.axis=="x" else middle;var n:=Vector3.BACK if w.axis=="x" else Vector3.RIGHT;var center:=h.to_global(h.at(x,z,h.floor_y+1.35));var q:=PhysicsRayQueryParameters3D.create(center-n*.24,center+n*.24,1,[actor.get_rid()]);var hit:=actor.get_world_3d().direct_space_state.intersect_ray(q);wall_checks+=1;return not hit.is_empty()
func validate_walls()->bool:
 for w in h.plan.walls:
  if w.external:continue
  var cursor:float=w.start
  for o in w.openings:
   if not intersects_wall(w,cursor,float(o.start)):push_error("actual wall gap "+str(w.id));return false
   cursor=float(o.end)
  if not intersects_wall(w,cursor,float(w.end)):push_error("actual wall gap "+str(w.id));return false
 return true
func go(target:Vector2)->bool:
 var initial:=xy();var i:int=0;var previous:=xy()
 while xy().distance_to(target)>.075 and i<400:
  var d:=target-xy();actor.set_orientation(atan2(-d.x,-d.y),0.);Input.action_press("forward");await get_tree().physics_frame;travel+=xy().distance_to(previous);previous=xy();i+=1
 Input.action_release("forward");actor.velocity.x=0.;actor.velocity.z=0.;await frames(2)
 if xy().distance_to(target)>.12:
  push_error("Actual route blocked at "+str(xy())+" target "+str(target)+" from "+str(initial));return false
 return true
func run()->void:
 await frames(8);assert(validate_walls())
 for row in data.doors:
  if not await open_actual(row):get_tree().quit(3);return
 print("A100_ACTUAL_PHYSICAL_DOORS_OPEN_PASS ",events.size()," walls ",wall_checks)
 var start:Vector2=Vector2(float(data.routes[0].target[0]),float(data.routes[0].target[1]));actor.global_position=at(start);actor.velocity=Vector3.ZERO;await frames(3)
 # Real walk around newly composed lounge: sofa side, chair east access,
 # clear north gallery before the media wall, and back to entry.
 for goal in [Vector2(3.38,7.55),Vector2(3.85,7.05),Vector2(3.85,6.05),Vector2(3.85,5.30),Vector2(2.30,5.55),Vector2(3.85,5.30),Vector2(4.20,6.40),Vector2(4.50,7.70),start]:
  if not await go(goal):get_tree().quit(7);return
 events.append({"actual_r4_lounge_approach_loop":true,"travel_m":travel})
 for r in data.routes:
  for wp in r.waypoints:
   if not await go(Vector2(float(wp[0]),float(wp[1]))):get_tree().quit(4);return
  var loc:=xy();var inside:bool=false;for room in h.plan.rooms:
   if room.id==r.room:
    for rect in room.rects:
     if Rect2(float(rect[0]),float(rect[1]),float(rect[2]),float(rect[3])).has_point(loc):inside=true
  assert(inside,"actual room reach "+str(r.name));events.append({"continuous_actual_room_walk":r.name,"room":r.room,"player_position":str(loc),"travel_m":travel})
 print("A100_ACTUAL_ALL_ROOMS_WALKED_PASS ",data.routes.size()," travel ",travel)
 if not await go(Vector2(14.35,17.53)):get_tree().quit(5);return
 var y:float=h.to_local(actor.global_position).y;assert(y>2.9,"actual inclined stair collision ascent "+str(y));if not await go(Vector2(12.75,17.53)):get_tree().quit(5);return
 assert(h.to_local(actor.global_position).y>2.9);events.append({"actual_roof_stair_ascent":true,"roof_height_m":h.to_local(actor.global_position).y,"continuous_route_travel_m":travel})
 assert(h.get("roof_furniture").size()==7 and h.get("operation_facings").size()==3)
 for point in [Vector2(12.75,15.9),Vector2(12.75,13.0),Vector2(12.75,10.55),Vector2(12.75,15.9),Vector2(12.75,17.53)]:
  if not await go(point):get_tree().quit(6);return
  assert(h.to_local(actor.global_position).y>2.9)
 events.append({"actual_roof_lounge_east_egress":true,"roof_furniture":h.get("roof_furniture"),"operation_facings":h.get("operation_facings")})
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/house-interior-redesign");var f:=FileAccess.open(out.path_join("actual-r4-route.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_source_builder":"A100-R4","actual_player_input":true,"staged_doors_before_continuous_route":true,"solid_wall_ray_checks":wall_checks,"actual_doors":12,"actual_room_route_targets":data.routes.size(),"travel_m":travel,"events":events},"\t"));f.close();print("A100_R4_ACTUAL_ROUTE_PASS ",events.size()," actual travel ",travel);get_tree().quit(0)
