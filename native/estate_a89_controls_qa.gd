extends "res://estate_a89_controls_candidate.gd"
## Native actual-world keyboard and synthetic Android touch QA; isolated saves/settings.
var qa_out:String=""
var keyboard_proof:Dictionary={}
func _ready()->void:
 assert("--a89-controls-qa" in OS.get_cmdline_user_args())
 GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false;GameState.resume_requested=false
 if not "--a89-restart-read" in OS.get_cmdline_user_args():GameState.write_json(control_path(),{})
 await super._ready()
 qa_out=ProjectSettings.globalize_path("res://../qa/quality/M6/controls-a89/"+("mobile-synthetic" if use_mobile_hud() else "windows"))
 DirAccess.make_dir_recursive_absolute(qa_out)
 call_deferred("run_controls")
func ticks(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func settle(n:int=6)->void:
 for i in range(n):await get_tree().process_frame
func key_event(k:int,down:bool)->void:
 var ev:=InputEventKey.new();ev.physical_keycode=k;ev.keycode=k;ev.pressed=down;Input.parse_input_event(ev)
func tap_key(k:int)->void:
 key_event(k,true);await ticks(3);key_event(k,false);await ticks(4)
func mouse_click(p:Vector2)->void:
 var v:=get_viewport();var motion:=InputEventMouseMotion.new();motion.position=p;motion.global_position=p;v.push_input(motion,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;v.push_input(e,true);await get_tree().process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;v.push_input(e,true);await settle()
func click_button(b:Button)->void:
 assert(b and b.is_visible_in_tree());await settle();await mouse_click(b.get_global_rect().get_center())
func find_btn(root:Node,text:String)->Button:
 for b in root.find_children("*","Button",true,false):
  if b.text==text and b.is_visible_in_tree():return b
 return null
func screenshot(tag:String)->void:
 if DisplayServer.get_name()=="headless":return
 for i in range(2):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image();assert(im.save_png(qa_out.path_join(tag+".png"))==OK)
func touch_event(id:int,p:Vector2,down:bool)->void:
 var ev:=InputEventScreenTouch.new();ev.index=id;ev.position=p;ev.pressed=down;get_viewport().push_input(ev,true)
func tap_touch84(b:Button,id:int)->void:
 assert(b and b.is_visible_in_tree())
 var p:=b.get_global_rect().get_center()
 touch_event(id,p,true);await ticks(2);touch_event(id,p,false);await settle()
func mobile_bag_test()->void:
 assert(mobile84 and router84)
 mobile84.allow_qa=true;mobile84.set_synthetic_safe_area(Rect2(0,0,2400,1080),Rect2(100,20,2220,1040));await settle(8)
 var view:=get_viewport().get_visible_rect();var e:=mobile84.safe_edges
 var safe:=Rect2(view.position+Vector2(e.left,e.top),view.size-Vector2(e.left+e.right,e.top+e.bottom))
 for b in mobile84.touch_buttons:
  if b.is_visible_in_tree():assert(safe.grow(1.).encloses(b.get_global_rect()),"mobile control outside synthetic safe rect")
 await screenshot("mobile-hud-safe-actual")
 var was:bool=player.third_person
 await tap_touch84(pov_button,8);assert(player.third_person!=was)
 await tap_touch84(pov_button,9);assert(player.third_person==was)
 await tap_touch84(run_button,10);assert(player.mobile_run)
 await tap_touch84(run_button,11);assert(not player.mobile_run)
 await tap_touch84(find_btn(overlay_root,"Map"),12);assert(map_ui.visible and not player.control_enabled)
 await click_button(find_btn(map_ui,"Close"));assert(not map_ui.visible and player.control_enabled)
 await tap_touch84(shortcuts89.bag_button,3)
 assert(shortcuts89.menu_panel.visible and shortcuts89.panel_kind=="inventory" and not player.control_enabled)
 await screenshot("mobile-bag-actual")
 await click_button(find_btn(shortcuts89.menu_panel,"Close"));assert(not shortcuts89.menu_panel.visible and player.control_enabled)
 await tap_touch84(find_btn(overlay_root,"Pause"),4);assert(pause_ui.visible)
 await click_button(shortcuts89.settings_button);assert(shortcuts89.panel_kind=="controls" and shortcuts89.menu_panel.visible)
 await screenshot("mobile-controls-actual")
 await click_button(find_btn(shortcuts89.menu_panel,"Close"));assert(pause_ui.visible);await click_button(find_btn(pause_ui,"Resume"));assert(player.control_enabled)
 # Existing on-foot touch movement and a routed second finger Jump, same
 # actual A86 actor. No InputMap synthetic action or player transform mutation.
 var origin:Vector2=mobile84.new_joystick.origin();var j:=find_btn(overlay_root,"Jump");assert(j and player.is_on_floor())
 touch_event(0,origin,true)
 var drag:=InputEventScreenDrag.new();drag.index=0;drag.position=origin+Vector2(0,70);drag.relative=Vector2(0,70);get_viewport().push_input(drag,true);await ticks(4)
 assert(player.touch_move_id==0 and player.touch_move.length()>.7)
 var begin:Vector3=player.global_position;var jp:=j.get_global_rect().get_center()
 touch_event(1,jp,true);await ticks(2);assert(player.touch_move_id==0 and player.touch_look_id==-1);touch_event(1,jp,false)
 var rise:float=0.;var air:bool=false
 for i in range(180):
  await get_tree().physics_frame;rise=maxf(rise,player.global_position.y-begin.y)
  if not player.is_on_floor():air=true
  if air and player.is_on_floor():break
 var motion:=Vector2(player.global_position.x-begin.x,player.global_position.z-begin.z).length()
 touch_event(0,origin,false);await ticks(3)
 assert(air and rise>.2 and motion>.25 and player.is_on_floor() and player.touch_move_id==-1 and not Input.is_action_pressed("jump"))
 mobile84.clear_synthetic_safe_area()
 keyboard_proof={"synthetic_touch_bag_pause_guide":true,"synthetic_touch_map_pov_run":true,"movement_during_jump_m":motion,"jump_peak_m":rise,"router":router84.metrics(),"physical_android":false}
func keyboard_test()->void:
 assert(not use_mobile_hud() and shortcuts89.profile.keys==shortcuts89.profile.DEFAULTS)
 # Real OS-key events fed through Input.parse_input_event, not Input.action_press.
 await tap_key(KEY_M);assert(map_ui.visible and not player.control_enabled)
 await tap_key(KEY_M);assert(not map_ui.visible and player.control_enabled)
 await tap_key(KEY_M);await tap_key(KEY_ESCAPE);assert(not map_ui.visible and not pause_ui.visible and player.control_enabled)
 await tap_key(KEY_ESCAPE);assert(pause_ui.visible and not player.control_enabled)
 await tap_key(KEY_ESCAPE);assert(not pause_ui.visible and player.control_enabled)
 var was:bool=player.third_person;await tap_key(KEY_V);assert(player.third_person!=was);await tap_key(KEY_V);assert(player.third_person==was)
 await tap_key(KEY_F2);assert(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
 if DisplayServer.get_name()!="headless":
  await mouse_click(get_viewport().get_visible_rect().get_center());assert(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED)
  await tap_key(KEY_F2);assert(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
 await tap_key(KEY_TAB);assert(shortcuts89.menu_panel.visible and shortcuts89.panel_kind=="inventory" and not player.control_enabled)
 await screenshot("windows-empty-bag");await tap_key(KEY_ESCAPE);assert(player.control_enabled)
 await tap_key(KEY_F1);assert(shortcuts89.menu_panel.visible and shortcuts89.panel_kind=="controls")
 await screenshot("windows-controls")
 # Actual clickable binding row; reject conflict, then accept a free physical key.
 var button:Button=shortcuts89.key_buttons["equip_toggle"];var scroll:ScrollContainer=button.get_parent().get_parent();scroll.ensure_control_visible(button);await settle()
 await click_button(button);assert(shortcuts89.capture_action=="equip_toggle");await tap_key(KEY_E)
 assert(shortcuts89.profile.key_for("equip_toggle")==KEY_Q and not shortcuts89.profile.last_error.is_empty())
 await click_button(button);await tap_key(KEY_X);assert(shortcuts89.profile.key_for("equip_toggle")==KEY_X and GameState.read_json(control_path()).keyboard.equip_toggle==KEY_X)
 assert(shortcuts89.profile.text_for("equip_toggle")=="X")
 await tap_key(KEY_ESCAPE);assert(not shortcuts89.menu_panel.visible and player.control_enabled)
 # Actual movement keyboard action states through Input singleton.
 var begin:=player.global_position;key_event(KEY_S,true);await ticks(24);assert(Input.is_action_pressed("back"));key_event(KEY_S,false);await ticks(10)
 var walked:float=begin.distance_to(player.global_position);assert(walked>.15)
 var run_begin:=player.global_position;key_event(KEY_SHIFT,true);key_event(KEY_W,true);await ticks(24);assert(Input.is_action_pressed("run"));key_event(KEY_W,false);key_event(KEY_SHIFT,false);await ticks(10)
 var ran:float=run_begin.distance_to(player.global_position);assert(ran>walked)
 var initial_y:float=player.global_position.y;key_event(KEY_SPACE,true);await ticks(3);key_event(KEY_SPACE,false);var jump_peak:float=0.;var airborne:bool=false
 for i in range(160):
  await get_tree().physics_frame;jump_peak=maxf(jump_peak,player.global_position.y-initial_y)
  if not player.is_on_floor():airborne=true
  if airborne and player.is_on_floor():break
 assert(airborne and jump_peak>.2 and player.is_on_floor())
 # Real A86 tool pickups through existing focus ray and actual keyboard E.
 await walk_a30(home_target(3.9,15.),"controls garden");await walk_a30(home_target(3.35,11.7),"controls ramp");await walk_a30(home_target(3.35,10.14),"controls deck");await walk_a30(home_target(2.5,11.4),"controls bench")
 await aim_a30(home.tool_can.global_position+Vector3.UP*home.tool_can.bounds.size.y*.53);assert(player.focused_interactable==home.tool_can);await tap_key(KEY_E);assert("watering-can" in candidate_inventory.slots())
 await aim_a30(home.tool_bucket.global_position+Vector3.UP*home.tool_bucket.bounds.size.y*.53);assert(player.focused_interactable==home.tool_bucket);await tap_key(KEY_E);assert("wooden-bucket" in candidate_inventory.slots())
 await tap_key(KEY_Q);assert(candidate_inventory.equipped.is_empty(),"old binding remained active")
 await tap_key(KEY_X);assert(candidate_inventory.equipped=="watering-can");await ticks(30)
 var grip:Dictionary=player.call("grip_metrics");assert(grip.active and grip.wrist_handle_attachment_error_m<.002)
 await tap_key(KEY_R);assert(candidate_inventory.equipped=="wooden-bucket")
 await tap_key(KEY_R);assert(candidate_inventory.equipped=="watering-can")
 await tap_key(KEY_TAB);assert(shortcuts89.panel_kind=="inventory" and shortcuts89.menu_panel.visible)
 await screenshot("windows-actual-two-items-bag");await tap_key(KEY_ESCAPE)
 await tap_key(KEY_G);assert(candidate_inventory.equipped.is_empty() and not ("watering-can" in candidate_inventory.slots()))
 if not "--a89-restart-write" in OS.get_cmdline_user_args():
  await tap_key(KEY_F1);await click_button(find_btn(shortcuts89.menu_panel,"Reset defaults"));assert(shortcuts89.profile.keys==shortcuts89.profile.DEFAULTS)
  await tap_key(KEY_ESCAPE)
 else:assert(shortcuts89.profile.key_for("equip_toggle")==KEY_X)
 keyboard_proof={"real_key_events":true,"walk_m":walked,"run_m":ran,"jump_peak_m":jump_peak,"view":true,"map_close":true,"pause_close":true,"mouse_capture_release":DisplayServer.get_name()!="headless","actual_two_pickups":true,"rebinding_old_key_disabled":true,"conflict_rejected":true,"actual_equip_next_drop":true,"reset_defaults":not "--a89-restart-write" in OS.get_cmdline_user_args(),"actual_A86_grip":grip,"fixed_ui_shortcuts":shortcuts89.routed}
func run_controls()->void:
 await settle(12)
 if "--a89-restart-read" in OS.get_cmdline_user_args():
  assert(shortcuts89.profile.key_for("equip_toggle")==KEY_X)
  key_event(KEY_X,true);await ticks(2);assert(Input.is_action_pressed("equip_toggle"));key_event(KEY_X,false);await ticks(3)
  key_event(KEY_Q,true);await ticks(2);assert(not Input.is_action_pressed("equip_toggle"));key_event(KEY_Q,false)
  await tap_key(KEY_F1);await click_button(find_btn(shortcuts89.menu_panel,"Reset defaults"));assert(shortcuts89.profile.keys==shortcuts89.profile.DEFAULTS);await tap_key(KEY_ESCAPE)
  var restart_proof:Dictionary={"actual_world_restart_loaded_remap":true,"old_key_inactive":true,"reset_persisted":GameState.read_json(control_path()).keyboard.equip_toggle==KEY_Q}
  if use_mobile_hud():
   await mobile_bag_test();keyboard_proof.merge(restart_proof,true)
  else:keyboard_proof=restart_proof
 elif use_mobile_hud():await mobile_bag_test()
 else:await keyboard_test()
 keyboard_proof["player_control_restored"]=player.control_enabled
 keyboard_proof["render_scale"]=get_viewport().scaling_3d_scale
 keyboard_proof["native"]=DisplayServer.get_name()!="headless"
 var f:=FileAccess.open(qa_out.path_join("controls-proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify(keyboard_proof,"\t"));f.close()
 print("A89_ACTUAL_CONTROLS_PASS ",keyboard_proof);get_tree().quit()
