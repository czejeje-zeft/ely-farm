extends "res://estate_a49.gd"
var cars:Dictionary={}
var car_controls:Dictionary={}
var qa_a50:bool=false
var resume_a50:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA50.new()
func create_grass()->EstateGrass:return EstateGrassA50.new()
func a33_path()->String:return "user://elyfarm-a50-qa-save.json" if qa_a50 or resume_a50 else "user://elyfarm-a50-save.json"
func _ready()->void:
 qa_a50="--a50-car-qa" in OS.get_cmdline_user_args();resume_a50="--a50-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 cars=(geometry as EstateGeometryA50).cars;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M4/cars-a50/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | PRIVATE CARS A50"
 for id in cars:
  var car:PrivateCarA50=cars[id];var ui:=TractorControlsA41.new();ui.tractor=car;overlay_root.add_child(ui);overlay_root.move_child(ui,0);car_controls[id]=ui;car.state_changed.connect(sync_car_controls)
 for c in pov_button.pressed.get_connections():pov_button.pressed.disconnect(c.callable)
 pov_button.pressed.connect(func():
  var current:=active_car()
  if current:current.set_view(not current.third_person)
  elif tractor.has_driver():tractor.set_view(not tractor.third_person)
  else:player.set_pov(not player.third_person))
 if qa_a50:call_deferred("car_route")
 elif resume_a50:call_deferred("verify_car_resume")
func active_car()->PrivateCarA50:
 for car in cars.values():
  if car.has_driver():return car
 return null
func candidate_saved_state()->Dictionary:
 cars=(geometry as EstateGeometryA50).cars;var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 var s:Variant=d.get("cars")
 if not s is Dictionary or s.size()!=cars.size():loaded={};return {}
 for id in cars:
  if not cars[id].restore_parked(s.get(id,{})):loaded={};return {}
 return d
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30();var s:Dictionary={}
 for id in cars:s[id]=cars[id].parked_snapshot()
 d["cars"]=s;return d
func write_a30_save()->bool:
 for car in cars.values():
  if car.has_driver() or absf(car.actual_driven_speed)>.15:return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a50.tscn")
func sync_car_controls()->void:
 var car:=active_car();var stopped:bool=pause_ui.visible or map_ui.visible
 for id in car_controls:
  car_controls[id].set_active(cars[id]==car and not stopped);cars[id].engine.stream_paused=stopped
 if is_instance_valid(inventory_label):inventory_label.get_parent().visible=not car and not tractor.has_driver()
 if car:
  player.set_control(false);interaction_button.hide();pov_button.text="First person" if car.third_person else "Third person"
  if not stopped and get_viewport().get_camera_3d()!=car.first and get_viewport().get_camera_3d()!=car.third:car.set_view(car.third_person)
func toggle_pause()->void:
 super.toggle_pause();sync_car_controls()
func toggle_map()->void:
 super.toggle_map();sync_car_controls()
func _unhandled_input(event:InputEvent)->void:
 super._unhandled_input(event)
 if active_car() and event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_ESCAPE:toggle_pause();get_viewport().set_input_as_handled()
  elif event.physical_keycode==KEY_M:toggle_map();get_viewport().set_input_as_handled()
func open_bay_for_car(i:int)->void:
 var door:=garage.doors[i];player.position=door.to_global(Vector3(0,-.10,1.25));player.velocity=Vector3.ZERO;await actual_bank_interact(door,0.,-.04,290);assert(door.opened and not door.moving)
func focus_seat(car:PrivateCarA50)->bool:
 var target:Vector3=car.seat_target.global_position+Vector3.UP*1.;var side:=car.global_basis.x.normalized();var fwd:=car.global_basis.z.normalized()
 for off in [[.65,0.],[.50,.55],[.5,-.55],[.38,.90],[.38,-.9],[0.,.95],[-.25,.95]]:
  var pos:Vector3=target+side*float(off[0])+fwd*float(off[1]);pos.y=.18
  var cap:=CapsuleShape3D.new();cap.radius=.29;cap.height=1.79;var q:=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.94);q.collision_mask=1;q.exclude=[player.get_rid()]
  if not get_world_3d().direct_space_state.intersect_shape(q,3).is_empty():continue
  player.global_position=pos;player.velocity=Vector3.ZERO;await aim_a30(target);await wait_ticks(8)
  if player.focused_interactable==car.seat_target:return true
 return false
