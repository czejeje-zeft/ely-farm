extends "res://tree_a26_courtyard_lab.gd"
# Playable native candidate; separate save file, no production promotion.
var inv:=EstateInventory.new()
var weather:CourtyardClimateA27
var can:EstatePickup
var bucket:EstatePickup
var ui:CanvasLayer
var screen:Control
var menu:Control
var hud:Control
var pause_panel:Control
var options_panel:Control
var continue_button:Button
var new_button:Button
var save_button:Button
var save_menu_button:Button
var equip_button:Button
var interact_button:Button
var drop_button:Button
var next_button:Button
var pov_button:Button
var time_text:Label
var status_text:Label
var focus_text:Label
var inventory_text:Label
var reticle:Label
var initial_inventory:Dictionary={}
var initial_doors:Dictionary={}
var active:bool=false
var qa:bool
var save_path:String
var source_events:Array=[]
var game_spawn:Vector3
var saved_records:Dictionary={}
var ui_timer:float=0.
var settings_from_pause:bool=false
func _ready()->void:
 qa="--a27-qa" in OS.get_cmdline_user_args()
 super._ready()
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/play-"+candidate_id()+"/"+("headless" if not rendered else "wide" if "--a25-wide" in OS.get_cmdline_user_args() else "desktop"));DirAccess.make_dir_recursive_absolute(out)
 save_path="user://elyfarm-courtyard-"+candidate_id()+("-qa.json" if qa else "-save.json")
 var source:String=player_source()
 if player.human_candidate and player.human_source_path!=source:
  player.human_model.free();player.human_candidate=false;player.human_model=null;player.human_animator=null;player.motion_transitions.clear()
 if not player.human_candidate:
  var meshes:=player.avatar.find_children("*","MeshInstance3D",false,false)
  assert(meshes.size()>=2)
  player.setup_human_candidate(meshes[0],meshes[1],source)
 assert(player.human_candidate,"Candidate source human rig missing")
 configure_motion()
 if not is_instance_valid(player.sfx):
  player.sfx=EstateSFX.new();player.add_child(player.sfx)
 if OS.has_feature("mobile"):
  mobile_profile=true;get_viewport().scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR;get_viewport().scaling_3d_scale=.80
  for n in get_children():
   if n is DirectionalLight3D:n.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS;n.directional_shadow_max_distance=22.
 setup_tools()
 weather=CourtyardClimateA27.new();add_child(weather);weather.setup(self,player,house,grass_field,qa)
 initial_inventory=inv.state();initial_doors=door_states()
 game_spawn=house.at(3.35,18.2,.17)
 player.pause_requested.connect(toggle_pause);player.interaction_focus_changed.connect(func(txt):focus_text.text=txt);player.interaction_result.connect(func(txt):status_text.text=txt)
 player.inventory_updated.connect(update_hud);player.pov_changed.connect(func(_third):update_hud())
 player.surface_resolver=surface_at
 make_ui();show_menu()
 if qa:call_deferred("qa_flow")
func candidate_id()->String:
 return "a27"
func player_source()->String:
 return "res://assets/generated/human-candidates/farmer-adult-asian-animated.glb"
func configure_motion()->void:
 pass
func verify()->void:
 pass
func setup_tools()->void:
 var mat:Material=house.mats["timber"]
 house.body_box(garden,Vector3(1.45,.08,.59),house.at(1.32,10.29,.79),mat)
 for x in [.68,1.96]:
  for z in [10.05,10.53]:house.body_box(garden,Vector3(.08,.74,.08),house.at(x,z,.37),mat)
 can=EstatePickup.new();can.setup(inv,"watering-can","watering_can_metal_01",house.at(1.05,10.29,.835));garden.add_child(can)
 bucket=EstatePickup.new();bucket.setup(inv,"wooden-bucket","wooden_bucket_01",house.at(1.72,10.29,.835));garden.add_child(bucket)
 player.configure_inventory(inv)
