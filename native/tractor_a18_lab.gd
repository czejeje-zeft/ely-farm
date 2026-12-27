extends Node3D
## Native tractor input/collision lab, separate from unaccepted estate assets.
var vehicle:FarmTractorA18
var player:EstatePlayer
var rendered:bool
var output_dir:String
var route:Array=[]
var metrics:Dictionary={}
var audio_probe:AudioEffectCapture
var hud:TractorA18HUD
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";output_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/tractor-a18/drive");DirAccess.make_dir_recursive_absolute(output_dir)
 if rendered:
  AudioServer.add_bus();var b:=AudioServer.bus_count-1;AudioServer.set_bus_name(b,"TractorQA");audio_probe=AudioEffectCapture.new();audio_probe.buffer_length=4.;AudioServer.add_bus_effect(b,audio_probe)
 var env:=Environment.new();env.background_mode=Environment.BG_SKY;var sky:=Sky.new();var p:=PanoramaSkyMaterial.new();p.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");p.energy_multiplier=.9;sky.sky_material=p;env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e4e9dd");env.ambient_light_energy=.48;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;var w:=WorldEnvironment.new();w.environment=env;add_child(w)
 var l:=DirectionalLight3D.new();l.rotation_degrees=Vector3(-43,-30,0);l.light_energy=.58;l.shadow_enabled=true;l.directional_shadow_max_distance=45;add_child(l)
 var ground:=StandardMaterial3D.new();ground.albedo_texture=load("res://assets/generated/crop-a16/gravel_ground_01-diffuse.jpg");ground.normal_enabled=true;ground.normal_texture=load("res://assets/generated/crop-a16/gravel_ground_01-nor_gl.jpg");ground.normal_scale=.38;ground.uv1_triplanar=true;ground.uv1_scale=Vector3.ONE*.333;ground.albedo_color=Color("#bbb5a4");ground.roughness=.93
 box(Vector3(50,.12,50),Vector3(0,-.06,0),ground,true)
 var wall:=StandardMaterial3D.new();wall.albedo_texture=load("res://assets/generated/crop-a16/concrete-neutral.jpg");wall.uv1_triplanar=true;wall.uv1_scale=Vector3.ONE*.48;wall.roughness=.9
 box(Vector3(7,1.25,.26),Vector3(0,.625,6.0),wall,true)
 vehicle=FarmTractorA18.new();vehicle.position=Vector3(0,.07,0);add_child(vehicle)
 player=EstatePlayer.new();player.interaction_enabled=true;player.position=Vector3(-2.75,.04,-.45);add_child(player);player.set_orientation(-PI*.5,-.14)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_2X
 if "--tractor-hud-qa" in OS.get_cmdline_user_args():call_deferred("hud_qa")
 elif "--tractor-play" not in OS.get_cmdline_user_args():call_deferred("test_drive")
 else:
  if vehicle.load_parked("user://tractor-a18-candidate.json"):
   player.global_position=vehicle.to_global(Vector3(-2.70,.07,-.45));player.set_orientation(vehicle.rotation.y-PI*.5,-.14)
  create_hud()
func box(size:Vector3,pos:Vector3,m:Material,collide:bool)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;n.mesh=b;n.material_override=m;n.position=pos;add_child(n)
 if collide:
  var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;cs.shape=sh;cs.position=pos;body.add_child(cs);add_child(body)
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func action(name:String,hold:int=3)->void:
 Input.action_press(name);await frames(hold);Input.action_release(name);await frames(3)
func record(tag:String)->void:
 route.append({"step":tag,"state":vehicle.state(),"wheel_total_rad":vehicle.wheel_total.duplicate(true),"collisions":vehicle.collisions});print("TRACTOR_ROUTE ",tag," ",vehicle.global_position," yaw=",vehicle.rotation.y," speed=",vehicle.actual_driven_speed)
func assert_driver_contacts(max_wrist:float)->void:
 for side in ["L","R"]:
  var c:Dictionary=vehicle.seated_driver.contacts[side]
  if c.actual_wrist_error_m>=max_wrist or c.actual_ankle_error_m>=.018:
   push_error("Driver contact residual "+str(c));get_tree().quit(1);return
func audio_measure()->Dictionary:
 if audio_probe==null:return {}
 var data:=audio_probe.get_buffer(audio_probe.get_frames_available());var peak:=0.0;var rms:=0.0
 for v in data:peak=maxf(peak,maxf(absf(v.x),absf(v.y)));rms+=(v.x*v.x+v.y*v.y)*.5
 return {"frames":data.size(),"peak_dbfs":linear_to_db(maxf(.000001,peak)),"rms_dbfs":linear_to_db(maxf(.000001,sqrt(rms/maxi(1,data.size()))))}
