extends "res://estate_a40.gd"
var tractor:FarmTractorA41
var drive_ui:TractorControlsA41
var qa_a41:bool=false
var resume_a41:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA41.new()
func a33_path()->String:return "user://elyfarm-a41-qa-save.json" if qa_a41 or resume_a41 else "user://elyfarm-a41-save.json"
func _ready()->void:
 qa_a41="--a41-tractor-qa" in OS.get_cmdline_user_args();resume_a41="--a41-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 tractor=(geometry as EstateGeometryA41).tractor;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M4/tractor-a41/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | TRACTOR A41"
 drive_ui=TractorControlsA41.new();drive_ui.tractor=tractor;overlay_root.add_child(drive_ui);overlay_root.move_child(drive_ui,0)
 for c in pov_button.pressed.get_connections():pov_button.pressed.disconnect(c.callable)
 pov_button.pressed.connect(func():
  if tractor.has_driver():tractor.set_view(not tractor.third_person)
  else:player.set_pov(not player.third_person))
 tractor.state_changed.connect(sync_tractor_controls)
 if qa_a41:call_deferred("tractor_route")
 elif resume_a41:call_deferred("verify_a41_resume")
func candidate_saved_state()->Dictionary:
 tractor=(geometry as EstateGeometryA41).tractor
 var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 if not tractor.restore_parked(d.get("tractor",{})):loaded={};return {}
 return d
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if tractor:d["tractor"]=tractor.parked_snapshot()
 return d
func write_a30_save()->bool:
 if tractor and (tractor.has_driver() or absf(tractor.actual_driven_speed)>.15):return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a41.tscn")
func sync_tractor_controls()->void:
 if not tractor or not drive_ui:return
 var mounted:=tractor.has_driver();var stopped:=pause_ui.visible or map_ui.visible
 drive_ui.set_active(mounted and not stopped)
 if is_instance_valid(inventory_label):inventory_label.get_parent().visible=not mounted
 if mounted:
  player.set_control(false);interaction_button.hide();pov_button.text="First person" if tractor.third_person else "Third person"
  if not stopped and get_viewport().get_camera_3d()!=tractor.first and get_viewport().get_camera_3d()!=tractor.third:tractor.set_view(tractor.third_person)
func sync_tractor_pause()->void:
 if not tractor:return
 var stopped:=pause_ui.visible or map_ui.visible
 tractor.process_mode=Node.PROCESS_MODE_DISABLED if stopped else Node.PROCESS_MODE_INHERIT
 tractor.engine.stream_paused=stopped
 sync_tractor_controls()
func toggle_pause()->void:
 super.toggle_pause();sync_tractor_pause()
func toggle_map()->void:
 super.toggle_map();sync_tractor_pause()
func _unhandled_input(event:InputEvent)->void:
 if tractor and tractor.has_driver() and event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_ESCAPE:toggle_pause();get_viewport().set_input_as_handled()
  elif event.physical_keycode==KEY_M:toggle_map();get_viewport().set_input_as_handled()
