extends "res://estate_a56_visual.gd"
const Ground=preload("res://ground_a57.gd")
var ground_a57:GroundA57
var a57_records:Array=[]
func apply_ground_a57(h:EstateHomesteadA30)->void:
 ground_a57=Ground.new();ground_a57.name="ActualCourtyardHeightfieldA57";h.garden.add_child(ground_a57);ground_a57.apply_home(h,lawn_a54,stream_a54)
 # Worldwide texture tone and scanned AO/roughness; no unproven full-estate heightfield claim.
 ground_a57.apply_world_materials(geometry)
 stream_a54.refresh(true)
func a57_shot(s:Dictionary,tag:String)->void:
 set_time_a55(720.);await staged_view(s.at,s.target);lawn_a54.refresh(true);stream_a54.refresh(true);var row:=await measure(s.id,tag);if ground_a57:row["terrain"]=ground_a57.proof()
 a57_records.append(row)
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/ground-a57/rev2/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);apply_new_candidate();apply_palette_and_lighting();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 finish_a56=Finish.new();h.house.add_child(finish_a56);finish_a56.apply_house(h);finish_a56.add_warm_facade_lamps(lights_a55,h)
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"path-close","at":Vector2(126.,43.),"target":geometry.v(125.5,40.5,.02)},{"id":"grass-bed","at":Vector2(124.7,46.5),"target":geometry.v(122.8,44.,.03)},{"id":"crop-lane","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.0)}]
 for s in sites:await a57_shot(s,"before")
 apply_ground_a57(h);assert(ground_a57.stones==19 and ground_a57.vertices>20000 and ground_a57.mesh_node.get_child_count()>0)
 for s in sites:await a57_shot(s,"after")
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":a57_records,"terrain":ground_a57.proof(),"lawn_sites":lawn_a54.sites.size(),"physical_android":false,"worldwide_material_update":true,"physical_heightfield":"31 x 31.5 m private courtyard only"},"\t"));f.close();print("A57_WORLD_NATIVE_PASS ",a57_records.size()," ",ground_a57.proof());get_tree().quit()
