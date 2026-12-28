extends "res://estate_a57_visual.gd"
const Road58=preload("res://farm_road_a58.gd")
const Garden58=preload("res://garden_batch_a58.gd")
var road58:FarmRoadA58
var garden58:Node3D
var a58_records:Array=[]
func stage58(site:Dictionary,tag:String)->void:
 set_time_a55(720.);await staged_view(site.at,site.target);lawn_a54.refresh(true);stream_a54.refresh(true);a58_records.append(await measure(site.id,tag))
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/road-a58/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);apply_new_candidate();apply_palette_and_lighting();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;finish_a56=Finish.new();h.house.add_child(finish_a56);finish_a56.apply_house(h);finish_a56.add_warm_facade_lamps(lights_a55,h);apply_ground_a57(h)
 var sites=[{"id":"main-road","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.0)},{"id":"main-road-close","at":Vector2(121.,121.7),"target":geometry.v(125.,123.4,.02)},{"id":"garden-path","at":Vector2(126.,43.),"target":geometry.v(125.5,40.5,.02)},{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)}]
 for s in sites:await stage58(s,"before")
 road58=Road58.new();geometry.add_child(road58);for m in geometry.terrain_materials:road58.configure_material(m,"res://estate_terrain_a58.gdshader","road_","gravel_road")
 road58.build(geometry.terrain_materials[0]);road58.configure_material(ground_a57.material,"res://courtyard_a58_ground.gdshader","path_","grass_path_3")
 for s in sites:await stage58(s,"surface-after")
 garden58=Garden58.new();h.garden.add_child(garden58);garden58.tune_and_batch(h.garden)
 for s in sites.slice(2):await stage58(s,"plant-batch-after")
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":a58_records,"road":road58.proof(),"garden":garden58.proof(),"physical_android":false,"road_coverage":"three canonical main rectangles, 3030 square meters; remaining road area not physically enhanced yet"},"\t"));f.close();print("A58_NATIVE_WORLD_PASS ",a58_records.size());get_tree().quit()
