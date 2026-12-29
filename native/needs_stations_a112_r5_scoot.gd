extends "res://needs_stations_a101_water_ui.gd"
## Isolated A112 physical dining chair and sit state. Same canonical
## main_table station, shared ledger/clock/meal bridge. No new goods/tank.
const SeatingMotionA112=preload("res://seating_motion_a112_r5_scoot.gd")
const CHAIR_ID="dining-seat-0"
const PULL_M:float=.70
const PULL_SECONDS:float=.80
var chair:AnimatableBody3D
var chair_shape:CollisionShape3D
var original_transform:Transform3D
var chair_initial_center:Vector3
var chair_forward:Vector3
var chair_side:Vector3
var chair_half_extents:Vector3
var motion:SeatingMotionA112
var pull_target
var sit_target
var meal_ray_target
var pulled:bool=false
var pull_active:bool=false
var pull_from:Vector3
var pull_to:Vector3
var pull_elapsed:float=0.
var pull_max_physics_step:float=0.
var pull_actual_distance:float=0.
var pull_actual_moves:int=0
var last_seat_error:String=""
var prior_seat_mouse:int
var seat_proof:Dictionary={}
func install(h:HouseA15Builder,p:EstatePlayer,b:RefCounted)->Dictionary:
 var proof:Dictionary=super.install(h,p,b)
 chair=h.get_meta("seating_source_body",null) as AnimatableBody3D
 assert(is_instance_valid(chair),"actual chair ownership must be prepared before static batching")
 chair_shape=chair.get_meta("actual_chair_collision_shape") as CollisionShape3D;assert(is_instance_valid(chair_shape) and chair_shape.shape is BoxShape3D)
 original_transform=chair.get_meta("actual_chair_original_transform") as Transform3D
 var anchor:Dictionary=h.call("anchor_a100",CHAIR_ID);var bounds:AABB=anchor.aabb;chair_initial_center=h.to_global(bounds.get_center());chair_half_extents=bounds.size*.5;chair_forward=(h.global_transform.basis*(anchor.basis as Basis).z).normalized();chair_forward.y=0.;chair_forward=chair_forward.normalized();chair_side=Vector3.UP.cross(chair_forward).normalized()
 pull_target=Target.new();pull_target.name="ActualChairMoveA112";add_child(pull_target);pull_target.setup("chair_move","Pull dining chair",Vector3(.045,.18,.18),Callable(self,"offer_chair_move"))
 sit_target=Target.new();sit_target.name="ActualChairSeatA112";add_child(sit_target);sit_target.setup("chair_sit","Sit at dining chair",Vector3(.20,.14,.045),Callable(self,"offer_chair_sit"))
 meal_ray_target=Target.new();meal_ray_target.name="ActualSeatedDiningTableReachA112";add_child(meal_ray_target);meal_ray_target.setup("seated_table","Dining table",Vector3(.20,.08,.045),Callable(self,"deny_seated_table_direct"))
 var table:Dictionary=h.call("anchor_a100","dining-table");var table_b:AABB=table.aabb;var edge:Vector3=Vector3(bounds.get_center().x,table_b.end.y+.045,table_b.position.z-.035);meal_ray_target.global_position=h.to_global(edge)
 # Ray-only for seated meal reach; unoccupied target disabled so regular
 # table interaction remains exactly original A101.
 meal_ray_target.target_body.collision_layer=0
 motion=SeatingMotionA112.new();motion.name="ActualSourceSeatingMotion";add_child(motion);var exceptions:Array[PhysicsBody3D]=[sit_target.target_body,pull_target.target_body];assert(motion.install(actor,chair,exceptions));motion.configure_scoot(func(destination:Vector3):return chair_sweep_clear(destination,true),on_pair_moved);motion.seated_ready.connect(on_seated_ready);motion.scoot_ready.connect(open_seated_panel);motion.scoot_rejected.connect(on_scoot_rejected);motion.standing_clear.connect(on_standing_clear);motion.failed.connect(func(reason:String):last_seat_error=reason)
 update_chair_targets();set_physics_process(false);proof["seat_extra_thin_ray_targets"]=3;proof["actual_seating_source_owner"]=chair.get_path();proof["canonical_stock_owner_unchanged"]=true;seat_proof=proof.duplicate(true);return proof
