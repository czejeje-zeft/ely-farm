extends "res://estate_a31.gd"
var gh:GreenhouseA16Builder
var qa_a32:bool=false
var resume_a32:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA32.new()
func _ready()->void:
 qa_a32="--a32-greenhouse-qa" in OS.get_cmdline_user_args()
 resume_a32="--a32-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 gh=(geometry as EstateGeometryA32).greenhouse
 save_path="user://elyfarm-a32-qa-save.json" if qa_a32 or resume_a32 else "user://elyfarm-a32-save.json"
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M3/greenhouse-a32/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | GREENHOUSE A32"
 if qa_a32:call_deferred("greenhouse_route_a32")
 elif resume_a32:call_deferred("verify_a32_resume")
func candidate_saved_state()->Dictionary:
 gh=(geometry as EstateGeometryA32).greenhouse
 save_path="user://elyfarm-a32-qa-save.json" if qa_a32 or resume_a32 else "user://elyfarm-a32-save.json"
 var d:Dictionary=super.candidate_saved_state()
 if not d.is_empty() and not gh.restore_snapshot(d.get("greenhouse",{})):
  loaded={};return {}
 return d
func save_and_menu()->void:
 if write_a30_save():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a32.tscn")
func toggle_pause()->void:
 super.toggle_pause()
 if gh:gh.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
func toggle_map()->void:
 super.toggle_map()
 if gh:gh.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if gh:d["greenhouse"]=gh.snapshot()
 return d
func local_go(x:float,z:float,label:String)->void:
 await walk_a30(gh.to_global(Vector3(x,.03,z)),label)
func greenhouse_route_a32()->void:
 # Camera/actor starts at the canonical accessible apron; gameplay then
 # uses only movement and real interaction inputs, not component toggles.
 player.position=gh.to_global(Vector3(.25,.035,14.15));player.velocity=Vector3.ZERO;player.set_pov(false);player.set_orientation(0.,-.04)
 for i in range(10):await get_tree().physics_frame
 await shot_a30("01-greenhouse-source-exterior")
 Input.action_press("forward");for i in range(75):await get_tree().physics_frame
 Input.action_release("forward");var blocked:float=gh.to_local(player.global_position).z;assert(blocked>12.78 and blocked<13.25,"closed door must stop body")
 await local_go(.25,13.55,"front-clear");player.set_orientation(0.,-.04);for i in range(8):await get_tree().physics_frame
 assert(player.focused_interactable==gh.door_front,"greenhouse raycast");await tap_a30("interact");for i in range(70):await get_tree().physics_frame
 assert(gh.door_front.opened and not gh.door_front.moving)
 await local_go(0.,11.66,"front entrance");await shot_a30("02-greenhouse-aisle")
 await local_go(.18,11.55,"valve approach");var before:float=gh.valve.moisture;player.set_orientation(-PI*.5,-.42);for i in range(8):await get_tree().physics_frame
 assert(player.focused_interactable==gh.valve,"actual valve focus");await tap_a30("interact");assert(gh.valve.active)
 for i in range(180):await get_tree().physics_frame
 var wet:float=gh.valve.moisture;assert(wet>before+.016);await tap_a30("interact");assert(not gh.valve.active);await shot_a30("03-greenhouse-valve")
 var hold:float=gh.valve.moisture;toggle_pause();for i in range(60):await get_tree().physics_frame
 assert(is_equal_approx(gh.valve.moisture,hold));toggle_pause()
 await local_go(.12,10.15,"crop approach");player.set_orientation(-PI*.5,-.78);for i in range(8):await get_tree().physics_frame
 assert(player.focused_interactable==gh.harvest);await tap_a30("interact");assert(gh.harvest.harvested and gh.harvest.basket_count==1);await shot_a30("04-greenhouse-harvest")
 await local_go(0.,10.55,"aisle");await local_go(0.,0.,"middle aisle");await shot_a30("05-greenhouse-crop-rows")
 assert(write_a30_save());var data:=GameState.read_json(save_path);assert(data.greenhouse.harvest.basket_lettuce==1 and data.greenhouse.front.open)
 var report={"rendered":DisplayServer.get_name()!="headless","replacement":(geometry as EstateGeometryA32).greenhouse_replacement,"world_footprint":[70.,75.,10.,25.],"source_plant_instances":gh.plant_instances,"real_route":route_a30,"closed_door_blocked_at_z":blocked,"moisture_before":before,"after":wet,"harvest":gh.harvest.state(),"persisted_snapshot":data.greenhouse,"renders":evidence_a30,"physical_android":false,"limitations":"one real functional bay; remaining three original proxies, not visual acceptance"}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close();print("ESTATE_A32_GREENHOUSE_OK ",report);get_tree().quit()

func verify_a32_resume()->void:
 assert(not loaded.is_empty() and loaded.has("greenhouse"))
 assert(gh.harvest.harvested and gh.harvest.basket_count==1 and gh.door_front.opened and not gh.valve.active)
 var pos:=Vector3(loaded.position[0],loaded.position[1],loaded.position[2]);assert(player.position.distance_to(pos)<.3)
 assert(absf(gh.valve.moisture-float(loaded.greenhouse.valve.moisture))<.003)
 await shot_a30("06-greenhouse-resume")
 var proof={"rendered":DisplayServer.get_name()!="headless","position_plan":[player.position.x+200.,player.position.z+125.],"greenhouse":gh.snapshot(),"restored_saved_position":true}
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"	"));f.close();print("ESTATE_A32_RESUME_OK ",proof);get_tree().quit()
