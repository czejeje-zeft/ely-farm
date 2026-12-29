extends "res://estate_integrated_a115_combined_candidate.gd"
## One combined runtime QA; no large visual matrix. Starts isolated New or
## Continue, verifies inherited A113 resource/clock/house and exact 24 visual
## selection (native only), writes isolated save, and captures one native eye view.
var receipt113r2:Dictionary={}
func _ready()->void:
 assert(sim_qa115(),"isolated --a115-combined-qa required")
 GameState.resume_requested="--a115-resume-qa" in OS.get_cmdline_user_args();GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(simulation_fault.is_empty() and needs_ready and is_instance_valid(preservation_bindings))
 var gate:Dictionary=ResourceGate113.validate(self)
 var native:bool=DisplayServer.get_name()!="headless"
 assert(simulation_climate==climate and lights_a55.clock==simulation_climate and climate_director.climate==simulation_climate and shared_runtime.livestock.clock==simulation_climate.clock)
 assert(home.house.doors.size()==12 and home.house.window_count==17 and lights_a55.fixture_count==45 and not use_a56_facade())
 var hives:Dictionary=geometry.get("apiary_proof114")
 receipt113r2["apiary"]=hives
 receipt113r2["r61"]={"spines":home.house.get("r6_spine_count"),"soft_goods":home.house.get("r6_soft_goods").size(),"contacts":home.house.get("r6_source_contacts"),"furniture":home.house.furniture_count,"kitchen_binding":kitchen_ui.model==shared_runtime.kitchen}
 assert(receipt113r2.r61.spines==206 and receipt113r2.r61.soft_goods==9 and receipt113r2.r61.contacts.size()==3 and receipt113r2.r61.furniture==51 and receipt113r2.r61.kitchen_binding)
 if native:
  assert(bool(hives.applied) and int(hives.actual_source_replaced)==18 and hives.source_plan_total==171 and not hives.live_bees and not hives.stock_added and hives.exact_native_roots.size()==18)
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
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/a115-combined/"+("native" if native else "headless"));DirAccess.make_dir_recursive_absolute(out_a30)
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
  timing.sort();var img:=get_viewport().get_texture().get_image();assert(img.save_png(out_a30.path_join("actual-A115-resource-and-garden.png"))==OK)
  receipt113r2["native_screenshot"]={"file":"actual-A115-resource-and-garden.png","actual_historical_source":s,"camera":str(get_viewport().get_camera_3d().global_transform),"median_fps":1000./timing[6],"p95_ms":timing[11],"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"scale":get_viewport().scaling_3d_scale}
  # Actual R61 stove, both species of exact native hive, same historical sun.
  var h:HouseA15Builder=home.house
  player.global_position=h.to_global(h.at(9.60,11.20,h.floor_y+.030));player.velocity=Vector3.ZERO
  await aim_a30(h.to_global(h.at(10.02,12.30,1.05)))
  geometry.foliage.update_near(true);lawn_a54.refresh(true);stream_a54.refresh(true);lights_a55.apply(simulation_climate.sample())
  await snapshot115("actual-A115-stove.png")
  for site in [{"at":Vector2(63,28.5),"target":geometry.v(60,26,.82),"file":"actual-A115-apis.png"},{"at":Vector2(152,13.8),"target":geometry.v(150,12,.8),"file":"actual-A115-kelulut.png"}]:
   await staged_view(site.at,site.target);lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true)
   await snapshot115(site.file)
 else:receipt113r2["native_screenshot"]=null
 var f:=FileAccess.open(out_a30.path_join("proof-continue.json" if GameState.resume_requested else "proof-new.json"),FileAccess.WRITE);f.store_string(JSON.stringify(receipt113r2,"\t"));f.close();print("A115_COMBINED_RUNTIME_DONE native=",DisplayServer.get_name()!="headless"," accepted=",garden_proof113r2.native_selected_count," resume=",GameState.resume_requested);get_tree().quit(0)
func snapshot115(file:String)->void:
 for i in range(6):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out_a30.path_join(file))==OK)
 if not receipt113r2.has("other_actual_views"):receipt113r2["other_actual_views"]=[]
 receipt113r2.other_actual_views.append({"file":file,"camera":str(get_viewport().get_camera_3d().global_transform),"clock":simulation_climate.precise_local_unix()})
 print("A115_ACTUAL_VIEW ",file)