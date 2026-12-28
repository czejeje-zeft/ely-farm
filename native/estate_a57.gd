extends "res://estate_a55.gd"
const Finish57=preload("res://house_finish_a56.gd")
const Ground57=preload("res://ground_a57.gd")
var ground57:GroundA57
var finish57:Node3D
var qa57:bool=false
var resume57:bool=false
func use_a56_facade()->bool:return true
func a33_path()->String:return "user://elyfarm-a57-qa-save.json" if qa57 or resume57 else "user://elyfarm-a57-save.json"
func _ready()->void:
 qa57="--a57-ground-qa" in OS.get_cmdline_user_args();resume57="--a57-resume-qa" in OS.get_cmdline_user_args()
 await super._ready();var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 if use_a56_facade():finish57=Finish57.new();h.house.add_child(finish57);finish57.apply_house(h);finish57.add_warm_facade_lamps(lights_a55,h)
 ground57=Ground57.new();h.garden.add_child(ground57);ground57.apply_home(h,lawn_a54,stream_a54);ground57.apply_world_materials(geometry);stream_a54.refresh(true);apply_a55_sample(climate.sample());assert(not lookdev_mode)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a57/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A57"
 if qa57:call_deferred("route57")
 elif resume57:call_deferred("resume_route57")
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a57.tscn")
func route57()->void:
 player.set_pov(false);var start:float=climate.absolute_minute;await walk_a30(home_target(3.9,15.),"actual relief garden path");await aim_a30(home_target(3.35,12.)+Vector3.UP*.1);await shot_a30("01-path-view")
 var p:=home_target(4.20,15.6);var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.22,p-Vector3.UP*.25);ray.exclude=[player.get_rid()];var hit:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(ray);assert(not hit.is_empty() and hit.collider.get_parent()==ground57.mesh_node,"actual new heightfield collision ray")
 await walk_a30(home_target(3.35,11.7),"actual terrain to porch ramp");await walk_a30(home_target(3.35,10.14),"actual deck");var door:EstateDoor=home.house.doors["front-entry"];await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0.)));assert(player.focused_interactable==door);await tap_a30("interact");await wait_ticks(70);assert(door.opened and not door.moving);await walk_a30(home_target(3.35,8.1),"actual interior");await walk_a30(home_target(3.35,10.14),"actual exit");await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0.)));assert(player.focused_interactable==door);await tap_a30("interact");await wait_ticks(70);assert(not door.opened and not door.moving);await walk_a30(home_target(3.35,11.7),"actual ramp down");await walk_a30(home_target(3.9,15.),"actual relief path return");assert(write_a30_save());var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":DisplayServer.get_name()!="headless","actual_walk_m":travel_m,"collision_world_y":hit.position.y,"heightfield":ground57.proof(),"clock_minutes":climate.absolute_minute-start,"door_closed":not door.opened,"fixture_count":lights_a55.fixture_count,"animals_active":living.process_mode!=Node.PROCESS_MODE_DISABLED},"\t"));f.close();print("A57_PLAYABLE_ROUTE_PASS ",travel_m," real terrain collider ",hit.position.y);get_tree().quit()
func resume_route57()->void:
 assert(loaded.get("version",0)==2 and not home.house.doors["front-entry"].opened and not lookdev_mode and lights_a55.fixture_count==48);assert(ground57.mesh_node.get_child_count()>0);await shot_a30("02-continue-estate");print("A57_PLAYABLE_CONTINUE_PASS ",climate.time_label());get_tree().quit()
