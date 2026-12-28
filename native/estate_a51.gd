extends "res://estate_a50.gd"
var bikes:Dictionary={}
var bike_controls:Dictionary={}
var qa_a51:bool=false
var resume_a51:bool=false
var lod_comparison:Array=[]
func create_geometry()->EstateGeometry:return EstateGeometryA51.new()
func a33_path()->String:return "user://elyfarm-a51-qa-save.json" if qa_a51 or resume_a51 else "user://elyfarm-a51-save.json"
func _ready()->void:
 qa_a51="--a51-bike-qa" in OS.get_cmdline_user_args();resume_a51="--a51-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 bikes=(geometry as EstateGeometryA51).bikes;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M4/bikes-a51/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | PRIVATE VEHICLES A51"
 for id in bikes:
  var bike:PrivateBikeA51=bikes[id];var ui:=TractorControlsA41.new();ui.tractor=bike;overlay_root.add_child(ui);overlay_root.move_child(ui,0);ui.drive.back.get_child(0).text="BRAKE";bike_controls[id]=ui;bike.state_changed.connect(sync_bike_controls)
 for c in pov_button.pressed.get_connections():pov_button.pressed.disconnect(c.callable)
 pov_button.pressed.connect(func():
  var bike:=active_bike();var car:=active_car()
  if bike:bike.set_view(not bike.third_person)
  elif car:car.set_view(not car.third_person)
  elif tractor.has_driver():tractor.set_view(not tractor.third_person)
  else:player.set_pov(not player.third_person))
 if qa_a51:call_deferred("bike_route")
 elif resume_a51:call_deferred("verify_bike_resume")
func active_bike()->PrivateBikeA51:
 for bike in bikes.values():
  if bike.has_driver():return bike
 return null
func candidate_saved_state()->Dictionary:
 bikes=(geometry as EstateGeometryA51).bikes;var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 var s:Variant=d.get("bikes")
 if not s is Dictionary or s.size()!=bikes.size():loaded={};return {}
 for id in bikes:
  if not bikes[id].restore_parked(s.get(id,{})):loaded={};return {}
 return d
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30();var s:Dictionary={}
 for id in bikes:s[id]=bikes[id].parked_snapshot()
 d["bikes"]=s;return d
func write_a30_save()->bool:
 for bike in bikes.values():
  if bike.has_driver() or absf(bike.actual_driven_speed)>.15:return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a51.tscn")
func sync_bike_controls()->void:
 var bike:=active_bike();var stopped:bool=pause_ui.visible or map_ui.visible
 for id in bike_controls:bike_controls[id].set_active(bikes[id]==bike and not stopped);bikes[id].engine.stream_paused=stopped
 if is_instance_valid(inventory_label):inventory_label.get_parent().visible=not bike and not active_car() and not tractor.has_driver()
 if bike:
  player.set_control(false);interaction_button.hide();pov_button.text="First person" if bike.third_person else "Third person"
  if not stopped and get_viewport().get_camera_3d()!=bike.first and get_viewport().get_camera_3d()!=bike.third:bike.set_view(bike.third_person)
func toggle_pause()->void:
 super.toggle_pause();sync_bike_controls()
func toggle_map()->void:
 super.toggle_map();sync_bike_controls()
func _unhandled_input(event:InputEvent)->void:
 super._unhandled_input(event)
 if active_bike() and event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_ESCAPE:toggle_pause();get_viewport().set_input_as_handled()
  elif event.physical_keycode==KEY_M:toggle_map();get_viewport().set_input_as_handled()
