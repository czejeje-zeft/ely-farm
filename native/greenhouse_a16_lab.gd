extends Node3D
## Isolated native greenhouse interaction and look-development candidate.
var gh:GreenhouseA16Builder
var player:EstatePlayer
var camera:Camera3D
var output_dir:String
var rendered:bool
var route:Array=[]
var metrics:Dictionary={}
var hud_status:Label
var focus_label:Label
var hud:CanvasLayer
var hud_action:Button
var pause_panel:PanelContainer
const PLAYER_SAVE:="user://greenhouse-a16-candidate.json"
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless"
 output_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/greenhouse-a16");DirAccess.make_dir_recursive_absolute(output_dir)
 var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.85;sky.sky_material=pm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#dce5db");e.ambient_light_energy=.56;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=e;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-51,-28,0);sun.light_color=Color("#f7f4eb");sun.light_energy=.40;sun.shadow_enabled=true;sun.directional_shadow_max_distance=35;add_child(sun)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_2X
 gh=GreenhouseA16Builder.new();add_child(gh);gh.build(rendered and "--greenhouse-plants" in OS.get_cmdline_user_args())
 player=EstatePlayer.new();player.position=Vector3(0,.16,14);player.interaction_enabled=true;add_child(player);player.set_orientation(0,-.05)
 camera=Camera3D.new();camera.fov=62;camera.near=.025;camera.far=90;add_child(camera)
 if "--greenhouse-hud-qa" in OS.get_cmdline_user_args():call_deferred("hud_qa")
 elif "--greenhouse-play" not in OS.get_cmdline_user_args():call_deferred("test_route")
 else:
  gh.load_snapshot(PLAYER_SAVE);create_hud()
func position2()->Vector2:return Vector2(player.position.x,player.position.z)
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func go(x:float,z:float,tag:String)->void:
 var goal:=Vector2(x,z);var i:=0
 while position2().distance_to(goal)>.17 and i<650:
  var delta:=goal-position2();player.set_orientation(atan2(-delta.x,-delta.y),-.06)
  Input.action_press("forward");await get_tree().physics_frame;i+=1
 Input.action_release("forward");player.velocity.x=0;player.velocity.z=0
 if position2().distance_to(goal)>=.25:
  push_error("blocked "+tag+" "+str(position2()));get_tree().quit(1);return
 route.append({"step":tag,"actual_position":[player.position.x,player.position.y,player.position.z],"frames":i});print("GREENHOUSE_ROUTE ",tag," ",position2())
func interact(target:EstateInteractable,yaw:float,pitch:float,button:bool=false)->void:
 player.set_orientation(yaw,pitch);await frames(6)
 if player.focused_interactable!=target:
  push_error("focus mismatch "+str(player.focused_interactable)+" vs "+target.name);get_tree().quit(1);return
 if button:player.queue_interact()
 else:Input.action_press("interact");await frames(3);Input.action_release("interact")
 await frames(65)
 route.append({"interaction":target.name,"actual_E":not button,"actual_button_queue":button,"state":target.state()})
