extends FarmTractorA41
class_name PrivateBikeA51
# Source fork steering, measured wheel radii and wheelbase, bounded kinematic
# balance lean v²/Rg. Motorcycles brake on S, never powered reverse.
const SPECS={
 "race-sport-bike":{"wheelbase":1.40,"front_r":.30,"rear_r":.32,"hip":Vector3(0,.92,-.16),"feet":Vector3(.20,.34,-.29),"grip":Vector3(.31,.14,-.055),"torso":.38,"max":12.,"audio":"sport"},
 "jump-dirt-bike":{"wheelbase":1.48,"front_r":.348,"rear_r":.335,"hip":Vector3(0,1.085,-.09),"feet":Vector3(.22,.435,-.16),"grip":Vector3(.36,.345,.012),"torso":.09,"max":8.,"audio":"trail"},
 "grand-touring-bike":{"wheelbase":1.60,"front_r":.31,"rear_r":.32,"hip":Vector3(0,.97,-.24),"feet":Vector3(.27,.29,.04),"grip":Vector3(.35,.38,-.15),"torso":.19,"max":10.,"audio":"touring"},
 "modern-commuter":{"wheelbase":1.33,"front_r":.228,"rear_r":.228,"hip":Vector3(0,.88,-.20),"feet":Vector3(.15,.33,.06),"grip":Vector3(.31,.545,-.038),"torso":.13,"max":6.5,"audio":"scooter"}}
var vehicle_id:String
var old_holder:Node3D
var dimensions:Vector3
var spec:Dictionary
var fork:Node3D
var fork_base:Quaternion
var visual_lean:Node3D
var front_wheel:Node3D
var rear_wheel:Node3D
var front_base:Quaternion
var rear_base:Quaternion
var front_spin:float=0.
var rear_spin:float=0.
var lean_angle:float=0.
var max_lean_angle:float=0.
var rider_shape:CollisionShape3D
var remount_lock:float=0.
var input_latch:Dictionary={"vehicle_engine":false,"vehicle_view":false,"interact":false}
func configure(id:String,old:Node3D,size:Vector3)->void:
 vehicle_id=id;old_holder=old;dimensions=size;spec=SPECS[id];transform=old.transform
func _ready()->void:
 add_to_group("estate_vehicle");collision_layer=1;collision_mask=1;floor_snap_length=.28;floor_max_angle=.72
 visual_lean=Node3D.new();visual_lean.name="ActualBikeLeanPivot";add_child(visual_lean)
 var old_bodies:Array=[]
 for child in old_holder.get_children():
  if child is StaticBody3D:old_bodies.append(child)
  elif child is Node3D:model=child
 assert(model and old_bodies.size()==1);model.reparent(visual_lean,true)
 for body in old_bodies:
  body.collision_layer=0
  for c in body.get_children():
   if c is CollisionShape3D:var sh:=CollisionShape3D.new();sh.shape=c.shape.duplicate();sh.transform=c.transform;add_child(sh)
  body.queue_free()
 old_holder.queue_free()
 fork=model.find_child("Fork",true,false) as Node3D;front_wheel=model.find_child("Wheel_Front",true,false) as Node3D;rear_wheel=model.find_child("Wheel_Rear",true,false) as Node3D;assert(fork and front_wheel and rear_wheel)
 fork_base=fork.quaternion;front_base=front_wheel.quaternion;rear_base=rear_wheel.quaternion
 var hip:Vector3=model.transform*Vector3(spec.hip);seat_target=BikeA51Mount.new();seat_target.vehicle=self;seat_target.position=Vector3(dimensions.x*.49,0,hip.z);add_child(seat_target);add_collision_exception_with(seat_target.body)
 first=Camera3D.new();first.fov=88.;first.near=.045;first.far=300.;first.cull_mask=0xFFFFD;add_child(first);third=Camera3D.new();third.fov=68.;third.near=.055;third.far=250.;add_child(third)
 var rig:=BikeA51Rider.new();rig.vehicle=self;rig.hip_target=hip;rig.grip=spec.grip;rig.torso_lean=spec.torso
 var foot:Vector3=model.transform*Vector3(spec.feet);rig.pedals.assign([foot,foot]);seated_driver=rig;visual_lean.add_child(rig)
 rider_shape=CollisionShape3D.new();var cap:=CapsuleShape3D.new();cap.radius=.25;cap.height=.80;rider_shape.shape=cap;rider_shape.position=Vector3(0,hip.y+.46,hip.z+.08);rider_shape.disabled=true;add_child(rider_shape)
 engine=AudioStreamPlayer3D.new();engine.position=Vector3(0,.45,-.32);engine.max_distance=48.;engine.unit_size=1.8;engine.volume_db=-10;add_child(engine)
 if AudioServer.get_bus_index("BikeA51QA")<0:AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,"BikeA51QA")
 engine.bus="BikeA51QA";var wav:=load("res://assets/generated/bike-a51-audio/"+str(spec.audio)+"-idle.wav") as AudioStreamWAV;assert(wav);wav=wav.duplicate() as AudioStreamWAV;wav.loop_mode=AudioStreamWAV.LOOP_FORWARD;wav.loop_begin=0;wav.loop_end=roundi(wav.get_length()*wav.mix_rate);engine.stream=wav
