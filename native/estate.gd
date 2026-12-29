extends Node3D
const W := "res://assets/generated/world/"
var geometry:EstateGeometry
var player:EstatePlayer
var grass:EstateGrass
var loading_layer:CanvasLayer
var loading_text:Label
var loading_bar:ProgressBar
var hud:CanvasLayer
var zone_label:Label
var fps_label:Label
var pov_button:Button
var run_button:Button
var pause_ui:Control
var map_ui:Control
var overlay_root:Control
var quality_button:Button
var last_hud:float=0.0
var last_adapt:float=0.0
var slow_samples:int=0
var initial_scale:float=.65
var lookdev_mode:bool=false
var climate:WorldClimate
var climate_director:ClimateDirector
var interaction_button:Button
var candidate_inventory:EstateInventory
var candidate_tools:Dictionary={}
var inventory_label:Label
const INVENTORY_CANDIDATE_SAVE:String="user://elyfarm-inventory-candidate.json"


func _ready()->void:
	var started:=Time.get_ticks_msec()
	var args:=OS.get_cmdline_user_args()
	lookdev_mode="--inventory-qa" in args or "--inventory-smoke" in args or "--lookdev-bermuda" in args or "--lookdev-bermuda-eco" in args or "--water-qa" in args or "--water-eco-qa" in args or "--avatar-qa" in args or "--avatar-smoke" in args or "--gate-qa" in args or "--gate-smoke" in args or "--lookdev-lawn" in args or "--lookdev-lawn-eco" in args or "--lookdev-climate" in args or "--lookdev-soft-eco" in args or "--lookdev" in args or "--lookdev-eco" in args or "--lookdev-probe" in args or "--lookdev-garage" in args or "--lookdev-v9" in args or "--lookdev-soft" in args
	if "--inventory-play" in args:GameState.quality=0
	if lookdev_mode:GameState.quality=2 if ("--lookdev-bermuda" in args or "--lookdev" in args or "--lookdev-probe" in args or "--lookdev-garage" in args or "--lookdev-v9" in args or "--lookdev-soft" in args or "--lookdev-climate" in args or "--lookdev-lawn" in args or "--gate-qa" in args) else 0
	make_loading()
	geometry=create_geometry()
	geometry.quality=GameState.quality
	geometry.defer_legacy_near_build_a129=defer_legacy_canopy_near()
	add_child(geometry)
	await geometry.build(update_loading)
	player=create_player();add_child(player)
	player.position=Vector3(-81.5,.08,-76.5)
	player.set_orientation(-.78,-.06)
	player.surface_resolver=ground_sound_surface
	if "--inventory-qa" in args or "--inventory-smoke" in args or "--inventory-play" in args:
		setup_inventory_candidate()
	configure_candidate_player()
	var saved:=candidate_saved_state()
	if candidate_inventory!=null and "--inventory-play" in args:
		saved=GameState.read_json(INVENTORY_CANDIDATE_SAVE)
		if saved.has("inventory"):candidate_inventory.restore(saved["inventory"])
	if not saved.is_empty():
		var xyz:Array=saved["position"]
		player.position=Vector3(clampf(float(xyz[0]),-200,222),clampf(float(xyz[1]),.08,5),clampf(float(xyz[2]),-125,125))
		player.set_orientation(float(saved.get("yaw",0)),float(saved.get("pitch",0)))
		player.set_pov(bool(saved.get("third_person",false)))
	if geometry.main_gate:
		player.interaction_enabled=true
		geometry.main_gate.restore(saved.get("interactables",{}).get("main_gate",{}))
	climate=WorldClimate.new()
	climate.restore(saved.get("climate",{}))
	climate_director=create_climate_director();add_child(climate_director)
	climate_director.setup(geometry,player,climate,GameState.quality,enable_candidate_climate(args))
	grass=create_grass();grass.player=player;grass.quality=GameState.quality;add_child(grass)
	climate_director.grass_layer=grass
	geometry.foliage.player=player;geometry.foliage.defer_near_to_successor=defer_legacy_canopy_near();geometry.foliage.update_near(true)
	make_hud()
	player.pause_requested.connect(toggle_pause)
	player.map_requested.connect(toggle_map)
	player.pov_changed.connect(func(third:bool):pov_button.text="First person" if third else "Third person")
	player.interaction_focus_changed.connect(func(prompt:String):interaction_button.visible=not prompt.is_empty();interaction_button.text=prompt if OS.has_feature("mobile") else "E  "+prompt)
	player.interaction_result.connect(func(message:String):if not message.is_empty():zone_label.text=message)
	apply_quality()
	loading_layer.queue_free()
	print("ESTATE_READY_MS=",Time.get_ticks_msec()-started," roots=",geometry.roots.size()," plants=",geometry.source_counts["plants"]," animals=",geometry.source_counts["animals"]," crop_positions=",geometry.source_counts["crop_positions"])
	if "--world-smoke" in args:
		assert(geometry.roots.size()==3)
		assert(geometry.material_audit["glass"]>0)
		assert(geometry.material_audit["plant_alpha"]==5 and geometry.material_audit["planter_soil"]==1)
		assert(geometry.courtyard_relief!=null)
		var instances:=0
		for b in geometry.static_parts:
			if b.get_meta("group","") in ["home","greenhouse","farm"]:instances+=b.multimesh.instance_count
		assert(instances==9189)
		assert(geometry.foliage.candidates.size()==43)
		assert(geometry.foliage.flower_count+geometry.foliage.shrub_count==39)
		assert(grass.near_count>0 and grass.fill_count>0)
		assert(not grass.vegetated(0,-1)) # road crossing in canonical map
		assert(not grass.vegetated(99,80)) # duck pond
		assert(not grass.vegetated(-84,-75)) # canonical F5 bed
		assert(not grass.vegetated(-79,-87)) # raised timber deck
		assert(geometry.foliage.active.size()>0)
		assert(geometry.animal_sites.size()==206 and geometry.plan["points"].size()==171 and geometry.crop_sites.size()==14805)
		var old:=player.position
		var old_time:=climate.absolute_minute
		Input.action_press("forward")
		for i in range(35):await get_tree().physics_frame
		Input.action_release("forward")
		assert(player.position.distance_to(old)>.1)
		assert(climate.absolute_minute>old_time)
		toggle_pause()
		await get_tree().process_frame
		var paused_time:=climate.absolute_minute
		for tick in range(6):await get_tree().process_frame
		assert(is_equal_approx(climate.absolute_minute,paused_time))
		toggle_pause()
		player.set_pov(true);assert(player.third_camera.current)
		player.set_pov(false);assert(player.first_camera.current)
		toggle_map();assert(map_ui.visible and not player.control_enabled);toggle_map()
		print("WORLD_SMOKE_OK exact data, 3 architecture groups, 9189 instance transforms, movement, POV, map, live clock and pause; photo tuft count=",grass.near_count," fine tuft count=",grass.fill_count," near trees=",geometry.foliage.active.size())
		get_tree().quit(0)
	elif "--world-qa" in args:
		await world_qa()
	elif "--inventory-qa" in args or "--inventory-smoke" in args:
		await inventory_world_lookdev("--inventory-qa" in args)
	elif "--water-qa" in args or "--water-eco-qa" in args:
		await water_lookdev("--water-qa" in args)
	elif "--avatar-qa" in args or "--avatar-smoke" in args:
		await avatar_lookdev("--avatar-qa" in args)
	elif "--gate-smoke" in args or "--gate-qa" in args:
		await gate_lookdev("--gate-qa" in args)
	elif "--lookdev-climate" in args:
		await climate_lookdev()
	elif lookdev_mode:
		await courtyard_lookdev()