func test_route()->void:
 await frames(10)
 Input.action_press("forward");await frames(70);Input.action_release("forward");player.velocity=Vector3.ZERO
 var blocked:float=player.position.z;assert(blocked>12.78 and blocked<13.05,"front collision "+str(blocked))
 await go(.25,13.55,"front-clear");await interact(gh.door_front,0,-.04);assert(gh.door_front.opened and not gh.door_front.moving)
 await go(0,11.66,"front-door-traverse")
 # Close from within; reopening via real raycast at the panel pocket on the left.
 await go(-.32,11.80,"inside-door-clear")
 # Test unsafe closing with actual actor position in doorway, direct component probe.
 assert(not gh.door_front.toggle(gh.door_front.global_position+Vector3(0,0,.1)))
 # Valve is at x1.25,z11.55, physically reachable along end aisle.
 await go(.18,11.55,"valve-approach");var before:float=gh.valve.moisture
 await interact(gh.valve,-PI*.5,-.42);assert(gh.valve.active)
 await frames(180);var wet:float=gh.valve.moisture;assert(wet>before+.016)
 await interact(gh.valve,-PI*.5,-.42,true);assert(not gh.valve.active)
 assert(gh.valve.restore({"version":1,"active":false,"moisture":wet}));assert(not gh.valve.restore({"version":1,"active":false,"moisture":2.0}))
 await go(.12,10.15,"harvest-approach")
 await interact(gh.harvest,-PI*.5,-.78);assert(gh.harvest.harvested and gh.harvest.basket_count==1)
 assert(not gh.harvest.toggle(player.global_position));assert(not gh.harvest.restore({"version":1,"harvested":true,"basket_lettuce":2}))
 assert(gh.harvest.restore({"version":1,"harvested":true,"basket_lettuce":1}))
 await go(0,10.55,"main-aisle-start");await go(0,0,"mid-aisle")
 Input.action_press("right");player.set_orientation(0,0);await frames(70);Input.action_release("right");player.velocity=Vector3.ZERO
 var bed_blocked:float=player.position.x;assert(bed_blocked>.45 and bed_blocked<.79,"bed collision "+str(bed_blocked))
 await go(0,0,"bed-return");await go(.25,-11.7,"rear-approach");await interact(gh.door_back,0,-.04);assert(gh.door_back.opened)
 await go(0,-13.4,"rear-door-traverse")
 # Close and reopen using mobile-button queue same player controller: look toward right leaf pocket.
 await go(1.34,-13.35,"rear-door-pocket")
 await interact(gh.door_back,PI,-.05,true);assert(not gh.door_back.opened and not gh.door_back.moving)
 # State roundtrip is separate from actual traversal.
 assert(gh.door_back.restore({"version":1,"open":false}));assert(not gh.door_back.restore({"version":1,"open":"yes"}));assert(not gh.door_back.opened)
 # Actual candidate disk roundtrip; QA filename is separate from player saves.
 var qapath:="user://greenhouse-a16-qa.json";var saved:=gh.snapshot();assert(gh.save_snapshot(qapath))
 assert(gh.harvest.restore({"version":1,"harvested":false,"basket_lettuce":0}));assert(gh.load_snapshot(qapath));assert(gh.harvest.harvested and gh.harvest.basket_count==1)
 var bad:Dictionary=saved.duplicate(true);bad.harvest.basket_lettuce=3;bad.front.open=false;var before_restore:=gh.snapshot();assert(not gh.restore_snapshot(bad));assert(gh.snapshot()==before_restore)
 var result:Dictionary={"canonical_first_bay":[70,75,10,25],"total_canonical_bays":4,"clear_entrance_m":[1.8,2.2],"beds":gh.beds,"crop_instances":gh.plant_instances,"plant_batches":gh.plant_batches,"front_closed_z":blocked,"bed_blocked_x":bed_blocked,"moisture_before":before,"moisture_after":wet,"harvest":gh.harvest.state(),"disk_roundtrip":true,"invalid_snapshot_transaction_rejected":true,"actual_route":route,"rendered":rendered,"limitations":"One of four unchanged footprint bays; conceptual irrigated crop layout and gameplay moisture, not horticultural/structure design certification. Separate nonshipping candidate."}
 if rendered:
  player.set_control(false);await pictures();result["views"]=metrics
 var f:=FileAccess.open(output_dir.path_join("native-route.json" if rendered else "headless-route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close()
 print("GREENHOUSE_A16_ROUTE_OK beds=",gh.beds.size()," plants=",gh.plant_instances," wet=",wet," route=",route.size());get_tree().quit()
func pictures()->void:
 camera.make_current()
 gh.door_front.restore({"version":1,"open":false})
 for view in [["exterior",Vector3(7,3.1,17),Vector3(0,2,3)],["front-door",Vector3(2.3,1.72,15.8),Vector3(0,1.1,12.5)],["main-aisle",Vector3(0,1.72,10.4),Vector3(0,1.0,-4)],["cultivation-bed",Vector3(-.45,1.31,2.2),Vector3(-2.5,.65,.3)],["crop-macro",Vector3(-2.45,.91,-1),Vector3(-3.46,.52,-1.4)],["irrigation",Vector3(.3,1.7,12.1),Vector3(1.3,1.02,11.3)],["truss",Vector3(0,1.7,2),Vector3(2.5,3.36,-2)]]:
  camera.position=view[1];camera.look_at(view[2]);await capture(view[0])
  if view[0]=="front-door":gh.door_front.restore({"version":1,"open":true})
func capture(name:String)->void:
 for i in range(12):await RenderingServer.frame_post_draw
 var t:=Time.get_ticks_usec()
 for i in range(36):await RenderingServer.frame_post_draw
 var fps:=36.0/maxf(.001,float(Time.get_ticks_usec()-t)/1000000)
 var im:=get_viewport().get_texture().get_image();assert(im.save_png(output_dir.path_join(name+".png"))==OK)
 metrics[name]={"fps_mean":fps,"triangles_rendered":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"width":im.get_width(),"height":im.get_height()};print("GREENHOUSE_A16_VIEW ",name," ",metrics[name])

func create_hud()->void:
 hud=CanvasLayer.new();hud.process_mode=Node.PROCESS_MODE_ALWAYS;add_child(hud)
 var root:=Control.new();hud.add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var panel:=PanelContainer.new();root.add_child(panel);panel.position=Vector2(22,18);panel.custom_minimum_size=Vector2(294,104)
 var column:=VBoxContainer.new();panel.add_child(column);var title:=Label.new();title.text="ELY FARM / GREENHOUSE";column.add_child(title)
 hud_status=Label.new();column.add_child(hud_status);var instructions:=Label.new();instructions.text="WASD / drag to walk • V: POV • E: interact";column.add_child(instructions)
 var cross:=Label.new();root.add_child(cross);cross.text="+";cross.add_theme_font_size_override("font_size",24);cross.set_anchors_preset(Control.PRESET_CENTER);cross.offset_left=-8;cross.offset_top=-14;cross.offset_right=8;cross.offset_bottom=14;cross.mouse_filter=Control.MOUSE_FILTER_IGNORE
 focus_label=Label.new();root.add_child(focus_label);focus_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM);focus_label.offset_left=-145;focus_label.offset_top=-146;focus_label.offset_right=145;focus_label.offset_bottom=-102;focus_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 hud_action=Button.new();hud_action.text="INTERACT";root.add_child(hud_action);hud_action.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);hud_action.offset_left=-154;hud_action.offset_top=-86;hud_action.offset_right=-24;hud_action.offset_bottom=-26;hud_action.pressed.connect(player.queue_interact)
 var pov:=Button.new();pov.text="POV";root.add_child(pov);pov.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);pov.offset_left=-258;pov.offset_top=-86;pov.offset_right=-168;pov.offset_bottom=-26;pov.pressed.connect(func():player.set_pov(not player.third_person))
 var pause:=Button.new();pause.text="II";root.add_child(pause);pause.set_anchors_preset(Control.PRESET_TOP_RIGHT);pause.offset_left=-80;pause.offset_top=18;pause.offset_right=-24;pause.offset_bottom=74;pause.pressed.connect(toggle_pause)
 pause_panel=PanelContainer.new();root.add_child(pause_panel);pause_panel.set_anchors_preset(Control.PRESET_CENTER);pause_panel.offset_left=-160;pause_panel.offset_top=-100;pause_panel.offset_right=160;pause_panel.offset_bottom=100;var list:=VBoxContainer.new();pause_panel.add_child(list);var msg:=Label.new();msg.text="  PAUSED / GREENHOUSE CANDIDATE  ";list.add_child(msg);var resume:=Button.new();resume.text="Resume";list.add_child(resume);resume.pressed.connect(toggle_pause);var save:=Button.new();save.text="Save candidate state";list.add_child(save);save.pressed.connect(func():save.text="Saved" if gh.save_snapshot(PLAYER_SAVE) else "Save failed");var exit:=Button.new();exit.text="Return to title";list.add_child(exit);exit.pressed.connect(func():get_tree().paused=false;get_tree().change_scene_to_file("res://menu.tscn"));pause_panel.hide()
 player.interaction_focus_changed.connect(func(t):focus_label.text=t)
 player.pause_requested.connect(toggle_pause)
