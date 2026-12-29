extends Node
## A112 source seating motion. Existing authoritative player movement used
## outside chair transition; during locked seat action this is sole manual
## source-clock owner. Source body collision stays physical; only actual chair
## coarse box and its own interaction target are excepted during seating.
const Source=preload("res://assets/avatar-source-seating-r2/farmer-stable-seating-r2-eco.glb")
const LIB="chair_source_a112"
const FOOT_ORIGIN_SHIFT=Vector3(0.,0.,.15)
var actor:EstatePlayer
var chair:AnimatableBody3D
var exception_targets:Array[PhysicsBody3D]=[]
var rig:Skeleton3D
var state:String="idle"
var front:Vector3
var ready_point:Vector3
var approach_point:Vector3
var head_original:Vector3
var prior_pitch:float
var head_follow:bool=false
var phase_elapsed:float=0.
var last_advance_tick:int=-1
var source_ticks:int=0
var duplicate_ticks:int=0
var blocked_ticks:int=0
var travel_m:float=0.
var actual_collision_count:int=0
var max_step_m:float=0.
var blocked_reason:String=""
var last_clip:String=""
signal seated_ready
signal standing_clear
signal failed(reason:String)
func install(p:EstatePlayer,c:AnimatableBody3D,targets:Array[PhysicsBody3D])->bool:
 actor=p;chair=c;exception_targets=targets;assert(actor.human_candidate and actor.human_animator and actor.human_model)
 rig=actor.human_model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;assert(rig.get_bone_count()==163)
 var temporary:=Source.instantiate() as Node3D
 var src:=temporary.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;var lib:=AnimationLibrary.new()
 for clip in ["SitDown","Seated","StandUp"]:
  var a:=src.get_animation(clip).duplicate(true) as Animation;assert(a)
  var changed:int=0
  for i in range(a.get_track_count()):
   var path:NodePath=a.track_get_path(i)
   if a.track_get_type(i)!=Animation.TYPE_POSITION_3D or path.get_subname_count()!=1 or str(path.get_subname(0))!="root":continue
   for j in range(a.track_get_key_count(i)):
    var value:Vector3=a.track_get_key_value(i,j);a.track_set_key_value(i,j,value+FOOT_ORIGIN_SHIFT)
   changed+=1
  assert(changed==1,"exact source root position track")
  a.loop_mode=Animation.LOOP_LINEAR if clip=="Seated" else Animation.LOOP_NONE
  assert(lib.add_animation(clip,a)==OK)
 temporary.free();assert(actor.human_animator.add_animation_library(LIB,lib)==OK)
 set_physics_process(false);return true
func busy()->bool:return state!="idle"
func seated()->bool:return state=="seated"
func actor_ready()->bool:return actor.is_on_floor() and actor.control_enabled and actor.human_candidate and (actor.inventory==null or actor.inventory.equipped.is_empty())
func begin(physical_front:Vector3,approach:Vector3,ready:Vector3)->bool:
 if busy() or not actor_ready() or actor.global_position.distance_to(approach)>.22:return false
 front=physical_front.normalized();approach_point=approach;ready_point=ready;head_original=actor.head.position;prior_pitch=actor.pitch;actor.set_control(false);actor.human_animator.active=true;actor.human_animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL;actor.add_collision_exception_with(chair)
 for body in exception_targets:actor.add_collision_exception_with(body)
 actor.human_model.rotation.y=0.;state="approach";phase_elapsed=0.;blocked_ticks=0;blocked_reason="";play("Walk",.16);set_physics_process(true);return true
func play(name:String,blend:float=0.)->void:
 if last_clip==name:return
 last_clip=name;actor.human_animator.speed_scale=.90/maxf(.1,actor.walk_motion_reference) if name=="Walk" else 1.;actor.human_animator.play(name,blend);actor.motion_state=name;actor.motion_transitions.append(name)
func advance_source(dt:float)->void:
 var tick:=Engine.get_physics_frames()
 if tick==last_advance_tick:duplicate_ticks+=1;return
 last_advance_tick=tick;source_ticks+=1;actor.human_animator.advance(dt);rig.force_update_all_bone_transforms()
