extends "res://estate_a58_visual.gd"
const Micro59=preload("res://micro_surface_a59.gd")
var micro59:Node3D
var a59_records:Array=[]
func capture59(s:Dictionary,tag:String)->void:
 set_time_a55(720.);await staged_view(s.at,s.target);lawn_a54.refresh(true);stream_a54.refresh(true);if micro59:micro59.refresh(true)
 var row:=await measure(s.id,tag);if micro59:row["micro"]=micro59.proof()
 a59_records.append(row)
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/micro-a59/rev2/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);apply_new_candidate();apply_palette_and_lighting();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;finish_a56=Finish.new();h.house.add_child(finish_a56);finish_a56.apply_house(h);finish_a56.add_warm_facade_lamps(lights_a55,h);apply_ground_a57(h)
 var sites=[{"id":"path-close","at":Vector2(126.,43.),"target":geometry.v(125.5,40.5,.02)},{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"grass-bed","at":Vector2(124.7,46.5),"target":geometry.v(122.8,44.,.03)}]
 for s in sites:await capture59(s,"a57-before")
 micro59=Micro59.new();h.garden.add_child(micro59);micro59.install(ground_a57,0)
 for s in sites:await capture59(s,"a59-micro-pbr")
 micro59.set_clay(true);await capture59(sites[0],"a59-clay-world");micro59.set_clay(false)
 # Fix the exact rejected road overlap; no old A50 plane over the new relief.
 road58=Road58.new();geometry.add_child(road58);for m in geometry.terrain_materials:road58.configure_material(m,"res://estate_terrain_a58.gdshader","road_","gravel_road")
 var removed:int=road58.remove_old_overlays(geometry);assert(removed==2);road58.build(geometry.terrain_materials[0]);var road_view={"id":"main-road","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.0)};await capture59(road_view,"a58-road-no-overlay")
 # A measured Eco test, not a claim about physical Android hardware.
 get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED;lights_a55.shadow_budget=1
 for s in sites:await capture59(s,"a59-eco")
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":a59_records,"micro":micro59.proof(),"road":road58.proof(),"old_road_planes_removed":removed,"physical_android":false,"note":"Fine vertices physically displace from source height, old render clipped rather than overlaid. Original coarse collision retained for <=2cm extra relief."},"\t"));f.close();print("A59_WORLD_NATIVE_PASS ",a59_records.size());get_tree().quit()
