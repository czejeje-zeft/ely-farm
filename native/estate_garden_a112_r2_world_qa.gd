extends "res://estate_integrated_a112_lunar_candidate.gd"
## Single actual estate A/B proof, opt-in visual binding only, no menu or save
## schema modifications. Same existing source decorations and celestial clock.
const GardenR2=preload("res://garden_layers_a112_r2_world_binding.gd")
var garden112:GardenR2
var captures112:Array[Dictionary]=[]
func a33_path()->String:return "user://elyfarm-a112-garden-world-qa-save.json"
func settings_path()->String:return "user://elyfarm-a112-garden-world-qa-settings.json"
func control_path()->String:return "user://elyfarm-a112-garden-world-qa-controls.json"
func _ready()->void:
 GameState.render_quality=0;GameState.adaptive_resolution=false;GameState.resume_requested=false
 await super._ready()
 assert(DisplayServer.get_name()!="headless" and simulation_fault.is_empty() and not use_a56_facade() and lights_a55.fixture_count==45)
 lookdev_mode=true;simulation_climate.running=false;set_process(false);climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false);Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/landscape-a112/native-world-r2");DirAccess.make_dir_recursive_absolute(out_a30)
 call_deferred("review_garden112")
func seek_garden112()->Dictionary:
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":11,"minute":30,"second":0}))
 var state:Dictionary=simulation_climate.clock.state();state.elapsed_game_ms=int((t-float(state.start_local_unix))*1000.);state.fractional_game_ms=0.;state.paused=true;assert(simulation_climate.clock.restore(state));simulation_climate._sync();simulation_climate.running=false
 climate_director.apply_sample();var s:Dictionary=simulation_climate.sample();apply_a55_sample(s);assert(absf(simulation_climate.precise_local_unix()-t)<.001 and geometry.sun.global_basis.z.dot(s.solar.sun_direction_world)>.9999);return s
func common_geometry112()->Dictionary:
 return {"ground_mesh":str(ground57.mesh_node.mesh.get_instance_id()),"near_mesh":str(micro60.near_node.mesh.get_instance_id()),"medium_mesh":str(micro60.medium_node.mesh.get_instance_id()),"all_flagstones":stone60.proof(),"existing_garden_batch":garden60.proof(),"existing_lawn_sites":lawn_a54.sites.size(),"house_doors":home.house.doors.size(),"house_windows":home.house.window_count,"house_facade":str(home.house.mats.plaster.albedo_color),"fixtures":lights_a55.fixture_count,"source_crops":geometry.source_crops.source_count}
func actual_shot112(on:bool,s:Dictionary)->void:
 garden112.set_candidate_visible(on)
 for i in range(6):await RenderingServer.frame_post_draw
 var ms:Array[float]=[];var draws:Array[int]=[];var tris:Array[int]=[];var last:=Time.get_ticks_usec()
 for i in range(12):
  await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();ms.append(float(now-last)/1000.);last=now;draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)));tris.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
 ms.sort();draws.sort();tris.sort()
 var file:= "actual-eye-garden-physical.png" if on else "actual-eye-garden-baseline.png";var img:=get_viewport().get_texture().get_image();assert(img.save_png(out_a30.path_join(file))==OK)
 captures112.append({"file":file,"actual_source_sample":s,"camera":str(get_viewport().get_camera_3d().global_transform),"actual_sun":geometry.sun.global_basis.z,"scale":get_viewport().scaling_3d_scale,"median_fps":1000./ms[6],"p95_ms":ms[11],"primitives":tris[6],"draws":draws[6],"screenshot_px":str(img.get_size()),"canonical_geometry":common_geometry112()})
 print("A112R2_WORLD_SHOT ",file," fps=",1000./ms[6]," tris=",tris[6]," draws=",draws[6])
func review_garden112()->void:
 var s:=seek_garden112();var original:=common_geometry112()
 garden112=GardenR2.new();garden112.name="A112R2SourceGardenVisualCandidate";ground57.add_child(garden112);var proof:=garden112.install_world(ground57,home,micro60);garden112.set_candidate_visible(false)
 assert(common_geometry112()==original,"existing physical geometry and source decoration unchanged")
 await staged_view(Vector2(125.3,47.4),geometry.v(123.3,42.4,.27));lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true)
 var cam:=get_viewport().get_camera_3d().global_transform
 await actual_shot112(false,s);await actual_shot112(true,s)
 assert(common_geometry112()==original and get_viewport().get_camera_3d().global_position.distance_to(cam.origin)<.005 and geometry.sun.global_basis.z.dot(s.solar.sun_direction_world)>.9999)
 var f:=FileAccess.open(out_a30.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_integrated_A112_world":true,"actual_same_camera_sun_and_time":true,"canonical_existing_source_geometry_unchanged":true,"native_overlap":proof,"actual_screenshots":captures112,"specimen_source_density_not_claimed_for_world":true},"\t"));f.close();garden112.set_candidate_visible(false);print("A112R2_WORLD_MATCHED_NATIVE_DONE ",captures112.size()," accepted sites=",proof.accepted_actual_live_sites);get_tree().quit(0)