func focus_bike(bike:PrivateBikeA51)->bool:
 var target:=bike.seat_target.global_position+Vector3.UP*1.;var side:=bike.global_basis.x.normalized();var fwd:=bike.global_basis.z.normalized()
 for off in [[.62,0.],[.45,.72],[.45,-.72],[.20,.98],[.20,-.98],[-.40,.95],[-.40,-.95],[.75,1.0],[-.55,1.28],[.18,1.48],[.58,1.35],[-.50,-1.25],[.0,-1.55],[.62,-1.4]]:
  var pos:Vector3=target+side*float(off[0])+fwd*float(off[1]);pos.y=bike.global_position.y
  var floor_ray:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*1.2,pos-Vector3.UP*1.2,1,[player.get_rid(),bike.get_rid(),bike.seat_target.body.get_rid()]);var ground:=get_world_3d().direct_space_state.intersect_ray(floor_ray)
  if ground.is_empty() or (ground.normal as Vector3).y<.7:continue
  pos.y=ground.position.y+.045
  var cap:=CapsuleShape3D.new();cap.radius=.29;cap.height=1.79;var q:=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.94);q.collision_mask=1;q.exclude=[player.get_rid(),bike.seat_target.body.get_rid()]
  if not get_world_3d().direct_space_state.intersect_shape(q,3).is_empty():continue
  player.global_position=pos;player.velocity=Vector3.ZERO;await aim_a30(target);await wait_ticks(8)
  if player.focused_interactable==bike.seat_target:return true
  print("A51_MOUNT_TRY ",bike.vehicle_id," ",pos," focus=",player.focused_interactable)
 return false
func mount_bike_a51(bike:PrivateBikeA51)->void:
 assert(await focus_bike(bike),"source motorcycle mount ray "+bike.vehicle_id);await tap_a30("interact");await wait_ticks(30);assert(bike.has_driver() and not player.control_enabled)
func bike_touch(id:String,action:String,index:int,pressed:bool)->void:
 var e:=InputEventScreenTouch.new();e.index=index;e.pressed=pressed;e.position=bike_controls[id].drive[action].position+Vector2(43,38);get_viewport().push_input(e,true)
func bike_route()->void:
 var ids:Array=["race-sport-bike","jump-dirt-bike","grand-touring-bike","modern-commuter"];var reports:Array=[]
 if DisplayServer.get_name()!="headless":await lod_comparison_a51()
 for i in range(ids.size()):
  var id:String=ids[i];var bike:PrivateBikeA51=bikes[id];await mount_bike_a51(bike);await shot_a30(id+"-canopy-mounted")
  var start:=bike.global_position;Input.action_press("forward");await wait_ticks(40);Input.action_release("forward");assert(bike.global_position.distance_to(start)<.08)
  if id=="modern-commuter":await click_drive(bike_controls[id].start_button)
  else:await tap_a30("vehicle_engine")
  assert(bike.engine_running and bike.engine.playing,"actual ignition "+id);await wait_ticks(25);var peak:=AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("BikeA51QA"),0)
  Input.action_press("forward");await wait_ticks(100);Input.action_release("forward");Input.action_press("back");await wait_ticks(90);Input.action_release("back");assert(bike.odometer>3. and bike.global_position.z+125.>58. and bike.global_position.z+125.<64.8);await shot_a30(id+"-apron")
  await tap_a30("vehicle_engine");await tap_a30("interact");await wait_ticks(45);assert(not bike.has_driver(),"apron dismount "+id+" "+bike.last_message+" speed="+str(bike.actual_driven_speed))
  # Separate explicitly staged main-road rider tests, not a claim of a
  # continuous canopy-to-road path or of riding through cultivated fields.
  bike.global_position=geometry.v(42.+float(i)*76.,123.,.05);bike.rotation.y=PI*.5;bike.velocity=Vector3.ZERO;await wait_ticks(20);await mount_bike_a51(bike);await tap_a30("vehicle_engine")
  Input.action_press("forward");await wait_ticks(65);Input.action_press("right");await wait_ticks(26);assert(bike.max_lean_angle>.035);await shot_bike_motion(id+"-actual-lean",bike)
  var contact:Dictionary=(bike.seated_driver as BikeA51Rider).contacts.duplicate(true);assert((contact.L.grip_target as Vector3).distance_to(contact.R.grip_target)>.3,"separate left/right source grip contacts")
  Input.action_release("right");Input.action_release("forward");Input.action_press("back");await wait_ticks(90);Input.action_release("back");assert(absf(bike.actual_driven_speed)<.12)
  await tap_a30("vehicle_view");assert(not bike.third_person);await shot_a30(id+"-road-first")
  if id=="modern-commuter":
   var travel_start:=bike.global_position;bike_touch(id,"forward",0,true);bike_touch(id,"left",1,true);await wait_ticks(42);assert(Input.is_action_pressed("forward") and Input.is_action_pressed("left"));bike_touch(id,"forward",0,false);bike_touch(id,"left",1,false);bike_touch(id,"back",2,true);await wait_ticks(70);bike_touch(id,"back",2,false);assert(bike.global_position.distance_to(travel_start)>.45 and absf(bike.actual_driven_speed)<.12)
  assert(bike.wheel_total.wheel_FL>1. and bike.wheel_total.wheel_RL>1.);var pos:=bike.global_position;toggle_pause();await get_tree().create_timer(.34,true).timeout;assert(bike.global_position==pos and bike.engine.stream_paused);toggle_pause();assert(not write_a30_save());await tap_a30("vehicle_engine");await click_drive(bike_controls[id].exit_button);await wait_ticks(45);assert(not bike.has_driver() and player.control_enabled,"road GUI dismount "+id+" "+bike.last_message)
  reports.append({"id":id,"actual_odometer_m":bike.odometer,"front_spin_total":bike.wheel_total.wheel_FL,"rear_spin_total":bike.wheel_total.wheel_RL,"maximum_actual_lean_rad":bike.max_lean_angle,"actual_driver_targets":contact,"actual_audio_bus_peak_db":peak,"safe_exit":true,"native_touch":id=="modern-commuter","actual_brake":true,"parked":bike.parked_snapshot()})
 assert(write_a30_save());var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);var proof:Dictionary={"rendered":DisplayServer.get_name()!="headless","bikes":reports,"lod_comparison":lod_comparison,"renders":evidence_a30,"physical_android":false,"limitations":"Meter-scale simplified kinematic balance, source pivot motion and rider IK; local canopy exits and separate shared road tests, no fully physical bike fall, tire/terrain simulation or physical mobile validation."};f.store_string(JSON.stringify(proof,"\t"));f.close();print("ESTATE_A51_BIKES_OK ",proof);get_tree().quit()
