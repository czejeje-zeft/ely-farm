extends "res://estate_a78.gd"
## Actual A78 world and pause HUD; no production save/settings path.
## This test exercises real UI clicks, render policy/state and layout. It is not a performance benchmark.
const HUD_QA_SETTINGS="user://elyfarm-a78-ui-qa-settings.json"
var hud_rows:Array=[]
var preset_rows:Array=[]
var is_rendered:bool=false
var mobile_jump_proof:Dictionary={}
var safe_hud_proof:Dictionary={}
func a33_path()->String:return "user://elyfarm-a78-hud-ui-qa-save.json"
func _ready()->void:
 assert("--a78-ui-qa" in OS.get_cmdline_user_args() and settings_path()==HUD_QA_SETTINGS)
 GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false;GameState.resume_requested=false
 GameState.write_json(HUD_QA_SETTINGS,{"quality":0,"adaptive_resolution":false,"sensitivity":GameState.sensitivity})
 await super._ready()
 is_rendered=DisplayServer.get_name()!="headless"
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/mobile-a78-ui/hud-"+("native" if is_rendered else "headless"))
 DirAccess.make_dir_recursive_absolute(out_a30)
 player.set_pov(false);call_deferred("run_hud_qa")
func settle(frames:int=5)->void:
 for i in range(frames):await get_tree().process_frame
func find_ui_button(root:Node,label:String)->Button:
 for n in root.find_children("*","Button",true,false):
  if n.text==label and n.is_visible_in_tree():return n
 return null
func click_ui(b:Control)->void:
 assert(b and b.is_visible_in_tree())
 await settle(6)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var vp:=get_viewport();var p:=b.get_global_rect().get_center()
 var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;vp.push_input(m,true)
 var hovered:=vp.gui_get_hovered_control()
 print("A78_GUI_CLICK ",b.name," rect ",b.get_global_rect()," viewport ",vp.get_visible_rect()," position ",p," hovered ",hovered)
 if hovered!=b:
  var mapped:=vp.get_final_transform()*p
  m=InputEventMouseMotion.new();m.position=mapped;m.global_position=mapped;vp.push_input(m,false)
  hovered=vp.gui_get_hovered_control();print("A78_GUI_CLICK_MAPPED ",mapped," hovered ",hovered)
  if hovered==b:p=mapped
 var local_coordinates:bool=hovered!=b or p==b.get_global_rect().get_center()
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;vp.push_input(e,local_coordinates)
 await get_tree().process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;vp.push_input(e,local_coordinates);await settle()
func verify_preset(i:int,want_adaptive:bool)->void:
 var expected:Dictionary=Quality78.PRESETS[i]
 assert(GameState.quality==0 and geometry.quality==0,"render setting changed underlying Eco geometry")
 assert(GameState.render_quality==i and policy78.quality==i and policy78.adaptive==want_adaptive)
 assert(is_equal_approx(get_viewport().scaling_3d_scale,float(expected.scale)))
 assert(get_viewport().msaa_3d==int(expected.msaa))
 assert("%d%% 3D"%roundi(float(expected.scale)*100.) in quality_button.text,"scale not disclosed")
 assert(Engine.max_fps==int(expected.target_fps) and lights_a55.shadow_budget==int(expected.shadow_budget))
 assert(is_equal_approx(geometry.sun.directional_shadow_max_distance,float(expected.shadow_distance)))
 var settings_data:Dictionary=GameState.read_json(HUD_QA_SETTINGS);assert(int(settings_data.get("quality",-1))==i)
 preset_rows.append({"preset":i,"geometry_quality":geometry.quality,"adaptive_effective":policy78.adaptive,"adaptive_choice":GameState.adaptive_resolution,"actual_scale":get_viewport().scaling_3d_scale,"actual_msaa":get_viewport().msaa_3d,"frame_cap":Engine.max_fps,"shadow_distance":geometry.sun.directional_shadow_max_distance,"shadow_budget":lights_a55.shadow_budget,"pause_label":quality_button.text,"stored_quality":settings_data.quality})
 print("A78_HUD_PRESET ",i," ",quality_button.text," scale ",get_viewport().scaling_3d_scale," adaptive ",policy78.adaptive)