func wait_ticks(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func touch_drive(a:String,index:int,pressed:bool)->void:
 var e:=InputEventScreenTouch.new();e.index=index;e.pressed=pressed;e.position=drive_ui.drive[a].position+Vector2(43,38);get_viewport().push_input(e,true)
func click_drive(b:Button)->void:
 var c:=b.get_global_rect().get_center();var m:=InputEventMouseMotion.new();m.position=c;m.global_position=c;get_viewport().push_input(m,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=c;e.global_position=c;get_viewport().push_input(e,true);await wait_ticks(2)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=c;e.global_position=c;get_viewport().push_input(e,true);await wait_ticks(6)
func tractor_route()->void:
 player.position=tractor.to_global(Vector3(-2.75,.04,-.45));player.velocity=Vector3.ZERO;player.set_orientation(tractor.rotation.y-PI*.5,-.14)
 await wait_ticks(18);assert(player.focused_interactable==tractor.seat_target,"actual seat target")
 await tap_a30("interact");await wait_ticks(30);assert(tractor.has_driver() and not player.control_enabled and not tractor.engine_running);await shot_a30("01-mounted")
 var init:=tractor.global_position;Input.action_press("forward");await wait_ticks(50);Input.action_release("forward");assert(Vector2(tractor.global_position.x-init.x,tractor.global_position.z-init.z).length()<.04)
 await tap_a30("vehicle_engine");assert(tractor.engine_running and tractor.engine.playing)
 Input.action_press("forward");await wait_ticks(105);var straight:=tractor.odometer;assert(straight>1.5 and tractor.actual_driven_speed>1.0)
 var yaw_before:=tractor.rotation.y;Input.action_press("right");await wait_ticks(50);Input.action_release("right");await tap_a30("vehicle_view");assert(not tractor.third_person)
 await shot_a30("02-driven-first-person");assert(absf(tractor.rotation.y-yaw_before)>.12 and tractor.wheel_total.wheel_FL>1.0)
 await tap_a30("interact");assert(tractor.has_driver(),"exit while moving rejected")
 Input.action_release("forward");await wait_ticks(125);assert(absf(tractor.actual_driven_speed)<.1)
 var paused_at:=tractor.global_position;toggle_pause();await get_tree().create_timer(.4,true).timeout;assert(tractor.global_position==paused_at and not player.control_enabled);toggle_pause()
 var before_rev:float=tractor.wheel_total.wheel_RL;Input.action_press("back");await wait_ticks(60);Input.action_release("back");await wait_ticks(65);assert(tractor.wheel_total.wheel_RL<before_rev)
 await tap_a30("vehicle_view");assert(tractor.third_person)
 var touch_origin:=tractor.global_position;var touch_yaw:=tractor.rotation.y
 touch_drive("forward",0,true);touch_drive("left",1,true);await wait_ticks(75)
 assert(Input.is_action_pressed("forward") and Input.is_action_pressed("left"),"simultaneous native touch input")
 touch_drive("forward",0,false);touch_drive("left",1,false);await wait_ticks(100)
 assert(not Input.is_action_pressed("forward") and not Input.is_action_pressed("left") and tractor.global_position.distance_to(touch_origin)>.6 and absf(tractor.rotation.y-touch_yaw)>.07)
 await shot_a30("03-parked-third-person")
 assert(not write_a30_save(),"cannot save mounted actor position")
 await click_drive(drive_ui.start_button);assert(not tractor.engine_running and not tractor.engine.playing)
 await click_drive(drive_ui.exit_button);await wait_ticks(12);assert(not tractor.has_driver() and player.control_enabled);assert(write_a30_save());await shot_a30("04-exit")
 var report={"rendered":DisplayServer.get_name()!="headless","start":init,"actual_odo_m":tractor.odometer,"wheels":tractor.wheel_total,"parked":tractor.parked_snapshot(),"pause":true,"safe_exit":true,"actual_controls":true,"simultaneous_native_touch":true,"native_gui_ignition_exit":true,"chase_camera_corrections":tractor.camera_clearance_corrections,"collision_count":tractor.collisions,"renders":evidence_a30,"physical_android":false}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"	"));f.close();print("ESTATE_A41_TRACTOR_OK ",report);get_tree().quit()
func verify_a41_resume()->void:
 assert(loaded.has("tractor") and not tractor.has_driver() and not tractor.engine_running)
 var p:=Vector3(loaded.tractor.position[0],loaded.tractor.position[1],loaded.tractor.position[2]);assert(tractor.global_position.distance_to(p)<.12 and is_equal_approx(tractor.odometer,float(loaded.tractor.odometer)))
 await shot_a30("05-resume")
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":DisplayServer.get_name()!="headless","saved_position_restored":true,"tractor":tractor.parked_snapshot()},"	"));f.close();print("ESTATE_A41_RESUME_OK");get_tree().quit()