func toggle_pause()->void:
 var paused:=not get_tree().paused
 if paused:player.set_control(false)
 get_tree().paused=paused;pause_panel.visible=paused
 if not paused:player.set_control(true)
func _process(_dt:float)->void:
 if is_instance_valid(hud_status):hud_status.text="Irrigation: %s | Bed moisture: %d%%\nBasket: %d lettuce"%["ON" if gh.valve.active else "OFF",roundi(gh.valve.moisture*100.),gh.harvest.basket_count]
func hud_qa()->void:
 # Separate UI test start position, then feed real desktop input into the
 # same button control used on mobile. Not a physical Android device test.
 create_hud();player.position=Vector3(.10,.125,11.55);player.velocity=Vector3.ZERO;player.set_orientation(-PI*.5,-.42);await frames(8)
 assert(player.focused_interactable==gh.valve)
 await capture("wide-hud-before")
 var center:=hud_action.get_global_rect().get_center();print("HUD_RECT ",hud_action.get_global_rect()," viewport ",get_viewport().get_visible_rect()," window ",get_window().size)
 var motion:=InputEventMouseMotion.new();motion.position=center;motion.global_position=center;get_viewport().push_input(motion,true)
 var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_LEFT;press.position=center;press.global_position=center;press.button_mask=MOUSE_BUTTON_MASK_LEFT;press.pressed=true;get_viewport().push_input(press,true);await frames(2)
 var release:=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_LEFT;release.position=center;release.global_position=center;release.pressed=false;get_viewport().push_input(release,true);await frames(30)
 if not gh.valve.active:push_error("UI action did not invoke irrigation");get_tree().quit(1);return
 await capture("wide-hud")
 var before:=gh.valve.moisture;toggle_pause();await get_tree().create_timer(.5,true).timeout;assert(is_equal_approx(gh.valve.moisture,before));await capture("wide-pause");toggle_pause();await frames(20);assert(gh.valve.moisture>before)
 var f:=FileAccess.open(output_dir.path_join("hud-metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"button_real_input":true,"pause_freezes_irrigation":true,"viewport_aspect":"wide desktop proxy, not Android device","metrics":metrics},"\t"));f.close();print("GREENHOUSE_HUD_OK real button event, pause, resume");get_tree().quit()