func surface_at(pos:Vector3)->String:
 var x:float=pos.x+7.5;var z:float=pos.z+9.
 if (x>=0 and x<=7 and z>=9 and z<=11.4) or (x>=0 and x<=15 and z>=0 and z<=9) or (x>=7 and x<=15 and z>=9 and z<=18):return "wood"
 if z>=11.7 and z<=25.6 and absf(x-path_x(z))<.65:return "gravel"
 return "grass"
func style(color:Color,margin:int=12,radius:int=12)->StyleBoxFlat:
 var b:=StyleBoxFlat.new();b.bg_color=color;b.set_corner_radius_all(radius);b.content_margin_left=margin;b.content_margin_right=margin;b.content_margin_top=margin;b.content_margin_bottom=margin;b.set_border_width_all(1);b.border_color=Color(.64,.72,.58,.40);return b
func label(parent:Control,text:String,size:int,col:Color=Color("#f0eadc"))->Label:
 var l:=Label.new();l.text=text;l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",col);parent.add_child(l);return l
func button(parent:Control,txt:String,call:Callable,width:float=0.,height:float=49.)->Button:
 var b:=Button.new();b.text=txt;b.custom_minimum_size=Vector2(width,height);b.add_theme_font_size_override("font_size",17)
 b.add_theme_stylebox_override("normal",style(Color("#283d31"),8,7));b.add_theme_stylebox_override("hover",style(Color("#496b4b"),8,7));b.add_theme_stylebox_override("pressed",style(Color("#668b62"),8,7));b.add_theme_stylebox_override("disabled",style(Color("#28352f"),8,7))
 b.pressed.connect(call);parent.add_child(b);return b
func panel(parent:Control,anchors:Control.LayoutPreset,offsets:Vector4)->PanelContainer:
 var p:=PanelContainer.new();parent.add_child(p);p.set_anchors_and_offsets_preset(anchors);p.offset_left=offsets.x;p.offset_top=offsets.y;p.offset_right=offsets.z;p.offset_bottom=offsets.w;p.add_theme_stylebox_override("panel",style(Color(.055,.105,.078,.91),14,12));return p
