extends FarmTractorA41
class_name PrivateCarA50
# Meter-scale kinematic car controller using actual licensed model pivots.
# Does not claim tire/slip/suspension simulation or automatic transmission fidelity.
const SPECS={
 "flagship-luxury-saloon":{"wheelbase":3.52,"radius":.39,"hip":Vector3(.41,.74,.22),"feet":[Vector3(.31,.37,1.0),Vector3(.45,.37,1.0)],"max":10.0},
 "luxury-suv":{"wheelbase":3.17,"radius":.39,"hip":Vector3(.41,.90,-.03),"feet":[Vector3(.32,.52,.69),Vector3(.46,.52,.69)],"max":9.0},
 "desert-performance-pickup":{"wheelbase":3.60,"radius":.405,"hip":Vector3(.42,1.0,-.10),"feet":[Vector3(.32,.62,.67),Vector3(.46,.62,.67)],"max":9.0}}
var vehicle_id:String
var old_holder:Node3D
var dimensions:Vector3
var panels:Dictionary
var driver_door:VehiclePanelA49
var wheel_bases:Dictionary={}
var steer_base:Quaternion
var spec:Dictionary
func configure(id:String,old:Node3D,size:Vector3,parts:Dictionary)->void:
 vehicle_id=id;old_holder=old;dimensions=size;panels=parts;driver_door=parts.Door_FL;spec=SPECS[id];transform=old.transform
func _ready()->void:
 add_to_group("estate_vehicle");collision_layer=1;collision_mask=1;floor_snap_length=.32;floor_max_angle=.80
 # Reuse the individually reviewed car already parked in the garage, not
 # a second invisible proxy. Transfer actual source model and pivot children.
 var old_bodies:Array=[]
 for node in old_holder.get_children():
  if node is StaticBody3D:old_bodies.append(node)
  elif node is Node3D:model=node
 assert(model and old_bodies.size()==1)
 model.reparent(self,true)
 for body in old_bodies:
  body.collision_layer=0
  for c in body.get_children():
   if c is CollisionShape3D:
    var shape:=CollisionShape3D.new();shape.shape=c.shape.duplicate();shape.transform=c.transform;add_child(shape)
  body.queue_free()
 old_holder.queue_free()
 for p in panels.values():add_collision_exception_with(p.collider)
 for n in ["FL","FR","RL","RR"]:
  var key:String="wheel_"+n;var tire:=model.find_child("Wheel_"+n,true,false) as Node3D;assert(tire);wheels[key]=tire;wheel_bases[key]=tire.quaternion
 # Godot interprets the GLTF suffix _Wheel as VehicleWheel3D metadata.
 # Inspect and reuse the exact source transform and mesh under a plain pivot.
 var imported:=model.find_children("*","VehicleWheel3D",true,false);assert(imported.size()==1)
 var source_wheel:=imported[0] as VehicleWheel3D;steering_wheel=Node3D.new();steering_wheel.name="ActualSteeringWheelPivot";steering_wheel.transform=source_wheel.transform;source_wheel.get_parent().add_child(steering_wheel)
 for child in source_wheel.get_children():child.reparent(steering_wheel,true)
 source_wheel.queue_free();steer_base=steering_wheel.quaternion
 seat_target=CarA50Mount.new();seat_target.vehicle=self
 var hip:Vector3=model.transform*Vector3(spec.hip);seat_target.position=Vector3(dimensions.x*.42,0,hip.z);add_child(seat_target);add_collision_exception_with(seat_target.body);seat_target.body.collision_layer=0
 first=Camera3D.new();first.fov=77;first.near=.045;first.far=300;first.cull_mask=0xFFFFD;add_child(first)
 third=Camera3D.new();third.fov=66;third.near=.06;third.far=250;add_child(third)
 var rig:=CarA50Driver.new();rig.vehicle=self;rig.hip_target=hip
 for ft in spec.feet:rig.pedals.append(model.transform*Vector3(ft))
 seated_driver=rig;add_child(rig)
 # Three different real CC0 engine recordings, generic not exact OEM.
 engine=AudioStreamPlayer3D.new();engine.position=Vector3(0,.65,dimensions.z*.35);engine.max_distance=48.;engine.unit_size=1.9;engine.volume_db=-9.;add_child(engine)
 if AudioServer.get_bus_index("CarA50QA")<0:
  AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,"CarA50QA")
 engine.bus="CarA50QA"
 var label:String="sedan" if vehicle_id=="flagship-luxury-saloon" else "suv" if vehicle_id=="luxury-suv" else "pickup"
 var wav:=load("res://assets/generated/car-a50-audio/"+label+"-idle.wav") as AudioStreamWAV;assert(wav);wav=wav.duplicate() as AudioStreamWAV;wav.loop_mode=AudioStreamWAV.LOOP_FORWARD;wav.loop_begin=0;wav.loop_end=roundi(wav.get_length()*wav.mix_rate);engine.stream=wav
 for a in [["vehicle_engine",KEY_F],["vehicle_view",KEY_V]]:
  if not InputMap.has_action(a[0]):var k:=InputEventKey.new();k.physical_keycode=a[1];InputMap.add_action(a[0]);InputMap.action_add_event(a[0],k)
 look(Vector2.ZERO)