func capture_hud_layout(tag:String,requested:Vector2i)->void:
 var w:=get_window()
 if is_rendered and not OS.has_feature("mobile"):w.size=requested
 await settle(12)
 var view:=get_viewport().get_visible_rect();var controls:Array=[];var clipped:Array=[]
 for n in overlay_root.find_children("*","Control",true,false):
  if not n is BaseButton and not n is Slider and not n is Label:continue
  if not n.is_visible_in_tree():continue
  var r:Rect2=n.get_global_rect();controls.append({"node":n.name,"text":n.text if n is BaseButton or n is Label else "slider","rect":str(r)})
  if not view.grow(1.).encloses(r):clipped.append(str(n.name))
 assert(clipped.is_empty() and controls.size()>2,"actual world HUD controls clipped")
 if use_mobile_hud() and tag=="gameplay":
  assert(find_ui_button(overlay_root,"Run") and find_ui_button(overlay_root,"Jump"),"mobile controls missing")
 var nominal_pixels:Vector2i=Quality78.nominal_render_pixels(Vector2i(w.size),get_viewport().scaling_3d_scale)
 var row:Dictionary={"viewport_scale":get_viewport().scaling_3d_scale,"nominal_3d_pixels":str(nominal_pixels),"hud_scale_label":fps_label.text,"tag":tag,"requested_window":str(requested),"actual_window":str(w.size),"logical_viewport":str(view),"hud_bounds":str(overlay_root.get_global_rect()),"visible_controls":controls,"clipped_controls":clipped}
 if is_rendered:
  for i in range(3):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();var file:=tag+"-"+str(requested.x)+"x"+str(requested.y)+".png";assert(im.save_png(out_a30.path_join(file))==OK);row["image_size"]=str(im.get_size());row["file"]=file
  row["nominal_3d_pixels_from_render"]=str(Quality78.nominal_render_pixels(im.get_size(),get_viewport().scaling_3d_scale))
 hud_rows.append(row);print("A78_HUD_LAYOUT ",tag," ",row.logical_viewport," clipped ",clipped.size())
func verify_safe_hud()->void:
 if not use_mobile_hud():return
 # Test the proposed margins on the actual gameplay HUD container, only within
 # this QA node. Synthetic 20:9 physical cutout, not device or production proof.
 var ancestor:Node=find_ui_button(overlay_root,"Run")
 while ancestor and not ancestor is MarginContainer:ancestor=ancestor.get_parent()
 var full:=ancestor as MarginContainer
 assert(full,"HUD margin ancestor not found")
 var old:Dictionary={}
 var physical:=Rect2(0,0,2400,1080);var safe:=Rect2(100,20,2220,1040)
 var view:=get_viewport().get_visible_rect()
 var margins:Dictionary=Quality78.safe_margins(physical,safe,view.size)
 for key in ["left","right","top","bottom"]:
  old[key]=full.get_theme_constant("margin_"+key)
  full.add_theme_constant_override("margin_"+key,int(margins[key]))
 await settle(12)
 var safe_logical:=Rect2(view.position+Vector2(margins.left,margins.top),view.size-Vector2(margins.left+margins.right,margins.top+margins.bottom))
 var controls:Array=[];var clipped:Array=[]
 for n in full.find_children("*","Control",true,false):
  if not n is BaseButton and not n is Label:continue
  if not n.is_visible_in_tree():continue
  var r:Rect2=n.get_global_rect();controls.append({"text":n.text,"rect":str(r)})
  if not safe_logical.grow(1.).encloses(r):clipped.append(n.text)
 safe_hud_proof={"synthetic_cutout":true,"actual_gameplay_container":true,"physical":str(physical),"physical_safe":str(safe),"safe_logical":str(safe_logical),"controls":controls,"overflow":clipped,"margins":margins,"production_integration":false}
 if is_rendered:
  for i in range(2):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();assert(im.save_png(out_a30.path_join("gameplay-synthetic-cutout.png"))==OK)
 for key in old:full.add_theme_constant_override("margin_"+key,int(old[key]))
 await settle(5)
 print("A78_HUD_SYNTHETIC_SAFE ",safe_hud_proof)
 # Overflow in proposed margin configuration is informative, not a failure
 # of the currently shipped HUD, which has no cutout integration.