func make_ui()->void:
 ui=CanvasLayer.new();add_child(ui);screen=Control.new();ui.add_child(screen);screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
 menu=Control.new();screen.add_child(menu);menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);menu.mouse_filter=Control.MOUSE_FILTER_STOP
 var shade:=ColorRect.new();shade.color=Color(.02,.05,.03,.22);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE;menu.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var main:=panel(menu,Control.PRESET_CENTER_LEFT,Vector4(35.,-219.,407.,219.));var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",10);main.add_child(stack)
 label(stack,"ELY FARM",40);label(stack,"A quiet life, cultivated.",20,Color("#cad6bd"));label(stack,"COURTYARD | NATIVE CANDIDATE "+candidate_id().to_upper(),12,Color("#8fac90"))
 new_button=button(stack,"New estate",func():begin(false));continue_button=button(stack,"Continue estate",func():begin(true));button(stack,"Options",func():show_options(false));button(stack,"Quit",func():get_tree().quit())
 label(stack,"Explore freely | Save your progress",13,Color("#a8bda3"))
 hud=Control.new();screen.add_child(hud);hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var info:=panel(hud,Control.PRESET_TOP_LEFT,Vector4(16,14,345,105));var info_col:=VBoxContainer.new();info.add_child(info_col);time_text=label(info_col,"Day 1    10:00",23);status_text=label(info_col,"Ely homestead",15,Color("#bdd2b4"));inventory_text=label(info_col,"Inventory 0 / 8",14,Color("#cdd8c2"))
 reticle=label(hud,"+",20);reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER);reticle.offset_left=-6;reticle.offset_right=6;reticle.offset_top=-12;reticle.offset_bottom=12;reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
 focus_text=label(hud,"",19);focus_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);focus_text.offset_top=-112;focus_text.offset_bottom=-80;focus_text.offset_left=-240;focus_text.offset_right=240;focus_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;focus_text.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var row_panel:=panel(hud,Control.PRESET_BOTTOM_RIGHT,Vector4(-580,-78,-15,-12));var row:=HBoxContainer.new();row.add_theme_constant_override("separation",6);row_panel.add_child(row)
 interact_button=button(row,"Interact",func():player.queue_interact(),85.,45.)
 equip_button=button(row,"Equip",func():player.queue_inventory_action("equip_toggle"),78.,45.)
 next_button=button(row,"Next",func():player.queue_inventory_action("equip_next"),64.,45.)
 drop_button=button(row,"Drop",func():player.queue_inventory_action("drop_equipped"),70.,45.)
 pov_button=button(row,"View",func():player.set_pov(not player.third_person),64.,45.)
 button(row,"Pause",toggle_pause,75.,45.)
 var hint:=label(hud,"Drag left to move\nDrag right to look\nWASD | E | Q | R | G | V",13,Color("#e5ead9"));hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT);hint.offset_left=18;hint.offset_top=-85;hint.offset_right=220;hint.offset_bottom=-14;hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
 pause_panel=Control.new();screen.add_child(pause_panel);pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);pause_panel.mouse_filter=Control.MOUSE_FILTER_STOP
 var pp:=panel(pause_panel,Control.PRESET_CENTER,Vector4(-185,-178,185,178));var opts:=VBoxContainer.new();opts.add_theme_constant_override("separation",10);pp.add_child(opts);label(opts,"Paused",30)
 button(opts,"Resume",toggle_pause);save_button=button(opts,"Save now",func():save_game());save_menu_button=button(opts,"Save & title",save_and_title)
 button(opts,"Options",func():show_options(true));button(opts,"Title without saving",show_menu);pause_panel.hide()
 options_panel=Control.new();screen.add_child(options_panel);options_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);options_panel.mouse_filter=Control.MOUSE_FILTER_STOP
 var po:=panel(options_panel,Control.PRESET_CENTER,Vector4(-210,-168,210,168));var o:=VBoxContainer.new();o.add_theme_constant_override("separation",8);po.add_child(o);label(o,"Options",28);label(o,"Native render resolution",15)
 var list:=OptionButton.new();list.add_item("Eco | 80% render scale");list.add_item("Full | 100% render scale");list.select(0 if get_viewport().scaling_3d_scale<.99 else 1);list.custom_minimum_size.y=45;o.add_child(list)
 list.item_selected.connect(func(i):get_viewport().scaling_3d_scale=.80 if i==0 else 1.)
 label(o,"Look sensitivity",15);var slider:=HSlider.new();slider.min_value=.4;slider.max_value=2.5;slider.step=.1;slider.value=GameState.sensitivity;o.add_child(slider);slider.value_changed.connect(func(v):GameState.sensitivity=v)
 button(o,"Back",close_options);options_panel.hide()
func save_and_title()->void:
 if save_game():show_menu()
func close_options()->void:
 options_panel.hide()
 if settings_from_pause:pause_panel.show()
 else:menu.show()
func show_menu()->void:
 active=false;player.set_control(false);weather.clock.running=false;hud.hide();pause_panel.hide();options_panel.hide();menu.show();continue_button.disabled=not read_save().has("version")
 camera.position=house.at(-4.5,15.2,2.5);camera.look_at(house.at(5.0,8.0,1.6));camera.make_current()
func show_options(from_pause:bool)->void:
 settings_from_pause=from_pause;menu.hide();pause_panel.hide();options_panel.show()
func begin(resume:bool)->void:
 if resume:
  if not load_game():return
 else:
  inv.restore(initial_inventory);for id in initial_doors:house.doors[id].restore(initial_doors[id])
  weather.clock.absolute_minute=600.;weather.clock.seed_value=149217
  player.global_position=game_spawn;player.velocity=Vector3.ZERO;player.set_orientation(0,-.06);player.set_pov(false)
 active=true;player.set_control(true);player.set_pov(player.third_person);weather.clock.running=true;weather.apply_sample();menu.hide();pause_panel.hide();options_panel.hide();hud.show();update_hud()
 source_events.append({"event":"continue" if resume else "new estate"})
func toggle_pause()->void:
 if not active:return
 if pause_panel.visible:pause_panel.hide();hud.show();player.set_control(true);weather.clock.running=true
 else:pause_panel.show();hud.hide();player.set_control(false);weather.clock.running=false
func door_states()->Dictionary:
 var d:Dictionary={};for id in house.doors:d[id]=house.doors[id].state()
 return d
