extends Node3D
## Independent measured workshop with real native player and equipment state.
var shop:WorkshopA17Builder
var player:EstatePlayer
var camera:Camera3D
var rendered:bool
var output_dir:String
var route:Array=[]
var metrics:Dictionary={}
var capture_audio:AudioEffectCapture
var hud:CanvasLayer
var hud_status:Label
var hud_action:Button
var focus_label:Label
var pause_panel:PanelContainer
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";output_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/workshop-a17/scene");DirAccess.make_dir_recursive_absolute(output_dir)
 if rendered:
  AudioServer.add_bus();var bi:=AudioServer.bus_count-1;AudioServer.set_bus_name(bi,"WorkshopQA");capture_audio=AudioEffectCapture.new();capture_audio.buffer_length=4.;AudioServer.add_bus_effect(bi,capture_audio)
 var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.85;sky.sky_material=pm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e1e3da");e.ambient_light_energy=.45;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var world:=WorldEnvironment.new();world.environment=e;add_child(world)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-51,-28,0);sun.light_color=Color("#f5f2e9");sun.light_energy=.54;sun.shadow_enabled=true;sun.directional_shadow_max_distance=40;add_child(sun)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_2X
 shop=WorkshopA17Builder.new();add_child(shop);shop.build(rendered,"--workshop-vehicle" in OS.get_cmdline_user_args())
 player=EstatePlayer.new();player.position=Vector3(0,.17,7.6);player.interaction_enabled=true;add_child(player);player.set_orientation(0,-.05)
 camera=Camera3D.new();camera.fov=65;camera.near=.035;camera.far=80;add_child(camera)
 if "--workshop-hud-qa" in OS.get_cmdline_user_args():call_deferred("hud_qa")
 elif "--workshop-visual-only" in OS.get_cmdline_user_args():call_deferred("visual_only")
 elif "--workshop-play" not in OS.get_cmdline_user_args():call_deferred("test_route")
 else:create_hud()
func xy()->Vector2:return Vector2(player.position.x,player.position.z)
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func go(x:float,z:float,tag:String)->void:
 var goal:=Vector2(x,z);var i:=0
 while xy().distance_to(goal)>.17 and i<650:
  var d:=goal-xy();player.set_orientation(atan2(-d.x,-d.y),-.06);Input.action_press("forward");await get_tree().physics_frame;i+=1
 Input.action_release("forward");player.velocity.x=0;player.velocity.z=0
 if xy().distance_to(goal)>=.25:push_error("Blocked "+tag+" "+str(xy()));get_tree().quit(1);return
 route.append({"step":tag,"pos":[player.position.x,player.position.y,player.position.z],"physics_frames":i});print("WORKSHOP_ROUTE ",tag," ",xy())
func interact(target:EstateInteractable,yaw:float,pitch:float,wait_frames:int,button:bool=false)->void:
 player.set_orientation(yaw,pitch);await frames(6)
 if player.focused_interactable!=target:push_error("Focus mismatch "+target.name+" at "+str(xy())+" got="+str(player.focused_interactable));get_tree().quit(1);return
 if button:player.queue_interact()
 else:Input.action_press("interact");await frames(3);Input.action_release("interact")
 await frames(wait_frames);route.append({"interaction":target.name,"actual_E":not button,"actual_button_queue":button,"state":target.state()})
func sample_audio()->Dictionary:
 if capture_audio==null:return {}
 var available:=capture_audio.get_frames_available();var data:=capture_audio.get_buffer(available);var peak:=0.0;var mean:=0.0
 for v in data:peak=maxf(peak,maxf(absf(v.x),absf(v.y)));mean+=(v.x*v.x+v.y*v.y)*.5
 return {"frames":data.size(),"peak_dbfs":linear_to_db(maxf(.000001,peak)),"rms_dbfs":linear_to_db(maxf(.000001,sqrt(mean/maxi(1,data.size()))))}
