extends CharacterBody3D
class_name FarmTractorA18
## Actual kinematic bicycle-style tractor controller. Meter-scale wheelbase,
## bounded acceleration/steering, real collision and displacement-driven wheels.
## NOT a certified vehicle dynamics or suspension simulator.
const WHEELBASE:=2.40
const MAX_FWD:=5.5
const MAX_REV:=2.3
const STEER_LIMIT:=.49
var driver:EstatePlayer
var model:Node3D
var steering_wheel:Node3D
var steering_wheel_angle:float=0.0
var seated_driver:TractorA18SeatedDriver
var seat_target:TractorA18Mount
var wheels:Dictionary={}
var wheel_spins:Dictionary={"wheel_FL":0.0,"wheel_FR":0.0,"wheel_RL":0.0,"wheel_RR":0.0}
var wheel_total:Dictionary={"wheel_FL":0.0,"wheel_FR":0.0,"wheel_RL":0.0,"wheel_RR":0.0}
var engine:AudioStreamPlayer3D
var first:Camera3D
var third:Camera3D
var engine_running:bool=false
var speed:float=0.0
var steer:float=0.0
var third_person:bool=true
var view_yaw:float=0.0
var view_pitch:float=0.0
var control_delay:float=0.0
var odometer:float=0.0
var collisions:int=0
var actual_driven_speed:float=0.0
var last_message:String=""
signal state_changed
func _ready()->void:
 add_to_group("estate_vehicle");collision_layer=1;collision_mask=1
 var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(2.36,2.97,4.30);cs.shape=sh;cs.position=Vector3(0,1.51,.10);add_child(cs)
 var ps:=load("res://assets/generated/tractor-a18/farm-tractor-steering.glb") as PackedScene;assert(ps!=null);model=ps.instantiate() as Node3D;add_child(model)
 for mi in model.find_children("*","MeshInstance3D",true,false):
  for i in range(mi.mesh.get_surface_count()):
   var m:=mi.mesh.surface_get_material(i) as StandardMaterial3D
   if m!=null and (m.resource_name=="glass" or "cab_glass" in str(mi.name).to_lower()):
    var glass:=m.duplicate() as StandardMaterial3D;glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.albedo_color=Color(.57,.71,.68,.26);glass.roughness=.12;glass.cull_mode=BaseMaterial3D.CULL_DISABLED;mi.set_surface_override_material(i,glass);mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 steering_wheel=model.find_child("CabSteeringPivot",true,false) as Node3D
 if steering_wheel==null:push_error("Native steering pivot missing");set_physics_process(false);get_tree().quit(1);return
 for n in wheel_spins:
  wheels[n]=model.find_child(n,true,false) as Node3D;assert(wheels[n]!=null,"source moving wheel missing "+n)
 seat_target=TractorA18Mount.new();seat_target.vehicle=self;seat_target.position=Vector3(-1.40,0,-.45);add_child(seat_target);add_collision_exception_with(seat_target.body)
 first=Camera3D.new();first.position=Vector3(0,2.26,-.54);first.rotation=Vector3(-.15,PI,0);first.fov=76;first.near=.035;first.far=150;first.cull_mask=1;add_child(first)
 third=Camera3D.new();third.position=Vector3(0,4.2,-6.8);third.fov=67;third.near=.07;third.far=200;add_child(third);third.look_at(global_position+Vector3(0,1.65,0))
 seated_driver=TractorA18SeatedDriver.new();seated_driver.vehicle=self;add_child(seated_driver)
 engine=AudioStreamPlayer3D.new();engine.position=Vector3(0,1.08,1.20);engine.max_distance=65;engine.unit_size=2.3;engine.volume_db=-13;engine.bus="TractorQA" if AudioServer.get_bus_index("TractorQA")>=0 else "Master";add_child(engine)
 var wav:=load("res://assets/generated/workshop-a17/audio/tractor-idle.wav") as AudioStreamWAV
 if wav:wav=wav.duplicate() as AudioStreamWAV;wav.loop_mode=AudioStreamWAV.LOOP_FORWARD;wav.loop_begin=0;wav.loop_end=roundi(wav.get_length()*wav.mix_rate);engine.stream=wav
 for a in [["vehicle_engine",KEY_F],["vehicle_view",KEY_V]]:
  if not InputMap.has_action(a[0]):
   var k:=InputEventKey.new();k.physical_keycode=a[1];InputMap.add_action(a[0]);InputMap.action_add_event(a[0],k)