func state()->Dictionary:
 return {"version":2,"position":[player.position.x,player.position.y,player.position.z],"yaw":player.yaw,"pitch":player.pitch,"third_person":player.third_person,"inventory":inv.state(),"doors":door_states(),"climate":weather.clock.state()}
func read_save()->Dictionary:
 if not FileAccess.file_exists(save_path):return {}
 var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(save_path));return raw if raw is Dictionary else {}
func save_game()->bool:
 var data:=state();var tmp:=save_path+".tmp";var f:=FileAccess.open(tmp,FileAccess.WRITE)
 if f==null:status_text.text="Save failed";return false
 f.store_string(JSON.stringify(data,"\t"));f.close()
 var tmp_abs:=ProjectSettings.globalize_path(tmp);var dst:=ProjectSettings.globalize_path(save_path);var bak:=dst+".bak"
 if FileAccess.file_exists(dst):
  if FileAccess.file_exists(bak):DirAccess.remove_absolute(bak)
  if DirAccess.rename_absolute(dst,bak)!=OK:status_text.text="Save failed";return false
 if DirAccess.rename_absolute(tmp_abs,dst)!=OK:
  if FileAccess.file_exists(bak):DirAccess.rename_absolute(bak,dst)
  status_text.text="Save failed";return false
 saved_records=data.duplicate(true);source_events.append({"event":"saved","minute":weather.clock.absolute_minute});status_text.text="Saved";return true
func load_game()->bool:
 var d:=read_save()
 if d.get("version")!=2 or not d.get("position") is Array or d.position.size()!=3 or not d.get("inventory") is Dictionary or not d.get("climate") is Dictionary or not d.get("doors") is Dictionary:return false
 var p:=Vector3(float(d.position[0]),float(d.position[1]),float(d.position[2]));if not p.is_finite() or absf(p.x)>28. or absf(p.z)>28. or p.y<-.3 or p.y>4.2:return false
 var inv_copy:=EstateInventory.new()
 for id in inv.items:inv_copy.register_item(id,inv.items[id].kind,inv.world_position(id))
 var climate_copy:=WorldClimate.new()
 if not inv_copy.restore(d.inventory) or not climate_copy.restore(d.climate) or d.doors.size()!=house.doors.size():return false
 for id in house.doors:
  if not d.doors.has(id) or d.doors[id].get("version")!=1 or float(d.doors[id].get("direction",0.)) not in [-1.,1.]:return false
 inv.restore(d.inventory);weather.clock.restore(d.climate)
 for id in house.doors:house.doors[id].restore(d.doors[id])
 player.position=p;player.velocity=Vector3.ZERO;player.set_orientation(float(d.yaw),float(d.pitch));player.set_pov(bool(d.third_person));weather.apply_sample();source_events.append({"event":"restored"})
 return true
func update_hud()->void:
 if not is_instance_valid(time_text):return
 var sample:Dictionary=weather.clock.sample() if is_instance_valid(weather) else {"day":1,"time":"10:00","rain":0.,"cloud":0.}
 var condition:String="Rain" if sample.rain>.15 else "Cloudy" if sample.cloud>.5 else "Clear"
 time_text.text="Day %d   %s | %s"%[sample.day,sample.time,condition]
 inventory_text.text="Inventory %d / %d | %s"%[inv.slots().size(),EstateInventory.CAPACITY,inv.equipped.replace("-"," ") if inv.equipped!="" else "Hands free"]
 equip_button.text="Unequip" if inv.equipped!="" else "Equip";drop_button.disabled=inv.equipped=="";next_button.disabled=inv.slots().is_empty();reticle.visible=not player.third_person
func _process(dt:float)->void:
 super._process(dt);ui_timer+=dt;if ui_timer>.23:ui_timer=0.;update_hud()
func press(action:String,n:int=3)->void:
 Input.action_press(action);for i in range(n):await get_tree().physics_frame
 Input.action_release(action);for i in range(4):await get_tree().physics_frame
