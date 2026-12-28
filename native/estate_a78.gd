extends "res://estate_a71.gd"
const Quality78=preload("res://mobile_quality_a76.gd")
const Ground78=preload("res://ground_a74_materials.gd")
const Player78=preload("res://estate_player_a77.gd")
const GrainRib78=preload("res://architecture_a75_rib_lod.gd")
const SETTINGS78="user://elyfarm-a78-settings.json"
var policy78:Quality78=Quality78.new()
var qa78:bool=false
var resume78:bool=false
var adapt78:CheckButton
var ground_look78:RefCounted
var grain_ribs78:Node
var last_visual78_us:int=0
func qa_label60()->String:return "A78"
func a33_path()->String:return "user://elyfarm-a78-qa-save.json" if qa78 or resume78 else "user://elyfarm-a78-save.json"
func legacy_adaptive_scale_enabled()->bool:return false
func create_player()->EstatePlayer:return Player78.new()
func use_mobile_hud()->bool:return OS.has_feature("mobile") or "--a78-ui-mobile-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a78-ui-qa-settings.json" if "--a78-ui-qa" in OS.get_cmdline_user_args() else SETTINGS78
func _ready()->void:
 qa78="--a78-ground-qa" in OS.get_cmdline_user_args();resume78="--a78-resume-qa" in OS.get_cmdline_user_args();await super._ready()
 assert(lights_a55.fixture_count==45 and not use_a56_facade())
 grain_ribs78=GrainRib78.new();grain_ribs78.name="ResolvedGrainRibLOD";geometry.add_child(grain_ribs78);grain_ribs78.install(geometry as EstateGeometryA52);assert(grain_ribs78.metrics().physical_ribs_retained==264 and grain_ribs78.metrics().rib_batches==2)
 if DisplayServer.get_name()!="headless":
  ground_look78=Ground78.new();var proof:Dictionary=ground_look78.apply(ground57,micro60,gm66,stone60,lawn_a54,stream_a54)
  assert(proof.exact_physical_stones==19 and proof.leaf_materials_swapped==25 and proof.ground_materials_swapped==7);print("A78_ACTUAL_A74_GROUND ",proof)
 apply_quality()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a78/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A78"
 if qa78:call_deferred("route60")
 elif resume78:call_deferred("resume_route60")
func quality_name()->String:
 if not policy78:return super.quality_name()
 return policy78.effective_label()
func apply_quality()->void:
 GameState.quality=0;super.apply_quality();policy78.configure(GameState.render_quality,GameState.adaptive_resolution and not qa78 and not resume78)
 var preset:Dictionary=policy78.preset();policy78.apply_scale(get_viewport());Engine.max_fps=int(preset.target_fps);get_viewport().msaa_3d=int(preset.msaa) as Viewport.MSAA
 if geometry and lights_a55:
  geometry.sun.directional_shadow_max_distance=float(preset.shadow_distance);lights_a55.shadow_budget=int(preset.shadow_budget)
 if is_instance_valid(adapt78):adapt78.set_pressed_no_signal(GameState.adaptive_resolution);adapt78.disabled=GameState.render_quality==2
 if is_instance_valid(quality_button):quality_button.text="Graphics: "+quality_name()
 if is_instance_valid(pause_ui) and not qa78 and not resume78:save_quality78()
func make_pause()->void:
 super.make_pause()
 adapt78=CheckButton.new();adapt78.text="Adaptive resolution (Eco/Balanced)";adapt78.custom_minimum_size.y=48;adapt78.set_pressed_no_signal(GameState.adaptive_resolution);adapt78.disabled=GameState.render_quality==2
 for conn in quality_button.pressed.get_connections():quality_button.pressed.disconnect(conn.callable)
 quality_button.pressed.connect(func():GameState.render_quality=(GameState.render_quality+1)%3;apply_quality();save_quality78())
 var box:Control=quality_button.get_parent();box.add_child(adapt78);box.move_child(adapt78,quality_button.get_index()+1)
 adapt78.toggled.connect(func(on:bool):GameState.adaptive_resolution=on;apply_quality();save_quality78())
func save_quality78()->void:
 if not qa78 and not resume78:GameState.write_json(settings_path(),{"quality":GameState.render_quality,"sensitivity":GameState.sensitivity,"adaptive_resolution":GameState.adaptive_resolution})
func _process(dt:float)->void:
 super._process(dt)
 if not is_instance_valid(player) or not is_instance_valid(pause_ui):return
 var now:=Time.get_ticks_usec();var ms:=float(now-last_visual78_us)/1000. if last_visual78_us>0 else dt*1000.;last_visual78_us=now
 var active:=not lookdev_mode and not pause_ui.visible and not map_ui.visible and (OS.has_feature("mobile") or get_window().has_focus())
 if policy78.observe(ms,ms/1000.,active):
  policy78.apply_scale(get_viewport())
  if is_instance_valid(quality_button):quality_button.text="Graphics: "+quality_name()
func shot_a30(name:String)->void:
 if is_instance_valid(grain_ribs78) and (name=="02-actual-farm-road" or name=="03-continue-road"):
  grain_ribs78.refresh();var proof:Dictionary=grain_ribs78.metrics()
  if DisplayServer.get_name()!="headless":
   assert(proof.visual_batches.size()==2)
   for batch in proof.visual_batches:assert(not batch.visible and batch.projected_rib_px<1.,"far rib LOD avoids subpixel moire")
  print("A78_GRAIN_RIB_PROOF ",proof)
 await super.shot_a30(name)
func save_and_menu()->void:
 if write_a30_save():save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a78.tscn")