func has_driver()->bool:return is_instance_valid(driver)
func mount(p:EstatePlayer)->bool:
 if has_driver() or absf(speed)>.20:return false
 driver=p;driver.set_control(false);driver.set_physics_process(false);driver.collision_layer=0;driver.collision_mask=0;driver.avatar.hide();driver.global_position=global_position+Vector3.UP*1.6
 seated_driver.set_mounted(true);control_delay=.40;last_message="F ignition / E exit";set_view(true);state_changed.emit();return true
func set_view(value:bool)->void:
 third_person=value;view_yaw=0;view_pitch=0;look(Vector2.ZERO)
 if has_driver():
  if third_person:third.make_current()
  else:first.make_current()
 state_changed.emit()
func look(delta:Vector2)->void:
 if not has_driver():return
 view_yaw=wrapf(view_yaw-delta.x*.004,-PI,PI) if third_person else clampf(view_yaw-delta.x*.004,-1.25,1.25)
 view_pitch=clampf(view_pitch-delta.y*.003,-.45,.70)
 first.rotation=Vector3(-.15+view_pitch,PI+view_yaw,0)
 third.position=Vector3(sin(view_yaw)*6.8,4.2+view_pitch*2.4,-cos(view_yaw)*6.8);third.look_at(global_position+Vector3.UP*1.65)
func _unhandled_input(event:InputEvent)->void:
 if not has_driver():return
 if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:look(event.relative)
 elif event is InputEventScreenDrag and event.position.y<get_viewport().get_visible_rect().size.y*.65:look(event.relative)
func ignition()->void:
 if not has_driver():return
 engine_running=not engine_running
 if engine_running:
  if engine.stream!=null:engine.play()
  last_message="Engine running"
 else:engine.stop();last_message="Engine off"
 state_changed.emit()
func dismount()->bool:
 if not has_driver() or absf(speed)>.22:last_message="Stop before exiting";return false
 var p:=driver
 for side in [-1.0,1.0]:
  var local:=Vector3(side*2.05,.4,-.45);var candidate:=to_global(local)
  var ray:=PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*.5,candidate-Vector3.UP*2.0,1,[get_rid(),seat_target.body.get_rid(),p.get_rid()]);var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
  if hit.is_empty():continue
  var dest:Vector3=hit.position+Vector3.UP*.04;var capsule:=CapsuleShape3D.new();capsule.radius=.30;capsule.height=1.80;var q:=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.transform=Transform3D(Basis.IDENTITY,dest+Vector3.UP*.90);q.collision_mask=1;q.exclude=[get_rid(),seat_target.body.get_rid(),p.get_rid()]
  if not get_world_3d().direct_space_state.intersect_shape(q,4).is_empty():continue
  engine_running=false;engine.stop();seated_driver.set_mounted(false);driver=null;p.global_position=dest;p.velocity=Vector3.ZERO;p.collision_layer=2;p.collision_mask=1;p.set_physics_process(true);p.set_control(true);p.set_orientation(rotation.y+PI,-.05);p.set_pov(false);last_message="Exited tractor";state_changed.emit();return true
 last_message="Exit path blocked";return false