func mount(p:EstatePlayer)->bool:
 if remount_lock>0.:return false
 if not super.mount(p):return false
 rider_shape.set_deferred("disabled",false);seat_target.body.collision_layer=0
 for key in input_latch:input_latch[key]=Input.is_action_pressed(key)
 if is_instance_valid(p.first_view_root):p.first_view_root.hide()
 return true
func dismount()->bool:
 if not has_driver() or absf(actual_driven_speed)>.20:last_message="Brake to stop before dismount";return false
 var p:=driver
 for side in [1.,-1.]:
  var candidate:=to_global(Vector3(side*(dimensions.x*.5+.43),.48,seat_target.position.z));var ray:=PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*.5,candidate-Vector3.UP*1.8,1,[get_rid(),seat_target.body.get_rid(),p.get_rid()]);var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
  if hit.is_empty():continue
  var dest:Vector3=hit.position+Vector3.UP*.04;var cap:=CapsuleShape3D.new();cap.radius=.29;cap.height=1.79;var q:=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.transform=Transform3D(Basis.IDENTITY,dest+Vector3.UP*.92);q.collision_mask=1;q.exclude=[get_rid(),seat_target.body.get_rid(),p.get_rid()]
  if not get_world_3d().direct_space_state.intersect_shape(q,3).is_empty():continue
  engine_running=false;engine.stop();seated_driver.set_mounted(false);rider_shape.set_deferred("disabled",true);driver=null;p.global_position=dest;p.velocity=Vector3.ZERO;p.collision_layer=2;p.collision_mask=1;p.set_physics_process(true);p.set_control(true);p.set_orientation(rotation.y+PI*.5,-.06);p.set_pov(false);remount_lock=.60;seat_target.body.collision_layer=0;last_message="Dismounted";state_changed.emit();return true
 last_message="Exit space blocked";return false
