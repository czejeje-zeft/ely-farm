extends "res://estate_a55_lighting_visual.gd"
# Playable candidate uses the exact reviewed visual code, but never profiler freeze or auto quit.
var live_tick:float=0.
var qa_a55:bool=false
var resume_a55:bool=false
func profile_enabled()->bool:return false
func a33_path()->String:return "user://elyfarm-a55-qa-save.json" if qa_a55 or resume_a55 else "user://elyfarm-a55-save.json"
func _ready()->void:
 qa_a55="--a55-lighting-qa" in OS.get_cmdline_user_args();resume_a55="--a55-resume-qa" in OS.get_cmdline_user_args()
 await super._ready();assert(not lookdev_mode and living.process_mode!=Node.PROCESS_MODE_DISABLED and fish_school.process_mode!=Node.PROCESS_MODE_DISABLED)
 apply_new_candidate();apply_palette_and_lighting();climate_director.process_priority=-5;apply_quality();apply_a55_sample(climate.sample())
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a55/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A55"
 if qa_a55:call_deferred("play_lighting_route")
 elif resume_a55:call_deferred("verify_lighting_resume")
func apply_quality()->void:
 super.apply_quality()
 if lights_a55:
  lights_a55.shadow_budget=[1,2,3][GameState.quality];get_viewport().msaa_3d=Viewport.MSAA_DISABLED if GameState.quality==0 else Viewport.MSAA_2X
  geometry.sun.directional_shadow_max_distance=[22.,28.,36.][GameState.quality]
  if RenderingServer.get_current_rendering_method()=="forward_plus":get_viewport().use_taa=GameState.quality>=1
func _process(dt:float)->void:
 super._process(dt)
 if not lights_a55:return
 live_tick+=dt
 if live_tick>=.25:live_tick=0.;apply_a55_sample(climate.sample())
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a55.tscn")
func play_lighting_route()->void:
 player.set_pov(false);climate.absolute_minute=1065.;climate_director.apply_sample();apply_a55_sample(climate.sample())
 var before:Dictionary=lights_a55.metrics();var start:float=climate.absolute_minute
 await walk_a30(home_target(3.9,15.),"actual garden path dusk");await walk_a30(home_target(3.35,11.7),"actual porch ramp");await walk_a30(home_target(3.35,10.14),"actual deck")
 var door:EstateDoor=home.house.doors["front-entry"];await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0.)));assert(player.focused_interactable==door);await tap_a30("interact");await wait_ticks(70);assert(door.opened and not door.moving)
 await walk_a30(home_target(3.35,8.1),"actual illuminated living room");await aim_a30(home_target(1.1,7.7)+Vector3.UP);await shot_a30("01-interior-clock-live")
 await walk_a30(home_target(3.35,10.14),"actual return to deck");await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0.)));assert(player.focused_interactable==door);await tap_a30("interact");await wait_ticks(70);assert(not door.opened and not door.moving)
 await walk_a30(home_target(3.35,11.7),"actual ramp down");await walk_a30(home_target(3.9,15.),"actual garden path");await aim_a30(home_target(3.35,9.2)+Vector3.UP*1.3);await shot_a30("02-house-at-dusk-closed-door")
 var after:Dictionary=lights_a55.metrics();assert(climate.absolute_minute>start+6.);assert(after.groups.outside.total_energy>before.groups.outside.total_energy);assert(write_a30_save());var f:=FileAccess.open(out_a30.path_join("live-route.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_minutes_advanced":climate.absolute_minute-start,"actual_walk_m":travel_m,"door_closed":not door.opened,"clock_before":before,"clock_after":after,"frozen":lookdev_mode,"actual_native":DisplayServer.get_name()!="headless","animals_active":living.process_mode!=Node.PROCESS_MODE_DISABLED,"fish_active":fish_school.process_mode!=Node.PROCESS_MODE_DISABLED},"\t"));f.close();print("A55_PLAYABLE_ROUTE_PASS ",travel_m," minutes ",climate.absolute_minute-start);get_tree().quit()
func verify_lighting_resume()->void:
 assert(loaded.get("version",0)==2 and not home.house.doors["front-entry"].opened and not lookdev_mode);assert(absf(climate.absolute_minute-float(loaded.climate.absolute_minute))<8.);assert(lights_a55.fixture_count==45);await shot_a30("03-continued-lit-estate");print("A55_PLAYABLE_CONTINUE_PASS ",climate.time_label());get_tree().quit()