func deny_seated_table_direct(_id:String)->bool:return false
func current_chair_center()->Vector3:return chair_initial_center+(chair.global_position-original_transform.origin)
func floor_y_world()->float:return house.to_global(Vector3(0.,house.floor_y,0.)).y
func approach_world()->Vector3:
 var p:=current_chair_center()+chair_forward*(chair_half_extents.z+.30+.08);p.y=floor_y_world()+.020;return p
func ready_world()->Vector3:
 var p:=current_chair_center()+chair_forward*.15;p.y=floor_y_world()+.020;return p
func update_chair_targets()->void:
 var center:=current_chair_center();var west:=center-chair_side*(chair_half_extents.x+.036);west.y=floor_y_world()+.60;pull_target.global_position=west;pull_target.caption="Push dining chair back" if pulled else "Pull dining chair"
 var front:=center+chair_forward*(chair_half_extents.z+.036);front.y=floor_y_world()+.47;sit_target.global_position=front;sit_target.target_body.collision_layer=1 if pulled and not pull_active else 0
func target_ray(target:Variant,max_range:float=1.65)->bool:
 if not is_instance_valid(actor) or not is_instance_valid(target) or not room_contains("living"):return false
 var dst:Vector3=target.global_position-actor.global_position;if Vector2(dst.x,dst.z).length()>max_range:return false
 var q:=PhysicsRayQueryParameters3D.create(actor.head.global_position,target.global_position,1,[actor.get_rid()]);q.collide_with_areas=false;var hit:Dictionary=actor.get_world_3d().direct_space_state.intersect_ray(q)
 return not hit.is_empty() and hit.get("collider")==target.target_body
func chair_sweep_clear(destination:Vector3,paired:bool=false)->bool:
 var total:=chair.global_position.distance_to(destination);var steps:=maxi(1,ceili(total/.035));var start:=chair.global_position;var q:=PhysicsShapeQueryParameters3D.new();q.shape=chair_shape.shape;q.collision_mask=3;q.margin=.001;q.exclude=[chair.get_rid(),pull_target.target_body.get_rid(),sit_target.target_body.get_rid(),meal_ray_target.target_body.get_rid()]
 if paired:
  var exclusions:Array[RID]=q.exclude;exclusions.append(actor.get_rid());q.exclude=exclusions
 for i in range(1,steps+1):
  var d:Vector3=start.lerp(destination,float(i)/float(steps))-start;var shape_transform:=chair_shape.global_transform;shape_transform.origin+=d;q.transform=shape_transform
  var hits:=actor.get_world_3d().direct_space_state.intersect_shape(q,1)
  if not hits.is_empty():
   if paired:print("A112R5_PAIR_SHAPE_BLOCK ",hits[0].collider.name," delta ",str(d))
   return false
 return true
func offer_chair_move(_id:String)->bool:
 if not active_station.is_empty() or pull_active or motion.busy() or not actor.is_on_floor() or not bridge.is_synced() or bridge.clock.paused or not target_ray(pull_target):return false
 if actor.inventory!=null and not actor.inventory.equipped.is_empty():return false
 var destination:=original_transform.origin if pulled else original_transform.origin-chair_forward*PULL_M
 if not chair_sweep_clear(destination):last_seat_error="Actual chair path obstructed. Move aside.";return false
 prior_seat_mouse=Input.mouse_mode;active_station="main_table";actor.set_control(false);modal_opened.emit();release_world_actions();pull_from=chair.global_position;pull_to=destination;pull_elapsed=0.;pull_active=true;sit_target.target_body.collision_layer=0;set_physics_process(true);return true
func _physics_process(dt:float)->void:
 if not pull_active:return
 pull_elapsed=minf(PULL_SECONDS,pull_elapsed+dt);var dst:Vector3=pull_from.lerp(pull_to,smoothstep(0.,PULL_SECONDS,pull_elapsed))
 if not chair_sweep_clear(dst):last_seat_error="Actual chair motion obstructed";pulled=chair.global_position.distance_to(original_transform.origin)>.002;pull_active=false;active_station="";actor.set_control(true);Input.mouse_mode=prior_seat_mouse;modal_closed.emit();update_chair_targets();set_physics_process(false);return
 var delta:float=chair.global_position.distance_to(dst);chair.global_position=dst;pull_actual_distance+=delta;pull_max_physics_step=maxf(pull_max_physics_step,delta);pull_actual_moves+=1;update_chair_targets()
 if pull_elapsed>=PULL_SECONDS:
  pulled=chair.global_position.distance_to(original_transform.origin)>.1;pull_active=false;active_station="";actor.set_control(true);Input.mouse_mode=prior_seat_mouse;update_chair_targets();modal_closed.emit();release_world_actions();set_physics_process(false)