func mount(p:EstatePlayer)->bool:
 if not driver_door.opened or driver_door.moving:return false
 if not super.mount(p):return false
 if is_instance_valid(p.first_view_root):p.first_view_root.hide()
 driver_door.toggle(p.global_position+Vector3.UP*2.);control_delay=.8
 return true
func dismount()->bool:
 if not has_driver() or absf(actual_driven_speed)>.20:last_message="Stop before exiting";return false
 var p:=driver
 for z in [seat_target.position.z,seat_target.position.z+.65,seat_target.position.z-.65]:
  var candidate:=to_global(Vector3(dimensions.x*.5+.43,.55,z));var ray:=PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*.45,candidate-Vector3.UP*2.,1,[get_rid(),seat_target.body.get_rid(),p.get_rid(),driver_door.collider.get_rid()]);var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
  if hit.is_empty():continue
  var dest:Vector3=hit.position+Vector3.UP*.04;var cap:=CapsuleShape3D.new();cap.radius=.29;cap.height=1.79;var q:=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.transform=Transform3D(Basis.IDENTITY,dest+Vector3.UP*.92);q.collision_mask=1;q.exclude=[get_rid(),seat_target.body.get_rid(),p.get_rid()]
  if not get_world_3d().direct_space_state.intersect_shape(q,3).is_empty():continue
  engine_running=false;engine.stop();seated_driver.set_mounted(false);driver=null
  p.global_position=dest;p.velocity=Vector3.ZERO;p.collision_layer=2;p.collision_mask=1;p.set_physics_process(true);p.set_control(true);p.set_orientation(rotation.y-PI*.5,-.06);p.set_pov(false);last_message="Exited vehicle";state_changed.emit();return true
 last_message="Driver-side exit blocked";return false
func look(delta:Vector2)->void:
 if has_driver():
  view_yaw=wrapf(view_yaw-delta.x*.004,-PI,PI) if third_person else clampf(view_yaw-delta.x*.004,-1.1,1.1)
  view_pitch=clampf(view_pitch-delta.y*.003,-.38,.58)
 if is_instance_valid(first) and is_instance_valid(seated_driver):
  first.global_position=(seated_driver as CarA50Driver).eye_world();first.rotation=Vector3(-.16+view_pitch,PI+view_yaw,0.)
 if has_driver() and third_person:solve_car_chase()