func test_route()->void:
 await frames(10);Input.action_press("forward");await frames(85);Input.action_release("forward");player.velocity=Vector3.ZERO
 var closed_z:float=player.position.z;assert(closed_z>6.27 and closed_z<6.45,"shutter collision "+str(closed_z))
 await go(0,7.10,"shutter-approach");await interact(shop.shutter,0,-.04,340);assert(shop.shutter.opened and not shop.shutter.moving)
 await go(1.46,6.90,"entry-side");await go(1.65,4.95,"inside-bay")
 # Obstruction rejection uses actual actor/world coordinates in the opening.
 assert(not shop.shutter.toggle(shop.shutter.global_position+Vector3(0,0,.1)))
 await go(1.65,-3.50,"clear-service-aisle");await go(2.64,-3.50,"drill-approach")
 await interact(shop.drill,-PI*.5,-.30,85);assert(shop.drill.guard_closed and not shop.drill.motor_active and shop.drill.lid.quaternion.angle_to(Quaternion.IDENTITY)<.025)
 assert(not shop.drill.restore({"version":1,"guard_closed":false,"motor_active":true}))
 if capture_audio:capture_audio.clear_buffer()
 await interact(shop.drill,-PI*.5,-.30,110);assert(shop.drill.motor_active and shop.drill.actual_revolutions>15.0);assert(shop.drill.motor.playing)
 var on_audio:=sample_audio();var turned:float=shop.drill.actual_revolutions
 await interact(shop.drill,-PI*.5,-.30,20,true);assert(not shop.drill.motor_active and not shop.drill.motor.playing)
 var stop_rev:float=shop.drill.actual_revolutions
 if capture_audio:capture_audio.clear_buffer()
 await frames(45);assert(is_equal_approx(shop.drill.actual_revolutions,stop_rev));var off_audio:=sample_audio()
 if rendered:assert(on_audio.get("peak_dbfs",-120)>-60 and off_audio.get("peak_dbfs",0)<-70,"native bus not correctly on/off")
 await go(1.65,-3.50,"drill-return");await go(1.65,4.90,"bay-return");await go(1.70,7.40,"shutter-exit")
 await go(2.55,7.35,"control-station");await interact(shop.shutter,0,-.35,270,true);assert(not shop.shutter.opened and not shop.shutter.moving)
 # Local service-door probe, actual movement and E after explicit setup.
 player.position=Vector3(3,.145,-5.08);player.velocity=Vector3.ZERO;await frames(8);route.append({"local_probe_start":"rear-service-door","setup_only":true})
 await interact(shop.service_door,0,-.04,80);assert(shop.service_door.opened)
 await go(3,-6.95,"rear-service-exit")
 var result:Dictionary={"canonical":[336,27,10,12],"closed_shutter_z":closed_z,"real_shutter_width":4.4,"real_shutter_height":3.4,"roof_panels":shop.corrugation_panels,"props":shop.placements,"actual_drill_revolutions_before_stop":turned,"drill_audio_on":on_audio,"drill_audio_off":off_audio,"actual_route":route,"rendered":rendered,"vehicle_parked_candidate":"--workshop-vehicle" in OS.get_cmdline_user_args(),"limitations":"Independent workshop only; machine preview conceptual, not production safety or engineering certification; no actual vehicle driving yet."}
 if rendered:player.set_control(false);await pictures();result["views"]=metrics
 var f:=FileAccess.open(output_dir.path_join("native-route.json" if rendered else "headless-route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("WORKSHOP_A17_ROUTE_OK route=",route.size()," drill_rev=",turned," props=",shop.prop_count);get_tree().quit()
func pictures()->void:
 camera.make_current();shop.shutter.restore({"version":1,"open":false});shop.service_door.restore({"version":1,"open":false,"direction":-1});shop.drill.restore({"version":1,"guard_closed":false,"motor_active":false})
 for v in [["exterior",Vector3(12,4,13),Vector3(0,2,0)],["shutter-closed",Vector3(3,1.8,9.4),Vector3(0,1.9,6)],["closed-interior",Vector3(1.75,1.8,5.1),Vector3(-1.1,1.3,-1.8)],["shutter-open",Vector3(2.6,1.8,9.0),Vector3(0,1.9,3)],["service-bay",Vector3(1.75,1.8,5.1),Vector3(-1.1,1.3,-1.8)],["workbench",Vector3(1.9,1.75,2.5),Vector3(4.1,1.1,1.0)],["rack",Vector3(-2.05,1.8,3.0),Vector3(-4.4,1.1,-.4)],["drill-open",Vector3(2.18,1.72,-2.9),Vector3(3.95,1.47,-3.50)],["drill-guard-closed",Vector3(2.18,1.72,-2.9),Vector3(3.95,1.47,-3.50)],["rear-work-area",Vector3(1.05,1.9,-2.6),Vector3(-2.8,1.2,-4.5)]]:
  if v[0]=="shutter-open":shop.shutter.restore({"version":1,"open":true})
  if v[0]=="drill-guard-closed":shop.drill.restore({"version":1,"guard_closed":true,"motor_active":false})
  camera.position=v[1];camera.look_at(v[2]);await capture(v[0])
func capture(name:String)->void:
 for i in range(12):await RenderingServer.frame_post_draw
 var t:=Time.get_ticks_usec()
 for i in range(30):await RenderingServer.frame_post_draw
 var fps:=30.0/maxf(.001,float(Time.get_ticks_usec()-t)/1000000);var im:=get_viewport().get_texture().get_image();assert(im.save_png(output_dir.path_join(name+".png"))==OK);metrics[name]={"fps_mean":fps,"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"width":im.get_width(),"height":im.get_height()};print("WORKSHOP_A17_VIEW ",name," ",metrics[name])

func visual_only()->void:
 player.set_control(false);await pictures();var f:=FileAccess.open(output_dir.path_join("visual-only-metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(metrics,"\t"));f.close();get_tree().quit()
func create_hud()->void:
 hud=CanvasLayer.new();hud.process_mode=Node.PROCESS_MODE_ALWAYS;add_child(hud);var root:=Control.new();hud.add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var panel:=PanelContainer.new();root.add_child(panel);panel.position=Vector2(22,18);panel.custom_minimum_size=Vector2(285,104);var column:=VBoxContainer.new();panel.add_child(column);var title:=Label.new();title.text="ELY FARM / SERVICE WORKSHOP";column.add_child(title);hud_status=Label.new();column.add_child(hud_status);var instructions:=Label.new();instructions.text="WASD / drag to walk • E: interact";column.add_child(instructions)
 var cross:=Label.new();root.add_child(cross);cross.text="+";cross.add_theme_font_size_override("font_size",24);cross.set_anchors_preset(Control.PRESET_CENTER);cross.offset_left=-8;cross.offset_top=-14;cross.offset_right=8;cross.offset_bottom=14;cross.mouse_filter=Control.MOUSE_FILTER_IGNORE
 focus_label=Label.new();root.add_child(focus_label);focus_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM);focus_label.offset_left=-145;focus_label.offset_top=-146;focus_label.offset_right=145;focus_label.offset_bottom=-102;focus_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 hud_action=Button.new();hud_action.text="INTERACT";root.add_child(hud_action);hud_action.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);hud_action.offset_left=-154;hud_action.offset_top=-86;hud_action.offset_right=-24;hud_action.offset_bottom=-26;hud_action.pressed.connect(player.queue_interact)
 var pov:=Button.new();pov.text="POV";root.add_child(pov);pov.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);pov.offset_left=-258;pov.offset_top=-86;pov.offset_right=-168;pov.offset_bottom=-26;pov.pressed.connect(func():player.set_pov(not player.third_person))
 var pause:=Button.new();pause.text="II";root.add_child(pause);pause.set_anchors_preset(Control.PRESET_TOP_RIGHT);pause.offset_left=-80;pause.offset_top=18;pause.offset_right=-24;pause.offset_bottom=74;pause.pressed.connect(toggle_pause)
 pause_panel=PanelContainer.new();root.add_child(pause_panel);pause_panel.set_anchors_preset(Control.PRESET_CENTER);pause_panel.offset_left=-160;pause_panel.offset_top=-90;pause_panel.offset_right=160;pause_panel.offset_bottom=90;var list:=VBoxContainer.new();pause_panel.add_child(list);var title_pause:=Label.new();title_pause.text="   PAUSED / WORKSHOP CANDIDATE   ";list.add_child(title_pause);var resume:=Button.new();resume.text="Resume";list.add_child(resume);resume.pressed.connect(toggle_pause);var quit:=Button.new();quit.text="Return to title";list.add_child(quit);quit.pressed.connect(func():get_tree().paused=false;get_tree().change_scene_to_file("res://menu.tscn"));pause_panel.hide()
 player.interaction_focus_changed.connect(func(t):focus_label.text=t);player.pause_requested.connect(toggle_pause)
func toggle_pause()->void:
 var paused:=not get_tree().paused
 if paused:player.set_control(false)
 get_tree().paused=paused;pause_panel.visible=paused
 if not paused:player.set_control(true)
func _process(_dt:float)->void:
 if is_instance_valid(hud_status):hud_status.text="Shutter: %d%% | %s\nDrill guard: %s"%[roundi(shop.shutter.fraction*100.0),"MOTOR ON" if shop.drill.motor_active else "MOTOR OFF","closed" if shop.drill.guard_closed else "open"]
func hud_qa()->void:
 create_hud();player.position=Vector3(2.48,.145,-3.50);player.velocity=Vector3.ZERO;player.set_orientation(-PI*.5,-.30);await frames(8);assert(player.focused_interactable==shop.drill)
 for a in range(2):
  var center:=hud_action.get_global_rect().get_center();var motion:=InputEventMouseMotion.new();motion.position=center;motion.global_position=center;get_viewport().push_input(motion,true);var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_LEFT;press.position=center;press.global_position=center;press.button_mask=MOUSE_BUTTON_MASK_LEFT;press.pressed=true;get_viewport().push_input(press,true);await frames(2);var release:=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_LEFT;release.position=center;release.global_position=center;release.pressed=false;get_viewport().push_input(release,true);await frames(85)
 assert(shop.drill.guard_closed and shop.drill.motor_active,"actual HUD click failed")
 await capture("wide-hud");var before:float=shop.drill.actual_revolutions;toggle_pause();await get_tree().create_timer(.5,true).timeout;assert(is_equal_approx(shop.drill.actual_revolutions,before));await capture("wide-pause");toggle_pause();await frames(15);assert(shop.drill.actual_revolutions>before);shop.drill.restore({"version":1,"guard_closed":true,"motor_active":false})
 var f:=FileAccess.open(output_dir.path_join("hud-metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"real_gui_click":true,"pause_freezes_machine":true,"resume":true,"actual_device":"wide desktop proxy, not Android","views":metrics},"\t"));f.close();print("WORKSHOP_HUD_OK actual button event and pause");get_tree().quit()