func car_route()->void:
 var reports:Array=[];var ids:Array=["flagship-luxury-saloon","luxury-suv","desert-performance-pickup"]
 for i in range(ids.size()):
  var id:String=ids[i];var car:PrivateCarA50=cars[id]
  if i==0:
   # Real blocked vehicle motion against the closed shutter before opening it.
   await mount_car_a50(car);await tap_a30("vehicle_engine");assert(car.engine_running);var start_block:=car.global_position
   Input.action_press("forward");await wait_ticks(200);Input.action_release("forward");await wait_ticks(70);assert(car.collisions>0 and garage.doors[i].to_local(car.global_position).z< -1.8 and car.global_position.distance_to(start_block)<2.2,"actual car blocked by shutter")
   await shot_a30("sedan-physical-shutter-stop");await tap_a30("vehicle_engine");await tap_a30("interact");await wait_ticks(15);assert(not car.has_driver())
  await open_bay_for_car(i);await mount_car_a50(car);await shot_a30(id+"-mounted")
  var start:=car.global_position;Input.action_press("forward");await wait_ticks(45);Input.action_release("forward");assert(car.global_position.distance_to(start)<.08,"no motion before ignition")
  await tap_a30("vehicle_engine");assert(car.engine_running and car.engine.playing);await wait_ticks(30)
  var audio_peak:float=AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("CarA50QA"),0);print("A50_ENGINE_PEAK ",id," ",audio_peak)
  Input.action_press("forward");await wait_ticks(108 if i==0 else 125);Input.action_release("forward");await wait_ticks(100);assert(car.odometer>5. and car.global_position.z+125.>60.5 and car.global_position.z+125.<64.8,"actual garage apron exit "+id+" "+str(car.global_position));await shot_a30(id+"-apron-third")
  # The shared farm main lane is a separate, explicitly staged driving test.
  # Do not imply the car crossed fields or completed an unverified turn route.
  await tap_a30("vehicle_engine");await tap_a30("interact");await wait_ticks(15);assert(not car.has_driver())
  car.global_position=geometry.v(165.+float(i)*72.,123.,.05);car.rotation.y=PI*.5;car.velocity=Vector3.ZERO;await wait_ticks(20)
  await mount_car_a50(car);await tap_a30("vehicle_engine");assert(car.engine_running)
  Input.action_press("forward");await wait_ticks(125);Input.action_release("forward");await wait_ticks(100);await shot_a30(id+"-road-third")
  await tap_a30("vehicle_view");assert(not car.third_person);await shot_a30(id+"-road-first")
  var before:=car.global_position;var yaw0:=car.rotation.y;Input.action_press("forward");Input.action_press("right");await wait_ticks(62);Input.action_release("right");Input.action_release("forward");await wait_ticks(90);assert(car.global_position.distance_to(before)>1. and absf(car.rotation.y-yaw0)>.065);assert(absf(car.global_position.z+125.-123.)<2.2,"road turn clearance")
  assert(car.wheel_total.wheel_FL>1. and car.wheel_total.wheel_RR>1.)
  if i==0:
   var t0:=car.global_position;var yaw_touch:=car.rotation.y;car_touch(id,"forward",0,true);car_touch(id,"left",1,true);await wait_ticks(65);assert(Input.is_action_pressed("forward") and Input.is_action_pressed("left"));car_touch(id,"forward",0,false);car_touch(id,"left",1,false);await wait_ticks(80);assert(car.global_position.distance_to(t0)>.7 and absf(car.rotation.y-yaw_touch)>.045 and not Input.is_action_pressed("forward") and not Input.is_action_pressed("left"))
  var rig_data:Dictionary=(car.seated_driver as CarA50Driver).contacts.duplicate(true)
  var at:=car.global_position;toggle_pause();await get_tree().create_timer(.4,true).timeout;assert(car.global_position==at and car.engine.stream_paused);toggle_pause();assert(not car.engine.stream_paused)
  assert(not write_a30_save(),"mounted save must not write invalid actor position")
  await tap_a30("vehicle_engine");await tap_a30("interact");await wait_ticks(15);assert(not car.has_driver() and player.control_enabled)
  reports.append({"id":id,"odometer_m":car.odometer,"wheels":car.wheel_total,"driver_targets":rig_data,"actual_turn_rad":car.rotation.y-yaw0,"actual_collision_count":car.collisions,"parked":car.parked_snapshot(),"camera_corrections":car.camera_clearance_corrections,"actual_driver_door":true,"closed_shutter_vehicle_collision":i==0,"actual_ignition":true,"audio_engine_active":true,"native_audio_bus_peak_db":audio_peak,"simultaneous_native_touch":i==0,"actual_pause":true,"safe_exit":true})
 assert(write_a30_save());var proof={"rendered":DisplayServer.get_name()!="headless","cars":reports,"renders":evidence_a30,"physical_android":false,"limitations":"Kinematic controller; physical garage apron exits and separate staged shared-road driving tests, not a continuous garage-to-main-road route; actual source wheel and steering pivots; three distinct CC0 generic positional source loops; no suspension/tire simulation or motorcycles yet. Physical Android not tested."}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"	"));f.close();print("ESTATE_A50_CARS_OK ",proof);get_tree().quit()
