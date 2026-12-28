extends "res://estate_integrated_a113_r2_garden_candidate.gd"
## One combined runtime QA; no large visual matrix. Starts isolated New or
## Continue, verifies inherited A113 resource/clock/house and exact 24 visual
## selection (native only), writes isolated save, and captures one native eye view.
var receipt113r2:Dictionary={}
func _ready()->void:
 assert(sim_qa113r2(),"isolated --a113r2-combined-qa required")
 GameState.resume_requested="--a113r2-resume-qa" in OS.get_cmdline_user_args();GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(simulation_fault.is_empty() and needs_ready and is_instance_valid(preservation_bindings))
 var gate:Dictionary=ResourceGate113.validate(self)
 var native:bool=DisplayServer.get_name()!="headless"
 assert(simulation_climate==climate and lights_a55.clock==simulation_climate and climate_director.climate==simulation_climate and shared_runtime.livestock.clock==simulation_climate.clock)
 assert(home.house.doors.size()==12 and home.house.window_count==17 and lights_a55.fixture_count==45 and not use_a56_facade())
 if native:
  assert(is_instance_valid(garden113r2) and garden113r2.is_visible_in_tree() and bool(garden_proof113r2.applied) and int(garden_proof113r2.native_selected_count)==24 and bool(garden_proof113r2.source_selection_exact))
  assert(garden_proof113r2.native_source_receipt.actual_existing_plant_rock_tree_roots==141 and garden_proof113r2.native_source_receipt.rejected_colliding_sites==32 and garden_proof113r2.native_source_receipt.actual_source_instances.source_triangles==38501 and stone60.proof().real_stones==19)
  # Pure bad-receipt check: same live source ownership, deliberately altered
  # expected root coordinate in a copy, no scene mutation or second candidate.
  var expected:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(garden113r2.EXPECTED_SELECTION));var bad:=expected.duplicate(true);bad.accepted_source_transforms[0].local_xz_m[0]=float(bad.accepted_source_transforms[0].local_xz_m[0])+.015
  var refused:String=garden113r2.verify_selection(garden_proof113r2.native_source_receipt,bad);assert(not refused.is_empty());receipt113r2["altered_source_selection_refused"]=refused
 else:assert(garden113r2==null and bool(garden_proof113r2.headless_visual_skip) and not bool(garden_proof113r2.applied) and not bool(garden_proof113r2.native_proof))
 var source:Dictionary=simulation_climate.sample();assert(source.has("solar"));var cb:Variant=climate_director.get("celestial_binding110");var sky:Dictionary=cb.last;var sun_dir:Vector3=source.solar.sun_direction_world;var moon_dir:Vector3=sky.lunar.direction;var moon:bool=float(source.solar.elevation_deg)< -6.;assert(cb.sun==geometry.sun and geometry.sun.global_basis.z.dot(moon_dir if moon else sun_dir)>.9999)
 var saved_clock:Dictionary=simulation_climate.clock.state();assert(write_a30_save());var saved:Dictionary=GameState.read_json(a33_path());assert(saved.get("version",0)==2 and int(saved.get("farm_runtime_s4",{}).get("version",0))==4 and saved.has("crop_work_s4") and saved.has("player_needs_shared"))
 # Garden is visual-only: source placement is not a save or gameplay ledger.
 assert(not saved.has("garden113r2") and not saved.has("garden_proof113r2"))
 receipt113r2.merge({"native_actual":native,"headless_visual_skip":not native,"resume_requested":GameState.resume_requested,"same_s7_clock_and_ledger":true,"house_doors":12,"house_windows":17,"fixtures":45,"a55_facade_retained":true,"resource_gate":gate,"garden_receipt":garden_proof113r2,"isolated_save_path":a33_path(),"save_schema_version":saved.version,"runtime_schema_version":saved.farm_runtime_s4.version,"saved_initial_clock_state":saved_clock,"visual_candidate_not_in_save":true},true)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/a113r2-combined/"+("native" if native else "headless"));DirAccess.make_dir_recursive_absolute(out_a30)
 call_deferred("capture_combined113r2")
func capture_combined113r2()->void:
 if DisplayServer.get_name()!="headless":
  # Snapshot camera/solar for visual continuity: QA only, not saved as play.
  lookdev_mode=true;simulation_climate.running=false;set_process(false);climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false);player.set_control(false);Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED);get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
  var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":11,"minute":30,"second":0}));var state:Dictionary=simulation_climate.clock.state();state.elapsed_game_ms=int((t-float(state.start_local_unix))*1000.);state.fractional_game_ms=0.;state.paused=true;assert(simulation_climate.clock.restore(state));simulation_climate._sync();simulation_climate.running=false;climate_director.apply_sample();var s:Dictionary=simulation_climate.sample();apply_a55_sample(s);assert(geometry.sun.global_basis.z.dot(s.solar.sun_direction_world)>.9999)
  await staged_view(Vector2(125.3,47.4),geometry.v(123.3,42.4,.27));lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true)
  for i in range(6):await RenderingServer.frame_post_draw
  var timing:Array[float]=[];var start:=Time.get_ticks_usec();for i in range(12):
   await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();timing.append(float(now-start)/1000.);start=now
  timing.sort();var img:=get_viewport().get_texture().get_image();assert(img.save_png(out_a30.path_join("actual-A113R2-resource-and-garden.png"))==OK)
  receipt113r2["native_screenshot"]={"file":"actual-A113R2-resource-and-garden.png","actual_historical_source":s,"camera":str(get_viewport().get_camera_3d().global_transform),"median_fps":1000./timing[6],"p95_ms":timing[11],"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"scale":get_viewport().scaling_3d_scale}
 else:receipt113r2["native_screenshot"]=null
 var f:=FileAccess.open(out_a30.path_join("proof-continue.json" if GameState.resume_requested else "proof-new.json"),FileAccess.WRITE);f.store_string(JSON.stringify(receipt113r2,"\t"));f.close();print("A113R2_COMBINED_RUNTIME_DONE native=",DisplayServer.get_name()!="headless"," accepted=",garden_proof113r2.native_selected_count," resume=",GameState.resume_requested);get_tree().quit(0)