func _physics_process(delta:float)->void:
 var throttle:=0.0;var target_steer:=0.0
 if has_driver():
  control_delay=maxf(0,control_delay-delta)
  if control_delay<=0:
   if Input.is_action_just_pressed("vehicle_engine"):ignition()
   if Input.is_action_just_pressed("vehicle_view"):set_view(not third_person)
   if Input.is_action_just_pressed("interact"):dismount()
  if engine_running:
   throttle=Input.get_axis("back","forward");target_steer=Input.get_axis("left","right")*STEER_LIMIT
 steer=move_toward(steer,target_steer,delta*1.6)
 steering_wheel_angle=steer*1.70;steering_wheel.quaternion=Quaternion(TractorA18SeatedDriver.WHEEL_AXIS,steering_wheel_angle)
 var target:float=throttle*(MAX_FWD if throttle>=0 else MAX_REV) if engine_running else 0.0
 speed=move_toward(speed,target,delta*(1.70 if throttle!=0 else 3.25))
 if absf(speed)>.015:rotation.y+=speed/WHEELBASE*tan(steer)*delta
 var dir:Vector3=global_transform.basis.z.normalized();velocity.x=dir.x*speed;velocity.z=dir.z*speed
 if is_on_floor():velocity.y=-.12
 else:velocity.y-=9.81*delta
 var start:=global_position;move_and_slide();var dist:=global_position-start;var actual:float=dist.dot(dir);actual_driven_speed=actual/maxf(delta,.001);odometer+=absf(actual)
 for i in range(get_slide_collision_count()):
  if absf(get_slide_collision(i).get_normal().y)<.5:collisions+=1
 if absf(speed)>.12 and absf(actual_driven_speed)<absf(speed)*.55:speed=actual_driven_speed
 for n in wheels:
  var front:bool=str(n).substr(6,1)=="F";var radius:float=.562 if front else .81
  var change:=actual/radius;wheel_spins[n]=fposmod(float(wheel_spins[n])+change,TAU);wheel_total[n]+=change;var w:=wheels[n] as Node3D
  w.basis=Basis(Vector3.UP,steer if front else 0.0)*Basis(Vector3.RIGHT,float(wheel_spins[n]))
 if engine_running:engine.pitch_scale=1.0+clampf(absf(actual_driven_speed)/MAX_FWD,0,1)*.42
 if has_driver():driver.global_position=to_global(Vector3(0,1.55,-.42))
func state()->Dictionary:return {"version":1,"position":[global_position.x,global_position.y,global_position.z],"yaw":rotation.y,"engine_running":engine_running,"odometer":odometer,"speed":actual_driven_speed,"mounted":has_driver(),"steering_wheel_angle":steering_wheel_angle,"driver_contact":seated_driver.contacts.duplicate(true) if has_driver() else {}}

func save_parked(path:String)->bool:
 if absf(actual_driven_speed)>.15:return false
 var data:Dictionary={"version":1,"position":[global_position.x,global_position.y,global_position.z],"yaw":rotation.y,"odometer":odometer}
 var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if f==null:return false
 f.store_string(JSON.stringify(data));f.flush();f.close();return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK
func restore_parked(data:Dictionary)->bool:
 if has_driver() or data.get("version")!=1 or not data.get("position") is Array or data.position.size()!=3:return false
 for a in data.position:
  if typeof(a) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(a)):return false
 for k in ["yaw","odometer"]:
  if typeof(data.get(k)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(data[k])):return false
 var p:=Vector3(data.position[0],data.position[1],data.position[2])
 if absf(p.x)>23 or absf(p.z)>23 or p.y<-.20 or p.y>1.5 or float(data.odometer)<0:return false
 global_position=p;rotation.y=wrapf(float(data.yaw),-PI,PI);odometer=float(data.odometer);speed=0;steer=0;velocity=Vector3.ZERO;engine_running=false;engine.stop();return true
func load_parked(path:String)->bool:
 if not FileAccess.file_exists(path):return false
 var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(path));return data is Dictionary and restore_parked(data)