func verify_car_resume()->void:
 assert(loaded.has("cars"))
 var restored:Array=[]
 for id in cars:
  var car:PrivateCarA50=cars[id];var d:Dictionary=loaded.cars[id];assert(car.global_position.distance_to(Vector3(d.position[0],d.position[1],d.position[2]))<.14 and is_equal_approx(car.odometer,float(d.odometer)) and not car.has_driver());restored.append(id)
 for id in cars:
  var car:PrivateCarA50=cars[id];await mount_car_a50(car);await tap_a30("vehicle_engine");assert(car.engine_running and car.engine.playing);await tap_a30("vehicle_view");assert(not car.third_person)
  await shot_a30(id+"-resume-road-first-corrected")
  var a:=car.global_position;var before:float=car.wheel_total.wheel_RL;Input.action_press("back");await wait_ticks(65);Input.action_release("back");await wait_ticks(85);assert(car.global_position.distance_to(a)>.3 and car.wheel_total.wheel_RL<before)
  await tap_a30("vehicle_view");await shot_a30(id+"-resume-road-third-corrected");await tap_a30("vehicle_engine");await tap_a30("interact");await wait_ticks(15);assert(not car.has_driver())
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"restored":true,"restored_cars":restored,"actual_reverse_three":true,"rendered":DisplayServer.get_name()!="headless","renders":evidence_a30},"\t"));f.close();print("ESTATE_A50_RESUME_OK ",restored);get_tree().quit()

func car_touch(id:String,action:String,index:int,pressed:bool)->void:
 var e:=InputEventScreenTouch.new();e.index=index;e.pressed=pressed;e.position=car_controls[id].drive[action].position+Vector2(43,38);get_viewport().push_input(e,true)

func mount_car_a50(car:PrivateCarA50)->void:
 assert(await focus_panel_a49(car.driver_door,car),"open actual driver door "+car.vehicle_id);await tap_a30("interact");await wait_ticks(70);assert(car.driver_door.opened and not car.driver_door.moving)
 assert(await focus_seat(car),"actual seat raycast "+car.vehicle_id);await tap_a30("interact");await wait_ticks(65);assert(car.has_driver() and not player.control_enabled and not car.driver_door.opened and not car.driver_door.moving)