# Extension hooks: production baseline behavior remains default.
func defer_legacy_canopy_near()->bool:return false

func create_geometry()->EstateGeometry:
	return EstateGeometry.new()
func create_grass()->EstateGrass:
	return EstateGrass.new()
func create_climate_director()->ClimateDirector:
	return ClimateDirector.new()
func configure_candidate_player()->void:
	pass
func candidate_saved_state()->Dictionary:
	return GameState.get_saved_player()
func enable_candidate_climate(args:PackedStringArray)->bool:
	return "--lookdev-climate" in args
func make_loading()->void:
	loading_layer=CanvasLayer.new();loading_layer.layer=100;add_child(loading_layer)
	var root:=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);loading_layer.add_child(root)
	var bg:=ColorRect.new();bg.color=Color("#172c21");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.add_child(bg)
	var mid:=CenterContainer.new();mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.add_child(mid)
	var box:=VBoxContainer.new();box.custom_minimum_size=Vector2(320,0);box.add_theme_constant_override("separation",16);mid.add_child(box)
	var title:=Label.new();title.text="ELY FARM";title.add_theme_font_size_override("font_size",38);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;box.add_child(title)
	loading_text=Label.new();loading_text.text="Preparing native world…";loading_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;box.add_child(loading_text)
	loading_bar=ProgressBar.new();loading_bar.max_value=1;loading_bar.custom_minimum_size.y=18;loading_bar.show_percentage=false;box.add_child(loading_bar)

func update_loading(msg:String,value:float)->void:
	if is_instance_valid(loading_text):loading_text.text=msg
	if is_instance_valid(loading_bar):loading_bar.value=value

func ui_button(parent:Container,title:String,cb:Callable)->Button:
	var b:=Button.new();b.text=title;b.custom_minimum_size=Vector2(94,48)
	b.add_theme_font_size_override("font_size",15);b.pressed.connect(cb);parent.add_child(b)
	return b
func panel_style(panel:PanelContainer)->void:
	var s:=StyleBoxFlat.new();s.bg_color=Color(0.07,0.12,0.09,.86);s.set_corner_radius_all(11);s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=9;s.content_margin_bottom=9;panel.add_theme_stylebox_override("panel",s)

