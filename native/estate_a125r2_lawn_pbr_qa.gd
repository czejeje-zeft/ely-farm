extends "res://estate_integrated_a115_life_s7d_review.gd"
## Native visual QA only. No runtime source change, no historical clock save.
const Turf125=preload("res://lawn_pbr_a125r2_binding.gd")
var turf125:Turf125=Turf125.new()
var views125:Array=[]
func use_lawn_pbr_a125r2()->bool:return false
func a33_path()->String:return "user://elyfarm-a125r2-lawn-pbr-qa-save.json"
func settings_path()->String:return "user://elyfarm-a125r2-lawn-pbr-qa-settings.json"
func control_path()->String:return "user://elyfarm-a125r2-lawn-pbr-qa-controls.json"
func _ready()->void:
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(DisplayServer.get_name()!="headless" and simulation_fault.is_empty())
 assert(lawn_a54.sites.size()==1677 and garden_proof113r2.native_selected_count==24 and lights_a55.fixture_count==45 and home.house.facade_a55_proof().all_wall_surfaces_exact_material)
 call_deferred("review125")
func shot125(out:String,id:String)->void:
 for i in range(6):await RenderingServer.frame_post_draw
 var samples:Array[float]=[];var last:=Time.get_ticks_usec()
 for i in range(20):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();samples.append(float(now-last)/1000.);last=now
 samples.sort()
 var vp:=get_viewport();var im:=vp.get_texture().get_image();assert(im.save_png(out.path_join(id+".png"))==OK)
 views125.append({"id":id,"actual_size":[im.get_width(),im.get_height()],"median_frame_ms":samples[10],"p95_frame_ms":samples[19],"scale":vp.scaling_3d_scale,"msaa":vp.msaa_3d,"camera":str(vp.get_camera_3d().global_transform),"clock":simulation_climate.precise_local_unix(),"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
 print("A125R2_ACTUAL_LAWN_PBR_VIEW ",id)
func review125()->void:
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a125r2-lawn-pbr-continuity");DirAccess.make_dir_recursive_absolute(out)
 var source_paths:=turf125.inspect_paths(self)
 print("A125R2_EXACT_TERRAIN_OWNERS ",JSON.stringify(source_paths))
 # Report mismatch without mutating production materials or wasting an A/B.
 var receipt:=turf125.setup(self)
 if not receipt.ok:
  var rejected:=FileAccess.open(out.path_join("source-mismatch.json"),FileAccess.WRITE);rejected.store_string(JSON.stringify(receipt,"\t"));rejected.close()
  print("A125R2_SOURCE_MISMATCH_NO_EDIT");get_tree().quit(2);return
 lookdev_mode=true;set_process(false);set_physics_process(false);simulation_climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false);player.set_control(false)
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":11,"minute":30,"second":0}))
 var st:Dictionary=simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true;assert(simulation_climate.clock.restore(st));simulation_climate._sync()
 var s:Dictionary=simulation_climate.sample();climate_director.apply_sample();geometry.update_weather_appearance(s);apply_a55_sample(s)
 get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(1280,720);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
 await staged_view(Vector2(125.3,47.4),geometry.v(123.3,42.4,1.76))
 lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true);trees86.refresh(true)
 var cam:=get_viewport().get_camera_3d();var pose:=cam.global_transform
 var sites:Array=lawn_a54.sites.duplicate(true);var stone:Dictionary=stone60.proof();var collision:int=ground57.mesh_node.get_child(0).get_instance_id()
 var original_ids:Array=[]
 for m in turf125.targets:original_ids.append(m.get_instance_id())
 await shot125(out,"before-pbr")
 turf125.set_enabled(true)
 await shot125(out,"after-pbr")
 assert(cam.global_transform.is_equal_approx(pose) and sites==lawn_a54.sites and stone==stone60.proof() and collision==ground57.mesh_node.get_child(0).get_instance_id())
 assert(lights_a55.fixture_count==45 and home.house.facade_a55_proof().all_wall_surfaces_exact_material)
 for i in turf125.targets.size():assert(turf125.targets[i].get_instance_id()==original_ids[i])
 turf125.set_enabled(false);assert(turf125.inspect_paths(self)==source_paths)
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"source":receipt,"same_camera":true,"same_geometry":true,"same_facade":true,"same_collision":true,"source_restored":true,"views":views125,"visual_acceptance_pending":true},"\t"));f.close()
 print("A125R2_ACTUAL_LAWN_PBR_DONE");get_tree().quit(0)