func offer_chair_sit(_id:String)->bool:
 if not pulled or pull_active or not active_station.is_empty() or motion.busy() or not actor.is_on_floor() or not bridge.is_synced() or bridge.clock.paused or not target_ray(sit_target):return false
 if actor.inventory!=null and not actor.inventory.equipped.is_empty():return false
 var ap:=approach_world();var ready:=ready_world();var dist:=Vector2(actor.global_position.x-ap.x,actor.global_position.z-ap.z).length();if dist>.18:last_seat_error="Stand in front of the pulled chair";return false
 prior_seat_mouse=Input.mouse_mode;active_station="main_table";release_world_actions()
 if not motion.begin(chair_forward,ap,ready):active_station="";return false
 modal_opened.emit();return true
func on_pair_moved(delta:float)->void:
 pull_actual_distance+=delta;pull_max_physics_step=maxf(pull_max_physics_step,delta);pull_actual_moves+=1;update_chair_targets()
func on_seated_ready()->void:
 var table:Dictionary=house.call("anchor_a100","dining-table");var b:AABB=table.aabb
 var edge:=house.to_global(Vector3(b.get_center().x,b.end.y,b.position.z))
 var gap:float=(edge-actor.global_position).dot(chair_forward)
 var requested:=minf(.45,gap-.39)
 if requested<.20 or not motion.start_scoot(requested):
  last_seat_error="Actual table approach cannot be reached safely";motion.request_stand()
func on_scoot_rejected(reason:String)->void:
 last_seat_error=reason
 if motion.scoot_offset>.02:
  if not motion.scoot_back and motion.request_stand():return
  layer.show();panel.show();feedback.text="Chair movement obstructed. Clear the way.";refresh_actions();return
 motion.request_stand()
func open_seated_panel()->void:
 meal_ray_target.target_body.collision_layer=1
 if not actual_reach("main_table"):
  last_seat_error="Actual seated table reach blocked";motion.request_stand();return
 title.text="Dining table (seated)";feedback.text="";layer.show();panel.show();refresh_actions();layout_ui();close_button.text="Stand up"
func on_standing_clear()->void:
 meal_ray_target.target_body.collision_layer=0;layer.hide();active_station="";close_button.text="Close";Input.mouse_mode=prior_seat_mouse;release_world_actions();modal_closed.emit()
func close_station()->void:
 if motion.busy():
  if motion.seated() and not action_active():
   if motion.request_stand():layer.hide()
   else:feedback.text="Clear the chair path before standing"
   return
  return
 if pull_active:return
 super.close_station()
func actual_reach(id:String)->bool:
 if id=="main_table" and is_instance_valid(motion) and motion.busy():return motion.seated() and pulled and motion.scoot_offset>.20 and target_ray(meal_ray_target,.68)
 return super.actual_reach(id)
func refresh_actions()->void:
 super.refresh_actions()
 if is_instance_valid(motion) and motion.seated():close_button.text="Stand up"
func seating_blocks_save()->bool:return pull_active or pulled or chair.global_position.distance_to(original_transform.origin)>.002 or motion.busy()
func actual_seating_metrics()->Dictionary:
 return {"actual_chair_pulled":pulled,"actual_chair_offset_m":chair.global_position.distance_to(original_transform.origin),"actual_chair_max_physics_step_m":pull_max_physics_step,"actual_chair_move_ticks":pull_actual_moves,"actual_chair_total_travel_m":pull_actual_distance,"actual_source_visual_and_collision_same_dynamic_body":true,"actual_source_chair_motion":motion.metrics(),"actual_seated_canonical_meal_zone":"meal-reserve","last_seat_error":last_seat_error,"candidate_blocks_save_until_chair_restored":seating_blocks_save()}