func make_hud()->void:
	hud=CanvasLayer.new();hud.layer=3;add_child(hud)
	overlay_root=Control.new();overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay_root.mouse_filter=Control.MOUSE_FILTER_IGNORE;hud.add_child(overlay_root)
	var full:=MarginContainer.new();full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);full.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for side in ["left","right","top","bottom"]:full.add_theme_constant_override("margin_"+side,16)
	overlay_root.add_child(full)
	var rows:=VBoxContainer.new();rows.mouse_filter=Control.MOUSE_FILTER_IGNORE;full.add_child(rows)
	var top:=HBoxContainer.new();top.mouse_filter=Control.MOUSE_FILTER_IGNORE;rows.add_child(top)
	var info:=PanelContainer.new();panel_style(info);top.add_child(info)
	var ib:=VBoxContainer.new();info.add_child(ib)
	var title:=Label.new();title.text="ELY FARM  /  OUTDOOR WORLD";title.add_theme_font_size_override("font_size",18);ib.add_child(title)
	zone_label=Label.new();zone_label.text="Estate · outdoor prototype";ib.add_child(zone_label)
	fps_label=Label.new();fps_label.text="";ib.add_child(fps_label)
	var spacer:=Control.new();spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE;top.add_child(spacer)
	var menu:=PanelContainer.new();panel_style(menu);top.add_child(menu)
	var buttons:=HBoxContainer.new();menu.add_child(buttons)
	ui_button(buttons,"Map",toggle_map)
	pov_button=ui_button(buttons,"Third person",func():player.set_pov(not player.third_person))
	ui_button(buttons,"Pause",toggle_pause)
	var middle:=Control.new();middle.size_flags_vertical=Control.SIZE_EXPAND_FILL;middle.mouse_filter=Control.MOUSE_FILTER_IGNORE;rows.add_child(middle)
	var bottom:=HBoxContainer.new();bottom.mouse_filter=Control.MOUSE_FILTER_IGNORE;rows.add_child(bottom)
	var hint:=Label.new()
	hint.text="Left drag: move  •  Right drag: look" if use_mobile_hud() else "WASD · Shift run · Space jump · V POV · M map · Esc pause"
	hint.add_theme_color_override("font_color",Color("#f4eee0"));hint.add_theme_color_override("font_shadow_color",Color("#15271e"));bottom.add_child(hint)
	var bspace:=Control.new();bspace.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bspace.mouse_filter=Control.MOUSE_FILTER_IGNORE;bottom.add_child(bspace)
	interaction_button=ui_button(bottom,"Interact",player.queue_interact)
	interaction_button.custom_minimum_size=Vector2(120,54);interaction_button.hide()
	if candidate_inventory!=null:
		inventory_label=Label.new();inventory_label.text="0/8 | Empty";bottom.add_child(inventory_label)
		ui_button(bottom,"Equip",func():player.queue_inventory_action("equip_toggle"))
		ui_button(bottom,"Next",func():player.queue_inventory_action("equip_next"))
		ui_button(bottom,"Drop",func():player.queue_inventory_action("drop_equipped"))
		player.inventory_updated.connect(refresh_inventory_label)
		refresh_inventory_label()
	if use_mobile_hud():
		run_button=ui_button(bottom,"Run",func():player.mobile_run=not player.mobile_run;run_button.text="Walk" if player.mobile_run else "Run")
		if player.has_method("queue_touch_jump"):ui_button(bottom,"Jump",Callable(player,"queue_touch_jump"))
	var joystick:=JoystickOverlay.new();joystick.player=player;overlay_root.add_child(joystick)
	make_pause()
	make_map()

func make_pause()->void:
	pause_ui=Control.new();pause_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay_root.add_child(pause_ui)
	var shade:=ColorRect.new();shade.color=Color(0.04,0.08,0.06,.78);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);pause_ui.add_child(shade)
	var center:=CenterContainer.new();center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);pause_ui.add_child(center)
	var panel:=PanelContainer.new();panel_style(panel);panel.custom_minimum_size=Vector2(360,0);center.add_child(panel)
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",9);panel.add_child(box)
	var title:=Label.new();title.text="PAUSED";title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_size_override("font_size",26);box.add_child(title)
	ui_button(box,"Resume",toggle_pause)
	quality_button=ui_button(box,"Graphics: "+quality_name(),func():GameState.quality=(GameState.quality+1)%3;GameState.save_settings();apply_quality();quality_button.text="Graphics: "+quality_name())
	ui_button(box,"Save",func():save_player();zone_label.text="Position saved")
	if candidate_inventory!=null:
		ui_button(box,"Save & Exit Preview",func():save_player();get_tree().quit())
	else:
		ui_button(box,"Save & Main Menu",func():save_player();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu.tscn"))
		ui_button(box,"Save & Quit",func():save_player();get_tree().quit())
	pause_ui.hide()

func make_map()->void:
	map_ui=Control.new();map_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay_root.add_child(map_ui)
	var bg:=ColorRect.new();bg.color=Color(0.03,0.07,0.05,.92);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);map_ui.add_child(bg)
	var margin:=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,18)
	map_ui.add_child(margin)
	var box:=VBoxContainer.new();margin.add_child(box)
	var row:=HBoxContainer.new();box.add_child(row)
	var title:=Label.new();title.text="Rev07 · 10 ha · canonical estate plan";title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(title)
	ui_button(row,"Close",toggle_map)
	var image:=TextureRect.new();image.texture=load(W+"denah.png");image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.add_child(image);map_ui.hide()

func toggle_pause()->void:
	if map_ui.visible:map_ui.hide()
	pause_ui.visible=not pause_ui.visible
	player.set_control(not pause_ui.visible)
func toggle_map()->void:
	if pause_ui.visible:pause_ui.hide()
	map_ui.visible=not map_ui.visible
	player.set_control(not map_ui.visible)
func save_player()->void:
	var interactables:Dictionary={}
	if geometry.main_gate:interactables["main_gate"]=geometry.main_gate.state()
	if candidate_inventory!=null:
		GameState.write_json(INVENTORY_CANDIDATE_SAVE,{"version":1,"position":[player.position.x,player.position.y,player.position.z],"yaw":player.yaw,"pitch":player.pitch,"third_person":player.third_person,"climate":climate.state(),"interactables":interactables,"inventory":candidate_inventory.state()})
	else:GameState.save_player(player.position,player.yaw,player.pitch,player.third_person,climate.state(),interactables)
func quality_name()->String:
	return ["Eco","Balanced","Detail"][GameState.quality]
