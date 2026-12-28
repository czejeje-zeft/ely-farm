extends "res://estate_a62_performance.gd"
const Global63=preload("res://global_micro_a63.gd")
var gm63:Node3D
var records63:Array=[]
func capture63(s:Dictionary,tag:String)->void:
 set_time_a55(720.);await staged_view(s.at,s.target);lawn_a54.refresh(true);stream_a54.refresh(true);micro59.refresh(true);if gm63:gm63.refresh(true)
 var row:=await measure(s.id,tag);if gm63:row["micro"]=gm63.proof()
 records63.append(row)
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/global-micro-a63/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);apply_new_candidate();apply_palette_and_lighting();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;apply_ground_a57(h);micro59=Micro59.new();h.garden.add_child(micro59);micro59.install(ground_a57,0);flag60=Stone60.new();h.garden.add_child(flag60);flag60.replace_path(h);garden58=Garden58.new();h.garden.add_child(garden58);garden58.tune_and_batch(h.garden);assert(lights_a55.fixture_count==45 and not is_instance_valid(finish_a56))
 road58=Road58.new();geometry.add_child(road58);for m in geometry.terrain_materials:road58.configure_material(m,"res://estate_terrain_a58.gdshader","road_","gravel_road")
 assert(road58.remove_old_overlays(geometry)==2);road58.build(geometry.terrain_materials[0]);get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED;lights_a55.shadow_budget=1;lights_a55.optimized_mode=true;geometry.sun.directional_shadow_max_distance=16.
 fixture_batch=Batch62.new();lights_a55.add_child(fixture_batch);fixture_batch.batch(lights_a55,4.5);fixture_batch.set_batched(true)
 var sites=[{"id":"farm-road-eye","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.0)},{"id":"farm-road-ground","at":Vector2(121.,121.7),"target":geometry.v(125.,123.4,.02)},{"id":"crop-soil-ground","at":Vector2(120.,119.),"target":geometry.v(120.6,116.5,.03)},{"id":"forage-field-edge","at":Vector2(123.,127.),"target":geometry.v(125.,130.,.04)}]
 for s in sites:await capture63(s,"before")
 gm63=Global63.new();geometry.add_child(gm63);gm63.install(geometry,0);for s in sites:await capture63(s,"micro-after")
 gm63.set_clay(true);await capture63(sites[1],"micro-clay");gm63.set_clay(false)
 # Diagnostic low camera on the actual road, not a separate isolated material lab.
 var cam:=get_viewport().get_camera_3d();var macro:=Camera3D.new();add_child(macro);macro.position=geometry.v(121.5,122.1,.35);macro.look_at(geometry.v(123.,122.6,.04),Vector3.UP);macro.current=true;gm63.refresh(true);var row:=await measure("road-low-diagnostic","micro-pbr");row["micro"]=gm63.proof();records63.append(row);gm63.set_clay(true);geometry.sun.rotation_degrees=Vector3(-19.,-64.,0.);geometry.sun.light_energy=1.5;row=await measure("road-low-diagnostic","micro-clay");row["micro"]=gm63.proof();records63.append(row);gm63.set_clay(false);cam.current=true;macro.queue_free()
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":records63,"global_micro":gm63.proof(),"physical_android":false,"facade":"A55 unchanged","note":"Near rendered geometry outside yard replaces ground/road surface via clip, existing physical base collision retained."},"\t"));f.close();print("A63_GLOBAL_MICRO_NATIVE_PASS ",records63.size());get_tree().quit()