func look(delta:Vector2)->void:
 if not has_driver():return
 view_yaw=wrapf(view_yaw-delta.x*.004,-PI,PI) if third_person else clampf(view_yaw-delta.x*.004,-1.05,1.05);view_pitch=clampf(view_pitch-delta.y*.003,-.38,.58)
 first.global_position=(seated_driver as BikeA51Rider).eye_world();first.rotation=Vector3(-.36+view_pitch,PI+view_yaw,lean_angle*.3)
 if third_person:
  var focus:=global_position+Vector3.UP*1.14;var desired:=to_global(Vector3(sin(view_yaw)*4.4,2.55+view_pitch*1.7,-cos(view_yaw)*4.4))
  var place:Vector3=get_parent().to_local(global_position)
  if place.x< -6. and place.z<3.55 and place.z> -3.25:desired=to_global(Vector3(.85+sin(view_yaw)*.5,2.08,2.5))
  var pos:=clear_chase(focus,desired)
  if pos.distance_to(focus)<1.8:
   for a in [-.7,.7,-1.2,1.2]:
    var y:float=view_yaw+float(a);var side:=clear_chase(focus,to_global(Vector3(sin(y)*4.4,2.55+view_pitch*1.7,-cos(y)*4.4)))
    if side.distance_to(focus)>pos.distance_to(focus):pos=side
  if pos.distance_to(desired)>.2:camera_clearance_corrections+=1
  third.global_position=pos;third.look_at(focus)
func _physics_process(dt:float)->void:
 if not fork or not seat_target:return
 if not has_driver():
  remount_lock=maxf(0.,remount_lock-dt);seat_target.body.collision_layer=1 if remount_lock<=0. else 0
 var throttle:float=0.;var brake:float=0.;var target_steer:float=0.
 if has_driver():
  control_delay=maxf(0.,control_delay-dt)
  for key in input_latch:
   var held:bool=Input.is_action_pressed(key);var rising:bool=held and not input_latch[key];input_latch[key]=held
   if rising and control_delay<=0.:
    match key:
     "vehicle_engine":ignition()
     "vehicle_view":set_view(not third_person)
     "interact":dismount()
  if engine_running and has_driver():throttle=Input.get_action_strength("forward");brake=Input.get_action_strength("back");target_steer=Input.get_axis("left","right")*lerpf(.48,.28,clampf(speed/5.5,0.,1.))
 steer=move_toward(steer,target_steer,dt*2.15);fork.quaternion=fork_base*Quaternion(Vector3.UP,steer)
 var target:float=throttle*float(spec.max)*(1.-brake);speed=move_toward(speed,target,dt*(7.0 if brake>.1 else 2.8 if throttle>.1 else 3.4))
 if speed>.015:rotation.y+=speed/float(spec.wheelbase)*tan(steer)*dt
 var dir:=global_basis.z.normalized();velocity.x=dir.x*speed;velocity.z=dir.z*speed
 if is_on_floor():velocity.y=-.10
 else:velocity.y-=9.81*dt
 var start:=global_position;move_and_slide();var dist:float=(global_position-start).dot(dir);actual_driven_speed=dist/maxf(dt,.001);odometer+=absf(dist)
 for i in range(get_slide_collision_count()):
  if absf(get_slide_collision(i).get_normal().y)<.5:collisions+=1
 if speed>.12 and actual_driven_speed<speed*.55:speed=maxf(0.,actual_driven_speed)
 var front_step:float=dist/float(spec.front_r);var rear_step:float=dist/float(spec.rear_r);front_spin=fposmod(front_spin+front_step,TAU);rear_spin=fposmod(rear_spin+rear_step,TAU);wheel_total.wheel_FL+=front_step;wheel_total.wheel_RL+=rear_step;front_wheel.quaternion=front_base*Quaternion(Vector3.RIGHT,front_spin);rear_wheel.quaternion=rear_base*Quaternion(Vector3.RIGHT,rear_spin)
 var target_lean:float=-atan(actual_driven_speed*actual_driven_speed*tan(steer)/(float(spec.wheelbase)*9.81)) if absf(actual_driven_speed)>.35 else 0.;lean_angle=move_toward(lean_angle,clampf(target_lean,-.42,.42),dt*1.8);visual_lean.rotation.z=lean_angle;max_lean_angle=maxf(max_lean_angle,absf(lean_angle))
 if engine_running:engine.pitch_scale=1.+clampf(speed/float(spec.max),0.,1.)*.78
 if has_driver():driver.global_position=to_global(Vector3(0,1.25,seat_target.position.z));look(Vector2.ZERO)