func apply_quality()->void:
	initial_scale=[.75,.88,1.0][GameState.quality]
	get_viewport().scaling_3d_scale=initial_scale
	Engine.max_fps=30 if GameState.quality==0 else 60
	geometry.quality=GameState.quality
	geometry.sun.shadow_enabled=GameState.quality>=2
	geometry.sun.directional_shadow_max_distance=42.0 if GameState.quality>=2 else 28.0
	geometry.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	geometry.sun.directional_shadow_blend_splits=true
	geometry.sun.light_angular_distance=.5 if (GameState.quality>=2 and RenderingServer.get_current_rendering_method()=="forward_plus") else 0.0
	if geometry.courtyard_relief:geometry.courtyard_relief.set_shader_parameter("relief_strength",.025 if GameState.quality>=2 else .012)
	for batch in geometry.static_parts:
		var group:String=batch.get_meta("group","")
		var distance:float=70.0 if group=="greenhouse" else (100.0 if group=="home" else (76.0 if group=="actor" else 90.0))
		batch.visibility_range_end=distance if GameState.quality==0 else (distance*1.4 if GameState.quality==1 else distance*1.8)
		batch.visibility_range_end_margin=8.0
		if group=="home":batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if GameState.quality>=2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for b in geometry.crop_batches:b.visibility_range_end=42.0 if GameState.quality==0 else 65.0
	grass.quality=GameState.quality;grass.rebuild()
	geometry.foliage.quality=GameState.quality;geometry.foliage.update_near(true)
	slow_samples=0

func create_player()->EstatePlayer:return EstatePlayer.new()
func use_mobile_hud()->bool:return OS.has_feature("mobile")
func legacy_adaptive_scale_enabled()->bool:return true

func _process(delta:float)->void:
	if not is_instance_valid(player) or not is_instance_valid(zone_label):return
	if not lookdev_mode and climate:
		climate.running=not pause_ui.visible
		climate.advance(delta)
	last_hud+=delta;last_adapt+=delta
	if last_hud>.5:
		last_hud=0
		var x:=player.position.x+200;var z:=player.position.z+125
		var zone:="Fields / estate"
		if Rect2(112,18,31,50).has_point(Vector2(x,z)):zone="Private residence"
		for key in geometry.plan["zones"]:
			var r:Array=geometry.plan["zones"][key]
			if Rect2(r[0],r[1],r[2],r[3]).has_point(Vector2(x,z)):zone=str(key).capitalize()
		zone_label.text="%s  ·  x %.0f  z %.0f" % [zone,x,z]
		if climate:
			zone_label.text+="  |  Day %d  %s"%[climate.sample()["day"],climate.time_label()]
		fps_label.text="%d FPS  ·  %s" % [Engine.get_frames_per_second(),quality_name()]
	if last_adapt>2.0 and not lookdev_mode and legacy_adaptive_scale_enabled():
		last_adapt=0
		if Engine.get_frames_per_second()<24:slow_samples+=1
		else:slow_samples=0
		if slow_samples>=2 and get_viewport().scaling_3d_scale>.65:
			get_viewport().scaling_3d_scale=maxf(.65,get_viewport().scaling_3d_scale-.05)
			slow_samples=0

func capture_world_frame(dir:String,name:String,metrics:Dictionary)->void:
	# Warm the current camera, then record actual frame elapsed time. GPU frame
	# statistics are read from Godot; no synthetic FPS claims.
	for i in range(35):await get_tree().process_frame
	var started:=Time.get_ticks_usec()
	for i in range(45):await get_tree().process_frame
	var fps:=45.0/(float(Time.get_ticks_usec()-started)/1000000.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir+"/"+name+".png")
	metrics[name]={"fps_mean":fps,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"near_grass_tufts":grass.near_count,"mid_grass_tufts":grass.middle_count,"fine_grass_tufts":grass.fill_count,"coarse_grass_tufts":grass.coarse_count,"far_grass_tufts":grass.far_count,"near_trees":geometry.foliage.active.size(),"render_scale":get_viewport().scaling_3d_scale}
	print("WORLD_FRAME ",name," ",JSON.stringify(metrics[name]))

