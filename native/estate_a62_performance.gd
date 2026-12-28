extends "res://estate_a61_visual.gd"
const Batch62=preload("res://static_batch_a53.gd")
var performance62:Array=[]
var fixture_batch:Node3D
func capture62(site:Dictionary,minute:float,tag:String)->void:
 set_time_a55(minute);await staged_view(site.at,site.target);lawn_a54.refresh(true);stream_a54.refresh(true);micro59.refresh(true);lights_a55.apply(climate.sample());var row:=await measure(site.id,tag);row["lights"]=lights_a55.metrics();row["shadow_distance"]=geometry.sun.directional_shadow_max_distance;performance62.append(row)
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/performance-a62/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);apply_new_candidate();apply_palette_and_lighting();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;apply_ground_a57(h);micro59=Micro59.new();h.garden.add_child(micro59);micro59.install(ground_a57,0);flag60=Stone60.new();h.garden.add_child(flag60);flag60.replace_path(h);garden58=Garden58.new();h.garden.add_child(garden58);garden58.tune_and_batch(h.garden);assert(lights_a55.fixture_count==45 and not is_instance_valid(finish_a56))
 get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED;lights_a55.shadow_budget=1;geometry.sun.directional_shadow_max_distance=22.
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"path-close","at":Vector2(126.,43.),"target":geometry.v(125.5,40.5,.02)},{"id":"living-room","at":Vector2(125.85,31.9),"target":geometry.v(123.7,33.5,1.05)},{"id":"garage","at":Vector2(136.,61.),"target":geometry.v(136.,54.,1.2)}]
 for s in sites:await capture62(s,720.,"eco-baseline-day");await capture62(s,1260.,"eco-baseline-night")
 lights_a55.optimized_mode=true;fixture_batch=Batch62.new();fixture_batch.name="ExactFixtureMeshesBatched";lights_a55.add_child(fixture_batch);var batch:Dictionary=fixture_batch.batch(lights_a55,4.5);fixture_batch.set_batched(true);geometry.sun.directional_shadow_max_distance=16.
 for s in sites:await capture62(s,720.,"eco-optimized-day");await capture62(s,1260.,"eco-optimized-night")
 assert(lights_a55.fixture_count==45);var f:=FileAccess.open(out_a30.path_join("performance.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":performance62,"batch":batch,"facade":"A55 unchanged","renderer":"OpenGL Compatibility","resolution_scale":.8,"physical_android":false},"\t"));f.close();print("A62_NATIVE_OPTIMIZATION_OK ",performance62.size());get_tree().quit()