func test_drive()->void:
 await frames(18)
 if player.focused_interactable!=vehicle.seat_target:push_error("Actual mount raycast missed: "+str(player.focused_interactable));get_tree().quit(1);return
 await action("interact");await frames(30);assert(vehicle.has_driver() and not player.control_enabled and not vehicle.engine_running);record("actual-E-mount");assert_driver_contacts(.07)
 if rendered:
  await shot("mounted-third-person");await cab_side_view()
 var init:Vector3=vehicle.global_position;await action("forward",50);assert(Vector2(vehicle.global_position.x-init.x,vehicle.global_position.z-init.z).length()<.03);record("throttle-engine-off-no-motion")
 await action("vehicle_engine");assert(vehicle.engine_running and vehicle.engine.playing);record("actual-F-ignition")
 # Free drive first, away from barrier in staged negative z start position.
 vehicle.global_position=Vector3(0,.04,-10.0);vehicle.rotation.y=0;vehicle.speed=0;vehicle.velocity=Vector3.ZERO;await frames(8);record("free-drive-setup-only")
 if audio_probe:audio_probe.clear_buffer()
 Input.action_press("forward");await frames(115);record("actual-throttle")
 assert(vehicle.global_position.z>-7.6 and vehicle.actual_driven_speed>1.0 and vehicle.wheel_total.wheel_FL>1.0)
 var preturn:float=vehicle.rotation.y;Input.action_press("right");await frames(70);Input.action_release("right");record("actual-steering");assert(absf(vehicle.rotation.y-preturn)>.25 and vehicle.global_position.x>.35);assert_driver_contacts(.09);assert(vehicle.steering_wheel.quaternion.angle_to(Quaternion(TractorA18SeatedDriver.WHEEL_AXIS,vehicle.steering_wheel_angle))<.007)
 var on_audio:=audio_measure();print("TRACTOR_AUDIO_DRIVE_SAMPLE ",on_audio);await action("vehicle_view");assert(not vehicle.third_person)
 if rendered:await shot("driver-first-person")
 # Actual E while moving must not dismount.
 await action("interact");assert(vehicle.has_driver());record("exit-rejected-while-moving")
 Input.action_release("forward");await frames(125);assert(absf(vehicle.actual_driven_speed)<.10);record("brake-to-stop")
 var reverse_origin:=vehicle.global_position;var rev_wheel:float=vehicle.wheel_total.wheel_RL;await action("back",65);assert(vehicle.global_position.distance_to(reverse_origin)>.35 and vehicle.wheel_total.wheel_RL<rev_wheel);await frames(60);record("reverse-and-stop")
 await action("vehicle_view");assert(vehicle.third_person)
 # Explicit new start for obstacle test; actual input afterwards.
 vehicle.global_position=Vector3(0,.05,0);vehicle.rotation.y=0.;vehicle.speed=0;vehicle.steer=0;vehicle.velocity=Vector3.ZERO;await frames(12);record("barrier-setup-only")
 Input.action_press("forward");await frames(245);var blocked_z:float=vehicle.global_position.z;var spin_before:float=vehicle.wheel_total.wheel_FL;var collisions_before:int=vehicle.collisions;await frames(70);var spin_delta:float=absf(vehicle.wheel_total.wheel_FL-spin_before);Input.action_release("forward");await frames(35)
 assert(blocked_z>3.3 and blocked_z<3.9,"real barrier z "+str(blocked_z));assert(vehicle.collisions>=collisions_before and spin_delta<.07 and absf(vehicle.actual_driven_speed)<.12,"wheel spins while blocked");record("physical-barrier-no-false-wheel-spin")
 if rendered:await shot("barrier-third-person")
 await action("vehicle_engine");assert(not vehicle.engine_running and not vehicle.engine.playing)
 await frames(12) # Let already mixed audio buffers settle after motor stop.
 if audio_probe:audio_probe.clear_buffer()
 await frames(42);var off_audio:=audio_measure()
 if rendered:
  print("TRACTOR_AUDIO_ON_OFF ",on_audio," ",off_audio," bus ",vehicle.engine.bus," length ",vehicle.engine.stream.get_length())
  if on_audio.get("peak_dbfs",-120)<-65 or off_audio.get("peak_dbfs",0)>-70:push_error("Native audio on/off failed");get_tree().quit(1);return
 await action("interact");assert(not vehicle.has_driver() and player.control_enabled and player.collision_layer==2);record("actual-E-safe-exit")
 if rendered:await shot("exited-first-person")
 var path:="user://tractor-a18-qa.json";var saved_pos:=vehicle.global_position;var saved_odo:=vehicle.odometer;assert(vehicle.save_parked(path));vehicle.global_position=Vector3(-4,.1,-4);assert(vehicle.load_parked(path));assert(vehicle.global_position.distance_to(saved_pos)<.001 and is_equal_approx(vehicle.odometer,saved_odo) and not vehicle.engine_running and not vehicle.has_driver());assert(not vehicle.restore_parked({"version":1,"position":[999,0,0],"yaw":0,"odometer":0}));record("disk-parked-roundtrip")
 var data:Dictionary={"disk_parked_roundtrip":true,"wheelbase_m":FarmTractorA18.WHEELBASE,"source_front_radius_m":.562,"source_rear_radius_m":.81,"actual_route":route,"barrier_z":blocked_z,"blocked_wheel_spin_rad":spin_delta,"engine_audio_on":on_audio,"engine_audio_off":off_audio,"rendered":rendered,"views":metrics,"limitations":"Kinematic bicycle controller, not a suspension/differential/terrain traction simulator. Separate nonproduction candidate; Android unqualified."}
 var f:=FileAccess.open(output_dir.path_join("native-route.json" if rendered else "headless-route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(data,"\t"));f.close();print("TRACTOR_A18_DRIVE_OK steps=",route.size()," barrier_z=",blocked_z," wheel_stopped_rad=",spin_delta);get_tree().quit()
func shot(name:String)->void:
 for i in range(10):await RenderingServer.frame_post_draw
 var start:=Time.get_ticks_usec()
 for i in range(30):await RenderingServer.frame_post_draw
 var fps:=30.0/maxf(.001,float(Time.get_ticks_usec()-start)/1000000);var im:=get_viewport().get_texture().get_image();assert(im.save_png(output_dir.path_join(name+".png"))==OK);metrics[name]={"fps_mean":fps,"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"width":im.get_width(),"height":im.get_height()};print("TRACTOR_VIEW ",name," ",metrics[name])

func cab_side_view()->void:
 var view:=Camera3D.new();add_child(view);view.fov=45;view.position=vehicle.to_global(Vector3(3.2,2.4,-.1));view.look_at(vehicle.to_global(Vector3(0,1.99,-.68)));view.make_current();await shot("seated-side-cab");vehicle.set_view(true);view.queue_free()

func create_hud()->void:
 hud=TractorA18HUD.new();hud.vehicle=vehicle;hud.player=player;add_child(hud)
func click(b:Button)->void:
 var c:=b.get_global_rect().get_center();var move:=InputEventMouseMotion.new();move.position=c;move.global_position=c;get_viewport().push_input(move,true);var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_LEFT;press.button_mask=MOUSE_BUTTON_MASK_LEFT;press.position=c;press.global_position=c;press.pressed=true;get_viewport().push_input(press,true);await frames(2);var release:=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_LEFT;release.position=c;release.global_position=c;release.pressed=false;get_viewport().push_input(release,true);await frames(6)
func touch(at:Vector2,index:int,pressed:bool)->void:
 var e:=InputEventScreenTouch.new();e.position=at;e.index=index;e.pressed=pressed;get_viewport().push_input(e,true)
func hud_qa()->void:
 create_hud();await frames(12);assert(player.focused_interactable==vehicle.seat_target);await click(hud.action);assert(vehicle.has_driver());await click(hud.ignition);assert(vehicle.engine_running)
 vehicle.global_position=Vector3(0,.04,-10.0);vehicle.rotation.y=0.;await frames(20)
 var a:Vector2=hud.drive_buttons.forward.position+Vector2(44,39);var b:Vector2=hud.drive_buttons.right.position+Vector2(44,39);var start:=vehicle.global_position;touch(a,0,true);touch(b,1,true);await frames(80);print("TRACTOR_TOUCH_INPUT ",Input.is_action_pressed("forward")," ",Input.is_action_pressed("right")," position ",vehicle.global_position," steer ",vehicle.steer)
 if vehicle.global_position.distance_to(start)<.35 or absf(vehicle.rotation.y)<.05:push_error("Native simultaneous touch actions did not drive/steer");get_tree().quit(1);return
 touch(a,0,false);touch(b,1,false);await frames(85);assert(not Input.is_action_pressed("forward") and not Input.is_action_pressed("right"));await click(hud.pov);assert(not vehicle.third_person)
 var drag:=InputEventScreenDrag.new();drag.index=2;drag.position=Vector2(760,220);drag.relative=Vector2(80,-15);get_viewport().push_input(drag,true);await frames(5);assert(absf(vehicle.view_yaw)>.12)
 await shot("wide-hud-first-person");hud.toggle_pause();var pos:Vector3=vehicle.global_position;await get_tree().create_timer(.4,true).timeout;assert(vehicle.global_position==pos);await shot("wide-pause");hud.toggle_pause();await click(hud.ignition);assert(not vehicle.engine_running);await click(hud.action);assert(not vehicle.has_driver())
 var f:=FileAccess.open(output_dir.path_join("hud-metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_gui_click":true,"two_simultaneous_screen_touch_events":true,"touch_release":true,"camera_drag":true,"ignition_and_exit":true,"desktop_wide_proxy_not_android":true,"views":metrics},"\t"));f.close();print("TRACTOR_HUD_OK real GUI and simultaneous touch event, camera drag");get_tree().quit()