func world_qa()->void:
	var dir:=ProjectSettings.globalize_path("res://../qa/native-world")
	DirAccess.make_dir_recursive_absolute(dir)
	var metrics:Dictionary={}
	await capture_world_frame(dir,"spawn",metrics)
	player.set_pov(true)
	Input.action_press("forward")
	for i in range(28):await get_tree().physics_frame
	Input.action_release("forward")
	await capture_world_frame(dir,"third-person",metrics)
	player.set_pov(false)
	player.position=Vector3(-90,.08,22);player.velocity=Vector3.ZERO;player.set_orientation(-.3,-.10)
	grass.rebuild();geometry.foliage.update_near(true)
	await capture_world_frame(dir,"field",metrics)
	player.position=Vector3(-90.5,.08,-76);player.velocity=Vector3.ZERO;player.set_orientation(PI*.5,-.13)
	grass.rebuild();geometry.foliage.update_near(true)
	await capture_world_frame(dir,"tree-near",metrics)
	var grass_cam:=Camera3D.new();grass_cam.fov=64;add_child(grass_cam)
	grass_cam.position=player.position+Vector3(.6,.36,.1)
	grass_cam.look_at(grass_cam.position+Vector3(-1,-.24,-.15));grass_cam.make_current()
	await capture_world_frame(dir,"grass-close",metrics)
	var overview:=Camera3D.new();overview.fov=50;overview.far=2200;add_child(overview);overview.position=Vector3(360,395,335);overview.look_at(Vector3.ZERO);overview.make_current()
	await capture_world_frame(dir,"overview",metrics)
	var f:=FileAccess.open(dir+"/landscape-metrics.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"resolution":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"quality":quality_name(),"measure":"45 actual Godot frames after 35 frame warmup; desktop only","frames":metrics}, "\t"))
	print("WORLD_QA_OK native outdoor world; no Android FPS claim")
	get_tree().quit(0)

# Fixed viewpoints in the actual playable courtyard, not an isolated mockup.
# Quality stays fixed; HUD off to show the render clearly. No settings/save writes.
func courtyard_lookdev()->void:
	var tier:="detail" if GameState.quality==2 else "eco"
	var renderer:=RenderingServer.get_current_rendering_method()
	if "--lookdev-probe" in OS.get_cmdline_user_args():tier="forward-probe"
	if "--lookdev-garage" in OS.get_cmdline_user_args():tier="garage-candidate"
	if "--lookdev-v9" in OS.get_cmdline_user_args():tier="v9-exterior-candidate"
	if "--lookdev-soft" in OS.get_cmdline_user_args():tier="soft-forward-probe" if "--lookdev-probe" in OS.get_cmdline_user_args() else "soft-light-candidate"
	if "--lookdev-soft-eco" in OS.get_cmdline_user_args():tier="soft-light-eco-candidate"
	if "--lookdev-lawn" in OS.get_cmdline_user_args():tier="lawn-detail-candidate"
	if "--lookdev-lawn-eco" in OS.get_cmdline_user_args():tier="lawn-eco-candidate"
	if "--lookdev-bermuda" in OS.get_cmdline_user_args():tier="bermuda-detail-candidate"
	if "--lookdev-bermuda-eco" in OS.get_cmdline_user_args():tier="bermuda-eco-candidate"
	if "--lookdev-bermuda" in OS.get_cmdline_user_args():get_viewport().msaa_3d=Viewport.MSAA_4X
	if "--lookdev-bermuda-eco" in OS.get_cmdline_user_args():get_viewport().msaa_3d=Viewport.MSAA_2X
	var dir:=ProjectSettings.globalize_path("res://../qa/quality/M1/"+tier)
	DirAccess.make_dir_recursive_absolute(dir)
	hud.hide();player.set_control(false)
	var camera:=Camera3D.new();camera.fov=61.0;camera.near=.04;camera.far=1000
	add_child(camera);camera.make_current()
	var points:Array=[
		["approach",116.0,55.0,1.68,129.0,35.0,2.15],
		["courtyard",119.0,47.5,1.68,131.0,35.0,2.15],
		["glazing",125.0,45.3,1.60,131.0,35.0,1.60],
		["garden-macro",116.0,50.6,.34,121.0,46.0,.21],
		["roofline",113.0,43.0,5.2,128.0,31.0,2.4]
	]
	if "--lookdev-probe" in OS.get_cmdline_user_args():points.resize(1)
	if "--lookdev-lawn" in OS.get_cmdline_user_args() or "--lookdev-lawn-eco" in OS.get_cmdline_user_args() or "--lookdev-bermuda" in OS.get_cmdline_user_args() or "--lookdev-bermuda-eco" in OS.get_cmdline_user_args():
		points.append(["lawn-close",118.2,56.0,.30,120.3,58.7,.07])
		points.append(["lawn-walking",118.2,56.0,1.65,120.3,58.7,.20])
	if "--lookdev-garage" in OS.get_cmdline_user_args():
		points=[["garage-approach",125.0,60.0,1.68,136.0,54.0,1.6],["garage-door-and-detail",137.0,62.0,1.68,136.0,54.0,1.7],["garage-roofline",142.0,62.0,4.6,136.0,54.0,2.1]]
	var metrics:Dictionary={}
	for p in points:
		player.position=geometry.v(p[1],p[2],.08);player.velocity=Vector3.ZERO
		grass.rebuild();geometry.foliage.update_near(true)
		camera.position=geometry.v(p[1],p[2],p[3]);camera.look_at(geometry.v(p[4],p[5],p[6]))
		await capture_world_frame(dir,p[0],metrics)
	var f:=FileAccess.open(dir+"/metrics.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"quality":tier,"renderer":renderer,"material_surface_counts":geometry.material_audit,"fixed_viewpoints":points,"frames":metrics},"\t"))
	print("M1_LOOKDEV_CAPTURED ",tier,"; actual visual review required")
	get_tree().quit(0)

func climate_lookdev()->void:
	var dir:=ProjectSettings.globalize_path("res://../qa/quality/M1/climate-candidate")
	DirAccess.make_dir_recursive_absolute(dir)
	hud.hide();player.set_control(false)
	var cam:=Camera3D.new();cam.fov=61;cam.near=.04;cam.far=1000;add_child(cam);cam.make_current()
	player.position=geometry.v(116,55,.08);grass.rebuild();geometry.foliage.update_near(true)
	cam.position=geometry.v(116,55,1.68);cam.look_at(geometry.v(129,35,2.15))
	var minutes:Dictionary={"night":1320.0}
	for day in range(14):
		var dawn:=float(day)*1440.0+380.0
		if climate.weather_at(dawn).x<.35 and not minutes.has("dawn"):minutes["dawn"]=dawn
		var m:=float(day)*1440.0+780.0
		var w:=climate.weather_at(m)
		if w.y>.8 and not minutes.has("rain"):minutes["rain"]=m
		elif w.x>.5 and w.y<.02 and not minutes.has("cloudy"):minutes["cloudy"]=m
		elif w.x<.3 and not minutes.has("clear"):minutes["clear"]=m
	assert(minutes.size()==5)
	var metrics:Dictionary={};var states:Dictionary={}
	for label in ["dawn","clear","cloudy","rain","night"]:
		climate.absolute_minute=minutes[label]
		climate_director.apply_sample()
		states[label]=climate.sample()
		for i in range(40):await RenderingServer.frame_post_draw
		await capture_world_frame(dir,label,metrics)
		states[label]["engine_audio"]=climate_director.audio_evidence()
	var f:=FileAccess.open(dir+"/metrics.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"states":states,"frames":metrics,"note":"native temporal lookdev; physical weather and lighting candidate, no save writes; engine bus audio measurement, not physical speaker/device qualification"},"	"))
	f.close();print("CLIMATE_LOOKDEV_CAPTURED ",states)
	get_tree().quit(0)

func gate_lookdev(rendered:bool)->void:
	var gate:=geometry.main_gate
	assert(is_instance_valid(gate))
	var dir:=ProjectSettings.globalize_path("res://../qa/quality/M1/gate-candidate")
	DirAccess.make_dir_recursive_absolute(dir)
	var metrics:Dictionary={};var camera:Camera3D
	if rendered:
		camera=Camera3D.new();camera.fov=62;camera.near=.04;camera.far=1000;add_child(camera)
		camera.position=geometry.v(391.5,123,2.0);camera.look_at(geometry.v(400,123,1.0));camera.make_current()
		hud.hide()
		player.position=geometry.v(393,123,.08);grass.rebuild();geometry.foliage.update_near(true)
		await capture_world_frame(dir,"closed",metrics)
		player.first_camera.make_current();hud.show()
	player.position=geometry.v(396.5,122,.10);player.velocity=Vector3.ZERO;player.set_orientation(-PI*.5,-.16)
	for i in range(15):await get_tree().physics_frame
	Input.action_press("forward")
	for i in range(122):await get_tree().physics_frame
	Input.action_release("forward")
	var blocked_x:=player.position.x+200
	assert(blocked_x>398.5 and blocked_x<399.82, "closed gate collision failed: "+str(blocked_x))
	# Setup at a natural interaction distance; the action itself uses raycast + E.
	player.position=geometry.v(397.25,122,.10);player.velocity=Vector3.ZERO;player.set_orientation(-PI*.5,-.16)
	for i in range(5):await get_tree().physics_frame
	assert(player.focused_interactable==gate,"no focused gate: raycast")
	Input.action_press("interact")
	for i in range(2):await get_tree().physics_frame
	Input.action_release("interact")
	for i in range(90):await get_tree().physics_frame
	assert(gate.target_open and not gate.moving and is_equal_approx(gate.swing,PI*.5))
	if rendered:
		hud.hide();camera.make_current()
		player.position=geometry.v(393,123,.08);player.velocity=Vector3.ZERO;grass.rebuild();geometry.foliage.update_near(true)
		await capture_world_frame(dir,"open",metrics)
		player.first_camera.make_current();hud.show()
		player.position=geometry.v(397.25,122,.10);player.velocity=Vector3.ZERO;player.set_orientation(-PI*.5,-.16)
		for i in range(5):await get_tree().physics_frame
	Input.action_press("forward")
	for i in range(145):await get_tree().physics_frame
	Input.action_release("forward")
	var passed_x:=player.position.x+200
	assert(passed_x>401.3,"open gate collision failed: "+str(passed_x))
	var saved:Dictionary=JSON.parse_string(JSON.stringify(gate.state()))
	assert(not gate.toggle(player.global_position),"unsafe close from occupied swing side")
	player.position=geometry.v(397.3,119.09,.10);player.velocity=Vector3.ZERO;player.set_orientation(-PI*.5,-.06)
	for i in range(6):await get_tree().physics_frame
	assert(player.focused_interactable==gate,"open gate post must remain interactable")
	# Button path uses the same queue_interact() as touch HUD.
	player.queue_interact()
	for i in range(100):await get_tree().physics_frame
	assert(not gate.target_open and not gate.moving and gate.swing==0.0)
	assert(gate.restore(saved) and gate.target_open and is_equal_approx(gate.swing,PI*.5))
	var result:Dictionary={"closed_gate_blocked_at_canonical_x":blocked_x,"open_gate_passed_x":passed_x,"E_raycast_open":true,"touch_button_queue_close":true,"unsafe_close_rejected":true,"state_round_trip":true,"canonical_gate":[400,119,127],"rendered_frames":metrics,"note":"Real input-driven native world candidate at existing gate crossing, not house doors or final gameplay qualification."}
	var f:=FileAccess.open(dir+("/native-flow.json" if rendered else "/headless-flow.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"	"));f.close()
	print("ESTATE_GATE_FLOW_OK ",JSON.stringify(result))
	get_tree().quit()


func avatar_lookdev(rendered:bool)->void:
	assert(player.human_candidate)
	var gate:=geometry.main_gate
	assert(is_instance_valid(gate))
	var dir:=ProjectSettings.globalize_path("res://../qa/quality/M1/avatar-controller")
	DirAccess.make_dir_recursive_absolute(dir)
	var metrics:Dictionary={}
	player.position=geometry.v(390.5 if rendered else 393.5,122,.10);player.velocity=Vector3.ZERO;player.set_orientation(-PI*.5,-.14)
	player.set_pov(true)
	for i in range(18):await get_tree().physics_frame
	assert(player.avatar.visible and player.third_camera.current)
	assert(player.motion_state=="Idle")
	if rendered:await capture_world_frame(dir,"idle",metrics)
	var start:=player.position
	Input.action_press("forward")
	for i in range(45):await get_tree().physics_frame
	assert(player.motion_state=="Walk" and player.position.distance_to(start)>.75)
	if rendered:await capture_world_frame(dir,"walking",metrics)
	Input.action_press("run")
	for i in range(24):await get_tree().physics_frame
	assert(player.motion_state=="Jog")
	if rendered:await capture_world_frame(dir,"jogging",metrics)
	Input.action_release("run")
	for i in range(230):await get_tree().physics_frame
	var blocked:=player.position.x+200.0
	assert(blocked>398.5 and blocked<399.82)
	assert(player.motion_state=="Idle","blocked movement must not play walking")
	if is_instance_valid(player.sfx):
		var blocked_counts:Dictionary=player.sfx.event_counts.duplicate()
		for i in range(35):await get_tree().physics_frame
		assert(blocked_counts==player.sfx.event_counts,"blocked avatar produced fake footsteps")
	Input.action_release("forward")
	player.position=geometry.v(397.25,122,.10);player.velocity=Vector3.ZERO;player.set_orientation(-PI*.5,-.16)
	for i in range(8):await get_tree().physics_frame
	assert(player.focused_interactable==gate)
	Input.action_press("interact")
	for i in range(3):await get_tree().physics_frame
	Input.action_release("interact")
	assert(player.motion_state=="Interact" and gate.target_open)
	if rendered:
		for i in range(35):await get_tree().physics_frame
		assert(player.motion_state=="Interact")
		await RenderingServer.frame_post_draw
		var action_frame:=get_viewport().get_texture().get_image()
		assert(action_frame.save_png(dir+"/interacting.png")==OK)
		await capture_world_frame(dir,"interaction",metrics)
	for i in range(125):await get_tree().physics_frame
	assert(player.motion_state=="Idle","action should return to idle")
	player.set_pov(false)
	assert(not player.avatar.visible and player.first_camera.current)
	player.set_pov(true)
	Input.action_press("forward")
	for i in range(230):await get_tree().physics_frame
	Input.action_release("forward")
	assert(player.position.x+200>401.3,"open gate traversal")
	var passed:=player.position.x+200
	player.position=geometry.v(397.3,119.09,.10);player.velocity=Vector3.ZERO
	player.set_orientation(-PI*.5,-.06)
	for i in range(8):await get_tree().physics_frame
	assert(player.focused_interactable==gate)
	player.queue_interact()
	for i in range(3):await get_tree().physics_frame
	assert(player.motion_state=="Interact" and not gate.target_open)
	player.set_control(false)
	assert(not player.human_animator.active)
	var paused:=player.human_animator.current_animation_position
	for i in range(20):await get_tree().physics_frame
	assert(is_equal_approx(paused,player.human_animator.current_animation_position))
	player.set_control(true)
	assert(player.human_animator.active)
	var route_audio:Dictionary={}
	if is_instance_valid(player.sfx):
		assert(int(player.sfx.event_counts.get("gate",0))>=2,"gate effects missing")
		assert(int(player.sfx.event_counts.get("gravel",0))>=1,"actual gravel movement effects missing")
		route_audio=player.sfx.evidence()
	var result:Dictionary={"audio":route_audio,"actual_input_walk_run":true,"closed_blocked_x":blocked,"open_passed_x":passed,"interaction_E":true,"button_queue":true,"pov_toggle":true,"pause_animator":true,"motion_states":player.motion_transitions,"rendered_frames":metrics,"limitations":"No foot IK, jump clip, door grip IK or real Android qualification. Candidate only."}
	var f:=FileAccess.open(dir+("/native-flow.json" if rendered else "/headless-flow.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"	"));f.close()
	print("AVATAR_CONTROLLER_FLOW_OK ",JSON.stringify(result))
	get_tree().quit()


func water_lookdev(planar:bool)->void:
	assert(is_instance_valid(geometry.hydrography))
	var h:Node3D=geometry.hydrography
	var dir:=ProjectSettings.globalize_path("res://../qa/quality/M1/water-"+("planar" if planar else "eco"))
	DirAccess.make_dir_recursive_absolute(dir)
	# Prove actual recessed surface with a downward physics ray.
	for i in range(4):await get_tree().physics_frame
	var space:=get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(geometry.v(398,112,2),geometry.v(398,112,-2),1)
	var hit:=space.intersect_ray(ray)
	assert(not hit.is_empty())
	var bed:Vector3=hit["position"]
	assert(bed.y<-.5,"ditch must not have old flat collision")
	var bridge_ray:=PhysicsRayQueryParameters3D.create(geometry.v(398,123,2),geometry.v(398,123,-2),1)
	var bridge_hit:=space.intersect_ray(bridge_ray)
	assert(not bridge_hit.is_empty() and bridge_hit.position.y>.0,"gate crossing must remain solid")
	var camera:=Camera3D.new();camera.fov=62;camera.near=.04;camera.far=1000;add_child(camera)
	camera.make_current();hud.hide()
	var metrics:Dictionary={}
	if DisplayServer.get_name()!="headless":
		for p in [["ditch-bank",Vector3(393.8,1.2,113.5),Vector3(398,-.30,109)],["gate-approach",Vector3(391.5,1.65,123.0),Vector3(400,.70,123)],["water-close",Vector3(398.2,.22,114.8),Vector3(398.15,-.43,108)],["river-bank",Vector3(424,1.35,119),Vector3(437,-.42,113)]]:
			var pos:Vector3=p[1];var tgt:Vector3=p[2]
			camera.position=geometry.v(pos.x,pos.z,pos.y);camera.look_at(geometry.v(tgt.x,tgt.z,tgt.y))
			player.position=geometry.v(pos.x,pos.z,.08);grass.rebuild();geometry.foliage.update_near(true)
			await capture_world_frame(dir,p[0],metrics)
			if p[0]=="water-close":
				await get_tree().create_timer(.8).timeout
				await RenderingServer.frame_post_draw
				assert(get_viewport().get_texture().get_image().save_png(dir+"/water-close-later.png")==OK)
		if planar:
			var mirror:Image=h.reflection.get_texture().get_image()
			assert(mirror.get_width()>0 and mirror.get_height()>0)
			assert(mirror.save_png(dir+"/actual-mirror-viewport.png")==OK)
	var result:Dictionary={"ditch_width_m":2,"river_width_m":20,"ditch_bed_y":bed.y,"bridge_y":bridge_hit.position.y,"bank_triangles":h.bank_triangles,"collision_channels":h.bank_colliders,"water_surfaces":h.surface_count,"planar_enabled":planar,"frames":metrics,"note":"Visual candidate; water depth reference not site surveyed; not flow hydrology or swimming simulation"}
	var f:=FileAccess.open(dir+"/metrics.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"	"));f.close()
	print("HYDRO_REVIEW_REQUIRED ",JSON.stringify(result));get_tree().quit()


func setup_inventory_candidate()->void:
	candidate_inventory=EstateInventory.new()
	# Developer-only outdoor tool station in canonical machinery yard, not
	# a permanent building or claimed finished workshop furnishing.
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=load("res://assets/generated/house-materials/wood_floor_deck/diffuse.jpg")
	mat.albedo_color=Color("#a99a82");mat.roughness=.83;mat.uv1_triplanar=true;mat.uv1_scale=Vector3.ONE
	geometry.box_visual(349.15,44.67,1.7,.66,.08,.75,mat)
	geometry.collider(349.15,44.67,1.7,.66,.08,.75)
	for x in [349.25,350.65]:
		for z in [44.76,45.18]:
			geometry.box_visual(x,z,.085,.085,.75,.04,mat)
	for row in [["01-can","watering_can_metal_01",349.65,45.0],["02-bucket","wooden_bucket_01",350.42,45.0]]:
		var node:=EstatePickup.new();node.setup(candidate_inventory,row[0],row[1],geometry.v(row[2],row[3],.835))
		add_child(node);candidate_tools[row[0]]=node
	player.configure_inventory(candidate_inventory);player.interaction_enabled=true
	player.position=geometry.v(349.65,47.2,.10);player.set_orientation(0,-.34)

func refresh_inventory_label()->void:
	if not is_instance_valid(inventory_label):return
	var held:String=candidate_inventory.equipped
	inventory_label.text=str(candidate_inventory.slots().size())+"/8 | "+("Empty hand" if held=="" else str(candidate_inventory.items[held]["kind"]).replace("_"," ").replace(" 01",""))

func inventory_world_lookdev(rendered:bool)->void:
	assert(candidate_inventory!=null and player.human_candidate)
	var dir:=ProjectSettings.globalize_path("res://../qa/quality/M1/inventory-world")
	DirAccess.make_dir_recursive_absolute(dir)
	player.set_pov(true);player.position=geometry.v(349.65,47.2,.10);player.velocity=Vector3.ZERO;player.set_orientation(0,-.34)
	for i in range(15):await get_tree().physics_frame
	assert(player.focused_interactable==candidate_tools["01-can"],"actual world pickup ray failed")
	Input.action_press("interact")
	for i in range(3):await get_tree().physics_frame
	Input.action_release("interact")
	assert(candidate_inventory.slots()==["01-can"] and player.motion_state=="Pickup")
	for i in range(60):await get_tree().physics_frame
	player.queue_inventory_action("equip_toggle")
	for i in range(5):await get_tree().physics_frame
	assert(candidate_inventory.equipped=="01-can" and player.equipped_model.get_parent()==player.equip_attachment)
	var metrics:Dictionary={}
	if rendered:
		await capture_world_frame(dir,"equipped-third-person",metrics)
		player.set_pov(false);await capture_world_frame(dir,"equipped-first-person",metrics);player.set_pov(true)
	var before:=player.equipped_model.global_position
	player.set_orientation(PI*.5,-.1)
	Input.action_press("forward")
	for i in range(45):await get_tree().physics_frame
	Input.action_release("forward")
	var moved:=player.equipped_model.global_position.distance_to(before)
	assert(moved>.65)
	var stored:Dictionary=candidate_inventory.state()
	var f:=FileAccess.open(dir+"/state-roundtrip.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(stored));f.close()
	for i in range(12):await get_tree().physics_frame
	player.queue_inventory_action("drop_equipped")
	for i in range(4):await get_tree().physics_frame
	assert(candidate_inventory.equipped=="" and candidate_inventory.slots().is_empty() and candidate_tools["01-can"].mesh_model.visible)
	if rendered:await capture_world_frame(dir,"dropped",metrics)
	var recovered:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(dir+"/state-roundtrip.json"))
	assert(candidate_inventory.restore(recovered) and candidate_inventory.equipped=="01-can")
	assert(is_instance_valid(player.sfx) and player.sfx.available)
	assert(int(player.sfx.event_counts.get("metal",0))>=3,"inventory effects absent")
	assert(int(player.sfx.event_counts.get("dirt",0))>=1,"actual farm soil footsteps absent")
	var result:Dictionary={"audio":player.sfx.evidence(),"first_arm":is_instance_valid(player.first_arm_model),"actual_estate_zone":"machinery","canonical_station":[350,45],"pickup_E":true,"equip_button":true,"rig_wrist":true,"first_third_pov":true,"held_movement_m":moved,"drop_ground":true,"file_state_roundtrip":true,"rendered_frames":metrics,"candidate_save_separate":true}
	f=FileAccess.open(dir+("/native-flow.json" if rendered else "/headless-flow.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"	"));f.close()
	print("INVENTORY_WORLD_FLOW_OK ",JSON.stringify(result));get_tree().quit()


func ground_sound_surface(pos:Vector3)->String:
	var x:float=pos.x+200.0;var z:float=pos.z+125.0
	if x>390 and x<416 and z>119 and z<127:return "gravel"
	if x>416 and x<422:return "gravel" # access-road Foley stand-in pending asphalt
	if is_instance_valid(grass) and grass.vegetated(pos.x,pos.z):return "grass"
	return "dirt"

