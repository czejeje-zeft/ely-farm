extends "res://estate_a59_visual.gd"
const Stone60=preload("res://flagstone_a60.gd")
var flag60:Node3D
var records60:Array=[]
func shot60(site:Dictionary,minute:float,tag:String)->void:
 set_time_a55(minute);await staged_view(site.at,site.target);lawn_a54.refresh(true);stream_a54.refresh(true);micro59.refresh(true);var row:=await measure(site.id,tag);row["weather"]=climate.sample();records60.append(row)
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/flagstone-a60/fixed/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);apply_new_candidate();apply_palette_and_lighting();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;finish_a56=Finish.new();h.house.add_child(finish_a56);finish_a56.apply_house(h);finish_a56.add_warm_facade_lamps(lights_a55,h);apply_ground_a57(h);micro59=Micro59.new();h.garden.add_child(micro59);micro59.install(ground_a57,0)
 var sites=[{"id":"path-close","at":Vector2(126.,43.),"target":geometry.v(125.5,40.5,.02)},{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)}]
 for s in sites:await shot60(s,720.,"old-stone")
 flag60=Stone60.new();flag60.name="PhysicalFlagstonesA60";h.garden.add_child(flag60);flag60.replace_path(h);garden58=Garden58.new();h.garden.add_child(garden58);garden58.tune_and_batch(h.garden)
 for s in sites:await shot60(s,720.,"real-stone")
 # Sample actual deterministic clear-weather periods; no false "sunny" image override.
 var oldseed:int=climate.seed_value;var clear_seed:int=oldseed;for seed in range(149217,149400):
  climate.seed_value=seed;if climate.weather_at(570.).x<.22:clear_seed=seed;break
 climate.seed_value=clear_seed;assert(climate.weather_at(570.).x<.22);for s in sites:await shot60(s,570.,"real-stone-clear-morning")
 # Actual native rendering without debug overlay for visual judgement, same live world scene.
 overlay_root.hide();await shot60(sites[1],570.,"clean-view-clear-morning");overlay_root.show();climate.seed_value=oldseed
 # Physical ray hit the flagstone slope collider, not the old ground plane.
 var p:=h.to_global(h.stone_positions[7]);var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.30,p-Vector3.UP*.10);ray.exclude=[player.get_rid()];var hit:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(ray);assert(not hit.is_empty() and hit.collider.get_parent()==flag60,"physical flagstone collider proof")
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":records60,"flagstones":flag60.proof(),"garden":garden58.proof(),"clear_weather_seed":clear_seed,"collider_hit_y":hit.position.y,"physical_android":false},"\t"));f.close();print("A60_WORLD_NATIVE_PASS ",records60.size());get_tree().quit()
