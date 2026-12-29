extends "res://estate_a57.gd"
const Micro60=preload("res://micro_surface_a59.gd")
const Stone60=preload("res://flagstone_a60.gd")
const Road60=preload("res://farm_road_a58.gd")
const Garden60=preload("res://garden_batch_a58.gd")
var micro60:Node3D
var stone60:Node3D
var road60:Node3D
var garden60:Node3D
var qa60:bool=false
var resume60:bool=false
func qa_label60()->String:return "A60"
func use_prebuilt_road_a128()->bool:return false
func a33_path()->String:return "user://elyfarm-a60-qa-save.json" if qa60 or resume60 else "user://elyfarm-a60-save.json"
func _ready()->void:
 qa60="--a60-ground-qa" in OS.get_cmdline_user_args();resume60="--a60-resume-qa" in OS.get_cmdline_user_args();await super._ready();var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 micro60=Micro60.new();h.garden.add_child(micro60);micro60.install(ground57,GameState.quality);stone60=Stone60.new();h.garden.add_child(stone60);stone60.replace_path(h);garden60=Garden60.new();h.garden.add_child(garden60);garden60.tune_and_batch(h.garden)
 road60=Road60.new();road60.use_prebuilt_a128=use_prebuilt_road_a128();geometry.add_child(road60);for m in geometry.terrain_materials:road60.configure_material(m,"res://estate_terrain_a58.gdshader","road_","gravel_road")
 assert(road60.remove_old_overlays(geometry)==2);road60.build(geometry.terrain_materials[0]);assert(not lookdev_mode)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a60/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A60"
 if qa60:call_deferred("route60")
 elif resume60:call_deferred("resume_route60")
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a60.tscn")
func route60()->void:
 player.set_pov(false);var start:float=climate.absolute_minute;var p:=home.to_global(home.stone_positions[7]);await wait_ticks(12);var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.30,p-Vector3.UP*.10);ray.exclude=[player.get_rid()];var hit:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(ray);assert(not hit.is_empty() and hit.collider.get_parent()==stone60,"real sloped flagstone collider")
 await walk_a30(home_target(3.9,15.),"actual stone path");await aim_a30(home_target(3.35,12.)+Vector3.UP*.06);await shot_a30("01-actual-flagstone-path");await walk_a30(home_target(3.35,11.7),"actual slab edges to porch");await walk_a30(home_target(3.35,10.14),"actual deck");var door:EstateDoor=home.house.doors["front-entry"];await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0.)));assert(player.focused_interactable==door);await tap_a30("interact");await wait_ticks(70);assert(door.opened and not door.moving);await walk_a30(home_target(3.35,8.1),"actual interior");await walk_a30(home_target(3.35,10.14),"actual exit");await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0.)));assert(player.focused_interactable==door);await tap_a30("interact");await wait_ticks(70);assert(not door.opened and not door.moving);await walk_a30(home_target(3.35,11.7),"actual ramp down");await walk_a30(home_target(3.9,15.),"actual slate path return")
 var garden_m:float=travel_m;player.position=geometry.v(120.,123.,.13);player.velocity=Vector3.ZERO;await wait_ticks(12);var rp:=geometry.v(120.,123.,.3);var rr:=PhysicsRayQueryParameters3D.create(rp,rp-Vector3.UP*.4);rr.exclude=[player.get_rid()];var r:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(rr);assert(not r.is_empty() and r.collider.get_parent().name.begins_with("PhysicalRuttedFarmLane"),"real road relief collision");await walk_a30(geometry.v(130.,123.),"actual road 10m traversal");await aim_a30(geometry.v(166.,123.,.9));await shot_a30("02-actual-farm-road");assert(write_a30_save())
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":DisplayServer.get_name()!="headless","actual_garden_m":garden_m,"actual_road_m":travel_m-garden_m,"stone_ray_y":hit.position.y,"road_ray_y":r.position.y,"flagstones":stone60.proof(),"micro":micro60.proof(),"road":road60.proof(),"door_closed":not door.opened,"clock_advanced":climate.absolute_minute-start,"fixture_count":lights_a55.fixture_count,"a56_facade":use_a56_facade(),"small_step_count":player.small_step_count},"\t"));f.close();print(qa_label60()+"_PLAYABLE_ROUTE_PASS garden ",garden_m," road ",travel_m-garden_m);get_tree().quit()
func resume_route60()->void:
 assert(loaded.get("version",0)==2 and not home.house.doors["front-entry"].opened and not lookdev_mode and stone60.collider_count==19 and road60.segments==30);await shot_a30("03-continue-road");print(qa_label60()+"_PLAYABLE_CONTINUE_PASS ",climate.time_label());get_tree().quit()