func verify_bike_resume()->void:
 assert(loaded.has("bikes"));var all:Array=[]
 for id in bikes:
  var bike:PrivateBikeA51=bikes[id];var d:Dictionary=loaded.bikes[id];assert(bike.global_position.distance_to(Vector3(d.position[0],d.position[1],d.position[2]))<.14 and is_equal_approx(bike.odometer,float(d.odometer)) and not bike.has_driver());all.append(id)
 await shot_a30("bike-resume");var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"restored":all,"rendered":DisplayServer.get_name()!="headless"},"\t"));f.close();print("ESTATE_A51_RESUME_OK ",all);get_tree().quit()

func shot_bike_motion(name:String,bike:PrivateBikeA51)->void:
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw;assert(get_viewport().get_texture().get_image().save_png(out_a30.path_join(name+".png"))==OK)
 evidence_a30.append({"file":name+".png","motion_snapshot":true,"speed_m_s":bike.actual_driven_speed,"lean_rad":bike.lean_angle,"instant_fps":Engine.get_frames_per_second()})
func lod_comparison_a51()->void:
 var world:=geometry as EstateGeometryA51;assert(world.vehicle_lods.size()==6)
 for test in [["garage",Vector2(136.,61.),geometry.v(136.,54.,1.2)],["distance",Vector2(137.,83.),geometry.v(136.,54.,1.2)]]:
  var pos:Vector2=test[1];player.position=geometry.v(pos.x,pos.y,.08);player.velocity=Vector3.ZERO;await aim_a30(test[2])
  for lod in world.vehicle_lods:lod.forced=0;lod.refresh()
  await shot_a30(str(test[0])+"-all-high");var baseline:Array=[];for lod in world.vehicle_lods:baseline.append(lod.metrics())
  for lod in world.vehicle_lods:lod.forced=-1;lod.refresh()
  await shot_a30(str(test[0])+"-adaptive");var adaptive:Array=[];for lod in world.vehicle_lods:adaptive.append(lod.metrics())
  lod_comparison.append({"site":test[0],"all_high":baseline,"adaptive":adaptive,"before":evidence_a30[-2],"after":evidence_a30[-1]})