func solve_car_chase()->void:
 var focus:=global_position+Vector3.UP*minf(dimensions.y*.70,1.35);var distance:float=maxf(5.,dimensions.z*1.12);var desired:=to_global(Vector3(sin(view_yaw)*distance,dimensions.y+1.9+view_pitch*2.,-cos(view_yaw)*distance))
 var pos:=clear_car_chase(focus,desired)
 if pos.distance_to(focus)<2.6:
  for a in [-.65,.65,-1.2,1.2]:
   var yaw:float=view_yaw+float(a);var side:=clear_car_chase(focus,to_global(Vector3(sin(yaw)*distance,dimensions.y+1.9+view_pitch*2.,-cos(yaw)*distance)))
   if side.distance_to(focus)>pos.distance_to(focus):pos=side
 if pos.distance_to(desired)>.2:camera_clearance_corrections+=1
 third.global_position=pos;third.look_at(focus)
func clear_car_chase(origin:Vector3,desired:Vector3)->Vector3:
 var excluded:Array[RID]=[get_rid(),seat_target.body.get_rid(),driver.get_rid()]
 for p in panels.values():excluded.append(p.collider.get_rid())
 var query:=PhysicsRayQueryParameters3D.create(origin,desired,1,excluded);var hit:=get_world_3d().direct_space_state.intersect_ray(query)
 return desired if hit.is_empty() else hit.position-(desired-origin).normalized()*.25
func _physics_process(dt:float)->void:
 if not seat_target or not steering_wheel:return
 var throttle:float=0.;var target_steer:float=0.
 seat_target.body.collision_layer=1 if driver_door.opened and not driver_door.moving and not has_driver() else 0
 if has_driver():
  control_delay=maxf(0.,control_delay-dt)
  if control_delay<=0.:
   if Input.is_action_just_pressed("vehicle_engine"):ignition()
   if Input.is_action_just_pressed("vehicle_view"):set_view(not third_person)
   if Input.is_action_just_pressed("interact"):dismount()
  var closed:=true
  for p in panels.values():
   if p.opened or p.moving:closed=false
  if engine_running and closed and has_driver():throttle=Input.get_axis("back","forward");target_steer=Input.get_axis("left","right")*.47
 steer=move_toward(steer,target_steer,dt*1.55);steering_wheel_angle=steer*1.9;steering_wheel.quaternion=steer_base*Quaternion(Vector3.FORWARD,-steering_wheel_angle)
 var target:float=throttle*(float(spec.max) if throttle>=0. else 2.4);speed=move_toward(speed,target,dt*(2.25 if throttle!=0. else 4.0))
 if absf(speed)>.015:rotation.y+=speed/float(spec.wheelbase)*tan(steer)*dt
 var dir:=global_basis.z.normalized();velocity.x=dir.x*speed;velocity.z=dir.z*speed
 if is_on_floor():velocity.y=-.10
 else:velocity.y-=9.81*dt
 var initial:=global_position;move_and_slide();var actual:float=(global_position-initial).dot(dir);actual_driven_speed=actual/maxf(dt,.001);odometer+=absf(actual)
 for i in range(get_slide_collision_count()):
  if absf(get_slide_collision(i).get_normal().y)<.5:collisions+=1
 if absf(speed)>.12 and absf(actual_driven_speed)<absf(speed)*.55:speed=actual_driven_speed
 for key in wheels:
  var front:bool=key in ["wheel_FL","wheel_FR"];var sign:float=-1. if key.ends_with("R") else 1.
  var change:float=actual/float(spec.radius);wheel_total[key]+=change;wheel_spins[key]=fposmod(float(wheel_spins[key])+change,TAU)
  wheels[key].quaternion=Quaternion(Vector3.UP,steer if front else 0.)*wheel_bases[key]*Quaternion(Vector3.RIGHT,float(wheel_spins[key])*sign)
 if engine_running:engine.pitch_scale=1.0+clampf(absf(actual_driven_speed)/float(spec.max),0.,1.)*.65
 if has_driver():
  driver.global_position=to_global(Vector3((seated_driver as CarA50Driver).hip_target.x,1.12,(seated_driver as CarA50Driver).hip_target.z));look(Vector2.ZERO)