func click(b:Button)->void:
 for i in range(6):await get_tree().process_frame
 var pos:=b.get_global_rect().get_center();var motion:=InputEventMouseMotion.new();motion.position=pos;motion.global_position=pos;get_viewport().push_input(motion,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.button_mask=MOUSE_BUTTON_MASK_LEFT;e.position=pos;e.global_position=pos;e.pressed=true;get_viewport().push_input(e,true);await get_tree().process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=pos;e.global_position=pos;e.pressed=false;get_viewport().push_input(e,true);for i in range(5):await get_tree().process_frame
func aim(world:Vector3)->void:
 var delta:=world-player.head.global_position;player.set_orientation(atan2(-delta.x,-delta.z),atan2(delta.y,Vector2(delta.x,delta.z).length()))
 for i in range(9):await get_tree().physics_frame
func capture(name:String)->void:
 if rendered:
  for i in range(8):await RenderingServer.frame_post_draw
  assert(get_viewport().get_texture().get_image().save_png(out.path_join(name+".png"))==OK)
func qa_flow()->void:
 await capture("01-native-menu");await click(new_button);assert(active and hud.visible and player.control_enabled,"native menu start")
 var t0:float=weather.clock.absolute_minute
 await walk_to(3.9,15.0,"actual lawn walk");await walk_to(3.35,11.7,"actual stone ramp");await walk_to(3.35,10.14,"deck");await walk_to(1.05,11.05,"tool bench approach")
 await aim(can.global_position+Vector3.UP*can.bounds.size.y*.53);assert(player.focused_interactable==can,"actual source can raycast")
 await press("interact");assert(inv.slots().has("watering-can"))
 await click(equip_button);assert(inv.equipped=="watering-can" and is_instance_valid(player.equipped_model))
 assert(player.equipped_model.get_parent()==player.equip_attachment)
 await capture("02-equipped-first")
 await click(pov_button);assert(player.third_person and player.human_model.visible)
 await capture("03-equipped-third")
 await walk_to(2.75,10.5,"equipped real walk")
 await click(drop_button);assert(inv.items["watering-can"].location=="world" and inv.equipped=="")
 await aim(can.global_position+Vector3.UP*can.bounds.size.y*.65);assert(player.focused_interactable==can,"actual dropped item focus")
 await press("interact");await press("equip_toggle");assert(inv.equipped=="watering-can")
 await walk_to(3.35,10.14,"entry approach");player.set_orientation(0,-.08);for i in range(8):await get_tree().physics_frame
 var door:=house.doors["front-entry"] as EstateDoor;assert(player.focused_interactable==door)
 await press("interact");for i in range(60):await get_tree().physics_frame
 assert(door.opened and not door.moving)
 await aim(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0)))
 assert(player.focused_interactable==door,"actual open panel raycast before close")
 if player.focused_interactable==door:
  await press("interact");for i in range(60):await get_tree().physics_frame
  assert(not door.opened and not door.moving);source_events.append({"event":"actual door close ray"})
  player.set_orientation(0,-.08);for i in range(8):await get_tree().physics_frame
  assert(player.focused_interactable==door);await press("interact");for i in range(60):await get_tree().physics_frame
  assert(door.opened and not door.moving)
 await walk_to(3.35,8.1,"interior");assert(weather.clock.absolute_minute>t0)
 var rainy:float=0.;for i in range(1,60):
  if weather.clock.sample_for_period(i)==2 and fposmod(float(i)*WorldClimate.WEATHER_PERIOD+60.,1440.)>420. and fposmod(float(i)*WorldClimate.WEATHER_PERIOD+60.,1440.)<1020.:rainy=float(i)*WorldClimate.WEATHER_PERIOD+60.;break
 assert(rainy>0.);weather.clock.absolute_minute=rainy;weather.apply_sample()
 player.set_pov(false);player.set_orientation(PI,-.025)
 if weather.weather_capture:weather.weather_capture.clear_buffer()
 for i in range(150):await get_tree().physics_frame
 assert(weather.last_sample.rain>.7 and weather.rain_regions[0].emitting)
 var indoor_audio:=weather.audio_evidence();assert(weather.indoor);await capture("04-rain-through-window")
 await walk_to(3.35,10.14,"outdoors deck");await walk_to(3.35,11.7,"rain exposed ramp");await walk_to(3.9,15.0,"outdoors weather");weather.apply_sample()
 player.set_orientation(0.,-.05)
 if weather.weather_capture:weather.weather_capture.clear_buffer()
 for i in range(130):await get_tree().physics_frame
 var outdoor_audio:=weather.audio_evidence();assert(not weather.indoor)
 await capture("05-rain-outdoors")
 await walk_to(3.35,11.7,"night ramp");await walk_to(3.35,10.14,"night deck");player.set_orientation(0.,-.035)
 weather.clock.absolute_minute=1200.;weather.apply_sample();await capture("06-night-lights")
 var save_expect:=state();toggle_pause();await click(save_menu_button);assert(menu.visible and not active)
 var disk:=read_save();assert(disk.version==2 and disk.inventory.equipped=="watering-can" and disk.doors["front-entry"].open)
 # Intentionally perturb only QA candidate, then restore via actual Continue button.
 inv.restore(initial_inventory);door.restore(initial_doors["front-entry"]);weather.clock.absolute_minute=40.;player.position=game_spawn
 await click(continue_button);assert(active and inv.equipped=="watering-can" and door.opened and absf(weather.clock.absolute_minute-float(disk.climate.absolute_minute))<1.)
 assert(player.position.distance_to(Vector3(disk.position[0],disk.position[1],disk.position[2]))<.20)
 await capture("07-resumed-save")
 # Real native touch event pair, not a claimed physical Android test.
 await walk_to(3.35,11.7,"post-restore clear ramp");await walk_to(3.9,15.0,"post-restore clear lawn")
 player.set_orientation(0.,-.05)
 var before:=player.position;var touch:=InputEventScreenTouch.new();touch.index=1;touch.position=Vector2(120,220);touch.pressed=true;get_viewport().push_input(touch,true);await get_tree().physics_frame
 assert(player.touch_move_id==1,"native touch began on left control region")
 var drag:=InputEventScreenDrag.new();drag.index=1;drag.position=Vector2(120,278);drag.relative=Vector2(0,58);get_viewport().push_input(drag,true);await get_tree().physics_frame
 assert(player.touch_move.length()>.30,"native drag updates virtual movement")
 for i in range(28):await get_tree().physics_frame
 touch=InputEventScreenTouch.new();touch.index=1;touch.position=Vector2(120,278);touch.pressed=false;get_viewport().push_input(touch,true);for i in range(4):await get_tree().physics_frame
 var touch_m:float=before.distance_to(player.position);assert(touch_m>.12,"native touch movement")
 if candidate_id() in ["a28","a29"]:
  weather.clock.absolute_minute=620.;weather.apply_sample();player.set_pov(true);player.set_orientation(0.,-.11);await capture("08-character-actual");player.set_pov(false)
 var audio:Dictionary=player.sfx.evidence() if is_instance_valid(player.sfx) else {}
 assert(inv.items.size()==2 and inv.slots().size()==1 and inv.equipped=="watering-can")
 if rendered:
  assert(outdoor_audio.frames>0 and outdoor_audio.rms_db>-75.,"actual outdoor weather PCM")
  assert(indoor_audio.frames>0 and indoor_audio.rms_db>-85.,"actual indoor weather PCM")
  assert(outdoor_audio.target_volume_db-indoor_audio.target_volume_db>=13.,"indoor attenuation")
  assert(audio.captured_frames>0 and audio.peak_dbfs>-60.,"actual positional SFX PCM")
 var result:={"rendered":rendered,"renderer":RenderingServer.get_current_rendering_method(),"source_human":player.human_candidate,"source_human_path":player.human_source_path,"animations":player.motion_transitions,"actual_route":route,"events":source_events,"actual_inventory":inv.state(),"save_restore":true,"weather_indoor_audio":indoor_audio,"weather_outdoor_audio":outdoor_audio,"footstep_and_interaction_audio":audio,"real_touch_displacement_m":touch_m,"physical_android":false,"final_state":state(),"size":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y]}
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("PLAY_"+candidate_id().to_upper()+"_FLOW_OK ",result);get_tree().quit()