func move_toward_point(goal:Vector3,dt:float)->bool:
 var d:=goal-actor.global_position;d.y=0.;var distance:=d.length()
 if distance<.006:actor.velocity=Vector3.ZERO;return true
 var wanted_yaw:float=atan2(-d.x,-d.z);actor.set_orientation(lerp_angle(actor.yaw,wanted_yaw,minf(1.,dt*12.)),0.)
 var speed:float=minf(.90,distance/maxf(dt,.001));actor.velocity=d.normalized()*speed;actor.velocity.y=-.15
 var before:=actor.global_position;actor.move_and_slide();var moved:=actor.global_position.distance_to(before);travel_m+=moved;max_step_m=maxf(max_step_m,moved)
 for i in range(actor.get_slide_collision_count()):
  var c:=actor.get_slide_collision(i)
  if c.get_normal().y<.55:actual_collision_count+=1
 if moved<.0005:blocked_ticks+=1
 else:blocked_ticks=0
 return false
func turn_to(direction:Vector3,dt:float)->bool:
 var angle:float=atan2(-direction.x,-direction.z);actor.set_orientation(lerp_angle(actor.yaw,angle,minf(1.,dt*9.5)),0.)
 return absf(wrapf(angle-actor.yaw,-PI,PI))<.024
func update_eye_position(dt:float)->void:
 var a:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("eye.L")).origin);var b:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("eye.R")).origin);var target:Vector3=actor.to_local((a+b)*.5)+Vector3.UP*.015
 actor.head.position=actor.head.position.lerp(target,minf(1.,dt*15.))
func request_stand()->bool:
 if state!="seated":return false
 state="stand_clip";phase_elapsed=0.;play(LIB+"/StandUp",.08);return true
func safe_clear_chair()->bool:
 var caps:=CapsuleShape3D.new();caps.radius=.30;caps.height=1.80;var q:=PhysicsShapeQueryParameters3D.new();q.shape=caps;q.transform=Transform3D(Basis.IDENTITY,actor.global_position+Vector3.UP*.90);q.collision_mask=1;q.exclude=[actor.get_rid()]
 for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,24):
  if hit.collider==chair or hit.collider in exception_targets:
   if Engine.get_physics_frames()%60==0:print("A112_CLEARANCE_COLLIDER ",hit.collider.name," world ",hit.collider.global_position," actor ",actor.global_position)
   return false
 return true
func finish()->void:
 assert(safe_clear_chair(),"Physical exit must clear actual chair before re-enable collision")
 actor.remove_collision_exception_with(chair)
 for body in exception_targets:actor.remove_collision_exception_with(body)
 actor.velocity=Vector3.ZERO;actor.head.position=head_original;actor.set_orientation(actor.yaw,prior_pitch);actor.human_model.rotation.y=0.;actor.human_animator.speed_scale=1.;actor.human_animator.play("Idle",.15);actor.motion_state="Idle";actor.human_animator.active=true;last_clip="";state="idle";set_physics_process(false);actor.set_control(true);standing_clear.emit()
 if not blocked_reason.is_empty():failed.emit(blocked_reason)
func _physics_process(dt:float)->void:
 if state=="idle":return
 phase_elapsed+=dt
 match state:
  "approach":
   if move_toward_point(ready_point,dt):state="turn";phase_elapsed=0.;play("Idle",.12)
   elif blocked_ticks>24 or phase_elapsed>3.5:blocked_reason="Actual seat approach obstructed";state="exit";phase_elapsed=0.;blocked_ticks=0;play("Walk",.12)
   advance_source(dt)
  "turn":
   if turn_to(front,dt):state="sit_clip";phase_elapsed=0.;head_follow=true;play(LIB+"/SitDown",.15)
   advance_source(dt)
  "sit_clip":
   advance_source(dt);update_eye_position(dt)
   if phase_elapsed>=1.30:state="seated";phase_elapsed=0.;play(LIB+"/Seated",.05);seated_ready.emit()
  "seated":
   advance_source(dt);update_eye_position(dt)
  "stand_clip":
   advance_source(dt);update_eye_position(dt)
   if phase_elapsed>=1.034:state="exit";phase_elapsed=0.;head_follow=false;play("Walk",.15)
  "exit":
   actor.head.position=actor.head.position.lerp(head_original,minf(1.,dt*12.))
   if move_toward_point(approach_point,dt) and safe_clear_chair():finish();return
   advance_source(dt)
func metrics()->Dictionary:
 return {"state":state,"actual_movement_m":travel_m,"actual_max_physics_movement_m":max_step_m,"actual_nonfloor_slide_collisions":actual_collision_count,"actual_source_advance_ticks":source_ticks,"duplicate_source_advance_ticks":duplicate_ticks,"actual_chair_exception_only":true,"actual_actor_world_position":str(actor.global_position),"actual_ready_position":str(ready_point),"actual_approach_position":str(approach_point),"last_blocked_reason":blocked_reason}