func verify_mobile_jump()->void:
 if not use_mobile_hud():return
 assert(not pause_ui.visible and player.control_enabled and player.has_method("queue_touch_jump"))
 for i in range(180):
  if player.is_on_floor():break
  await get_tree().physics_frame
 assert(player.is_on_floor(),"jump QA starts airborne")
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var jump:=find_ui_button(overlay_root,"Jump");assert(jump)
 var start_y:float=player.global_position.y
 var center:=jump.get_global_rect().get_center();var vp:=get_viewport()
 var m:=InputEventMouseMotion.new();m.position=center;m.global_position=center;vp.push_input(m,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=center;e.global_position=center;vp.push_input(e,true)
 await get_tree().process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=center;e.global_position=center;vp.push_input(e,true)
 var max_rise:float=0.;var airborne:bool=false
 for i in range(180):
  await get_tree().physics_frame
  max_rise=maxf(max_rise,player.global_position.y-start_y)
  if not player.is_on_floor():airborne=true
  if airborne and player.is_on_floor():break
 assert(airborne and max_rise>.2 and player.is_on_floor(),"actual mobile HUD button did not jump and land")
 assert(not Input.is_action_pressed("jump"),"jump action latched")
 mobile_jump_proof={"click_path":"GUI Button mouse input, not physical Android touch","max_rise_m":max_rise,"landed":player.is_on_floor(),"jump_released":not Input.is_action_pressed("jump"),"motion_transitions":player.motion_transitions.duplicate()}
 print("A78_MOBILE_JUMP_PASS ",mobile_jump_proof)
func run_hud_qa()->void:
 await settle(12)
 assert(not legacy_adaptive_scale_enabled(),"legacy resolution loop must remain disabled")
 await click_ui(find_ui_button(overlay_root,"Pause"));assert(pause_ui.visible and not player.control_enabled)
 verify_preset(0,false)
 await click_ui(quality_button);verify_preset(1,false)
 assert(not adapt78.disabled);await click_ui(adapt78);verify_preset(1,true)
 await click_ui(quality_button);verify_preset(2,false);assert(adapt78.disabled)
 await click_ui(quality_button);verify_preset(0,true)
 await click_ui(adapt78);verify_preset(0,false);assert(not GameState.adaptive_resolution)
 var sizes=[Vector2i(1280,720),Vector2i(1280,576),Vector2i(1200,600),Vector2i(1024,768)] if is_rendered and not OS.has_feature("mobile") and "--a78-ui-aspect" in OS.get_cmdline_user_args() else [get_window().size]
 for size in sizes:
  await capture_hud_layout("pause",size)
  await click_ui(find_ui_button(pause_ui,"Resume"));assert(not pause_ui.visible and player.control_enabled)
  await capture_hud_layout("gameplay",size)
  await click_ui(find_ui_button(overlay_root,"Pause"));assert(pause_ui.visible)
 await click_ui(find_ui_button(pause_ui,"Resume"))
 if is_rendered and not OS.has_feature("mobile") and "--a78-ui-aspect" in OS.get_cmdline_user_args():
  get_window().size=Vector2i(1280,576);await settle(12)
 await verify_safe_hud()
 await verify_mobile_jump()
 # Fixed-Eco actual gameplay, longer than the old two-window adaptation rule.
 var initial_clock:float=climate.absolute_minute;var start:=Time.get_ticks_msec();var frames:int=0
 while Time.get_ticks_msec()-start<6200:
  await get_tree().process_frame;frames+=1
  assert(is_equal_approx(get_viewport().scaling_3d_scale,.8),"fixed Eco silently lowered resolution")
 assert("80% 3D" in fps_label.text,"gameplay HUD scale not disclosed")
 assert(not lookdev_mode and climate.absolute_minute>initial_clock and living.agents.size()==206 and fish_school.fish.size()==60 and lights_a55.fixture_count==45 and not use_a56_facade())
 var f:=FileAccess.open(out_a30.path_join("hud-settings.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"actual_world":true,"actual_ui_clicks":true,"rendered":is_rendered,"physical_android":OS.has_feature("android"),"mobile_layout":use_mobile_hud(),"mobile_jump":mobile_jump_proof,"safe_hud":safe_hud_proof,"settings_path":HUD_QA_SETTINGS,"presets":preset_rows,"layout":hud_rows,"fixed_eco_hold_seconds":float(Time.get_ticks_msec()-start)/1000.,"frames":frames,"world_time_advanced":climate.absolute_minute-initial_clock,"animated_animals":living.agents.size(),"fish":fish_school.fish.size(),"facade":"A55 unchanged","note":"Desktop UI resize is not physical Android; no FPS inference from this settings test."},"\t"));f.close()
 print("A78_HUD_QUALITY_PASS ",preset_rows.size()," presets/checks ",hud_rows.size()," layout fixed scale hold ",frames," frames");get_tree().quit()
