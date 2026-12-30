extends "res://a151_grass_r5_runtime_qa_base.gd"
## Review-only. Actual canonical New + Save + Continue; only this QA node calls the release helper.
const MemoryProbe=preload("res://a151_memory_owner_probe.gd")
var world_count:=0
var continue_live_state:Dictionary={}
var continue_live_director:Dictionary={}
var continue_live_camera:Camera3D
var continue_live_pose:=Transform3D.IDENTITY
var continue_live_pov:=false
var memory_report:Dictionary={"scope":"actual default world through its real menu, diagnostic-only authoring release","source_baseline":"d57fd9e58dd77b5d502a79bb0fd5d5e581d05c79","tiny_verified_commit":"c8030c66f33de048cac90d5770de6e5ede5db818","tiny_verified_artifact_sha256":"3b503068c4941ab50f37735deec8450b3d56c8010a12ba3b6df9f2c3bf679246","no_compression_or_resolution_change":true}
func write_memory()->void:
 var out:=OS.get_environment("ELY_A151_OUT");DirAccess.make_dir_recursive_absolute(out)
 var f:=FileAccess.open(out.path_join("a151-world-memory-proof.json"),FileAccess.WRITE)
 assert(f);f.store_string(JSON.stringify(memory_report,"\t"));f.close()
func fail_memory(w:Node,reason:String)->bool:
 var restore_ok:bool=true
 if is_instance_valid(w) and is_instance_valid(w.terrain_a151):
  restore_ok=w.terrain_a151.restore() and w.grass_a150.set_enabled(false) and w.terrain_a151.tile.is_visible_in_tree() and not w.terrain_a151.native.active
 memory_report["failure"]={"reason":reason,"source_restored":restore_ok}
 write_memory();push_error("A151_WORLD_MEMORY_REJECTED "+reason);get_tree().quit(1)
 return false
func owner_snapshot(w:Node)->Dictionary:
 var native:Variant=w.terrain_a151.native
 var c:Camera3D=get_viewport().get_camera_3d()
 var state:Dictionary=w.shared_runtime.state()
 var actual_director:Dictionary=w.shared_runtime.director.state()
 var actual_goods:Dictionary=w.shared_runtime.director.goods.state()
 if state.is_empty() or not state.has("director") or state.director!=actual_director or state.director.goods!=actual_goods or int(actual_director.last_game_ms)!=int(w.simulation_climate.clock.game_ms):
  return {"ok":false,"reason":"canonical director/ledger exact source unavailable"}
 return {"ok":true,"geometry":w.terrain_a151.geometry_receipt(),"collisions":w.terrain_a151.static_collision_receipt(w),"grass":w.grass_a150.fixed_receipt(),"grass_mode":w.grass_a150.mode,"source_visible":w.terrain_a151.tile.is_visible_in_tree(),"a57_visible":w.terrain_a151.a57.is_visible_in_tree(),"terrain_active":native.active,"actor":str(w.player.global_transform),"actor_id":w.player.get_instance_id(),"control":w.player.get("control_enabled"),"camera":str(c.global_transform),"camera_id":c.get_instance_id(),"goods":actual_goods.duplicate(true),"exact_live_director_and_ledger":true,"facade":w.home.house.facade_a55_proof(),"fixtures":w.lights_a55.fixture_count,"photo":w.climate_director.get("celestial_binding110").get("photo_enabled")}
func memory_release(w:Node,phase:String,live:bool)->bool:
 var native:Variant=w.terrain_a151.native
 var start:=Time.get_ticks_msec()
 var before:=owner_snapshot(w)
 var before_clock:Dictionary=w.simulation_climate.clock.state()
 if not before.get("ok",false) or not native.active or native.terrain.assets.get_texture_count()!=3 or before.collisions.size()!=1003 or before.fixtures!=45 or not before.facade.all_wall_surfaces_exact_material or not before.photo:
  return fail_memory(w,phase+" source/authoring precondition")
 var probe:=MemoryProbe.new()
 var result:Dictionary=await probe.release(self,native,true)
 memory_report[phase]=result;write_memory()
 if not result.get("ok",false):return fail_memory(w,phase+" "+str(result.get("reason","memory threshold or live state")))
 var after:=owner_snapshot(w)
 if not after.get("ok",false):return fail_memory(w,phase+" canonical director/ledger unavailable after release")
 var after_clock:Dictionary=w.simulation_climate.clock.state()
 var clock_ok:bool=after_clock.elapsed_game_ms>before_clock.elapsed_game_ms if live else before_clock==after_clock
 var source_wetness:Variant=w.terrain_a151.tile.get_active_material(0).get_shader_parameter("wetness")
 var actual_video_drop:int=int(result.before_memory.video_bytes)-int(result.after_verification_memory.video_bytes)
 var actual_video_drop_immediate:int=int(result.before_memory.video_bytes)-int(result.after_clear_memory.video_bytes)
 var owner_ok:bool=after.get("ok",false) and before==after
 memory_report[phase+"_world"]={"source_owner_equal":owner_ok,"collision_count":before.collisions.size(),"clock_before":before_clock,"clock_after":after_clock,"live_clock_progress":live and clock_ok,"canonical_qa_boundary_clock_unchanged":not live and clock_ok,"canonical_director_goods_valid_exact":before.get("exact_live_director_and_ledger",false) and after.get("exact_live_director_and_ledger",false),"canonical_wetness":source_wetness,"terrain_wetness":native.live_wetness,"actual_video_drop_bytes":actual_video_drop,"actual_immediate_video_drop_bytes":actual_video_drop_immediate,"wall_material_exact":after.facade.all_wall_surfaces_exact_material,"fixtures":after.fixtures,"elapsed_real_ms":Time.get_ticks_msec()-start,"difference":mismatch(before,after,"owners") if not owner_ok else ""}
 write_memory()
 if not owner_ok or not clock_ok or not source_wetness is float or not is_equal_approx(float(source_wetness),float(native.live_wetness)) or actual_video_drop<MemoryProbe.MIN_RELEASE_BYTES or actual_video_drop_immediate<MemoryProbe.MIN_RELEASE_BYTES:
  return fail_memory(w,phase+" owner/clock/wetness/video memory gate")
 print("A151_WORLD_MEMORY_RELEASE_PASS ",phase," ",result.released_texture_bytes_final," ",actual_video_drop)
 return true
func wait_scene(path:String)->Node:
 var w:Node=await super.wait_scene(path)
 if path!=WORLD or not is_instance_valid(w):return w
 world_count+=1
 if world_count==1:
  grass_gate(w,true)
  if not await memory_release(w,"new",true):return null
  # The live receipt chain must continue normally after the actual source release.
  var released_clock:Dictionary=w.simulation_climate.clock.state()
  await frames(4);grass_gate(w,true)
  memory_report["new_live_after_release"]={"before":released_clock,"after":w.simulation_climate.clock.state(),"running":w.simulation_climate.running}
  if not w.simulation_climate.running or memory_report.new_live_after_release.after.elapsed_game_ms<=released_clock.elapsed_game_ms:
   fail_memory(w,"live time no longer advances after release");return null
  write_memory()
 elif world_count==2:
  grass_gate(w,true)
  var bank:Variant=w.terrain_a151.native.terrain
  var old:Dictionary=memory_report["new"].before_fixed_bank
  if bank.assets.get_texture_count()!=3 or bank.get_instance_id()==old.terrain_node_id or bank.assets.get_instance_id()==old.asset_resource_id or bank.assets.get_albedo_array_rid().get_id()==old.arrays.albedo.rid or bank.assets.get_normal_array_rid().get_id()==old.arrays.normal.rid:
   fail_memory(w,"Continue did not rehydrate a fresh three-source bank");return null
  memory_report["continue_fresh_offline_bank"]={"three_sources":true,"fresh_terrain_node":true,"fresh_asset_resource":true,"fresh_array_rids":true,"binding_file_sha256":FileAccess.get_sha256("res://assets/terrain-a151/accepted-binding.json")}
  write_memory()
 else:
  fail_memory(w,"unexpected extra world instance");return null
 return w
func capture_live_canonical(w:Node)->bool:
 # This is the real Continue immediately after parent's saved-goods equality.
 # Read the canonical complete state once, and the same actual ledger/director
 # via their owning objects. No rebuilding or mutation of receipts.
 continue_live_state=w.shared_runtime.state().duplicate(true)
 continue_live_director=w.shared_runtime.director.state().duplicate(true)
 var goods:Dictionary=w.shared_runtime.director.goods.state()
 var saved:Dictionary=GameState.read_json(SAVE)
 var clock:Dictionary=w.simulation_climate.clock.state()
 var ok:bool=not continue_live_state.is_empty() and continue_live_state.get("version")==5 and continue_live_state.get("director")==continue_live_director and continue_live_director.get("goods")==goods and int(continue_live_director.get("last_game_ms",-1))==int(clock.elapsed_game_ms) and saved.get("version")==2 and mismatch(saved.get("farm_runtime_s4",{}).get("director",{}).get("goods"),goods,"saved_goods").is_empty() and report.canonical_goods_state_equal and report.normal_menu_new_save_continue
 if not ok:return fail_memory(w,"Continue live canonical director/goods snapshot differs from saved goods")
 continue_live_camera=get_viewport().get_camera_3d()
 if not is_instance_valid(continue_live_camera):return fail_memory(w,"Continue actual live camera missing")
 continue_live_pose=continue_live_camera.global_transform
 continue_live_pov=w.player.third_person
 memory_report["continue_canonical_live_snapshot"]={"clock_ms":clock.elapsed_game_ms,"director_clock_ms":continue_live_director.last_game_ms,"full_state_sha256":JSON.stringify(continue_live_state).sha256_text(),"director_sha256":JSON.stringify(continue_live_director).sha256_text(),"goods_sha256":JSON.stringify(goods).sha256_text(),"canonical_live_director_exact":true,"saved_goods_exact":true}
 write_memory();return true
func staged_director_unchanged(w:Node,phase:String)->bool:
 # Staged historic visual time intentionally is not saveable. The actual
 # canonical director remains at the original live clock, exactly unchanged.
 var direct:Dictionary=w.shared_runtime.director.state()
 var goods:Dictionary=w.shared_runtime.director.goods.state()
 var clock:Dictionary=w.simulation_climate.clock.state()
 var state:Dictionary=w.shared_runtime.state()
 var ok:bool=w.lookdev_mode and not w.simulation_climate.running and clock.paused and int(clock.elapsed_game_ms)!=int(continue_live_director.last_game_ms) and state.is_empty() and direct==continue_live_director and goods==continue_live_state.director.goods and int(direct.last_game_ms)==int(continue_live_director.last_game_ms)
 memory_report[phase+"_intentionally_unsaveable"]={"ok":ok,"staged_clock_ms":clock.elapsed_game_ms,"canonical_director_clock_ms":direct.last_game_ms,"state_empty_by_clock_mismatch":state.is_empty(),"direct_director_exact":direct==continue_live_director,"goods_exact":goods==continue_live_state.director.goods,"simulation_not_running":not w.simulation_climate.running,"no_save_or_director_restore":true}
 write_memory()
 if not ok:return fail_memory(w,phase+" historical visual clock changed canonical director/ledger")
 return true
func restore_canonical_qa_boundary(w:Node,phase:String)->bool:
 # Restore the *original* live Continue clock before validating full saveable
 # state. The historical staged clock never resumes, and simulation remains
 # stopped at this QA boundary. No save, no replay, no director.restore call.
 if not staged_director_unchanged(w,phase):return false
 var real:Dictionary=memory_report.continue_live_before_visual
 if not w.simulation_climate.clock.restore(real.clock):return fail_memory(w,phase+" original clock restore")
 w.simulation_climate._sync();w.climate_director.apply_sample();w.geometry.update_weather_appearance(w.simulation_climate.sample());w.apply_a55_sample(w.simulation_climate.sample())
 if not is_instance_valid(continue_live_camera):return fail_memory(w,phase+" original camera unavailable")
 w.player.set_pov(continue_live_pov);continue_live_camera.make_current();continue_live_camera.global_transform=continue_live_pose
 w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
 var restored:Dictionary=w.shared_runtime.state()
 var direct:Dictionary=w.shared_runtime.director.state()
 var goods:Dictionary=w.shared_runtime.director.goods.state()
 var clock:Dictionary=w.simulation_climate.clock.state()
 var wet:Variant=w.terrain_a151.tile.get_active_material(0).get_shader_parameter("wetness")
 var clock_ok:bool=clock==real.clock and int(direct.last_game_ms)==int(clock.elapsed_game_ms)
 var state_ok:bool=restored==continue_live_state and not restored.is_empty() and direct==continue_live_director and goods==continue_live_state.director.goods
 var climate_ok:bool=w.simulation_climate.sample()==real.weather and wet==real.canonical_wetness and w.terrain_a151.native.live_wetness==real.terrain_wetness and live_weather(w)==real.leaf_materials
 var pose_ok:bool=get_viewport().get_camera_3d()==continue_live_camera and continue_live_camera.global_transform==continue_live_pose
 var ok:bool=clock_ok and state_ok and climate_ok and pose_ok and not w.simulation_climate.running
 memory_report[phase+"_canonical_restored"]={"ok":ok,"clock_exact":clock_ok,"full_state_exact":state_ok,"canonical_weather_leaf_wetness_exact":climate_ok,"camera_exact":pose_ok,"full_state_sha256":JSON.stringify(restored).sha256_text(),"director_sha256":JSON.stringify(direct).sha256_text(),"goods_sha256":JSON.stringify(goods).sha256_text(),"clock_ms":clock.elapsed_game_ms,"director_clock_ms":direct.last_game_ms,"simulation_not_running":not w.simulation_climate.running,"no_staged_save_or_resume":true}
 write_memory()
 if not ok:return fail_memory(w,phase+" original canonical clock/state/weather/pose not restored")
 print("A151_WORLD_MEMORY_CANONICAL_CLOCK_RESTORED ",phase," ",clock.elapsed_game_ms)
 return true
func pre_release_visual_review(w:Node,out:String)->void:
 # Exact original A151R4 staging after actual normal Save/Continue only. Never resume the clock.
 memory_report["continue_live_before_visual"]={"clock":w.simulation_climate.clock.state(),"weather":w.simulation_climate.sample(),"leaf_materials":live_weather(w),"canonical_wetness":w.terrain_a151.tile.get_active_material(0).get_shader_parameter("wetness"),"terrain_wetness":w.terrain_a151.native.live_wetness}
 w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.set_physics_process(false)
 w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 w.player.set_pov(false);w.player.set_control(false)
 get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(1280,700)
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 var st:Dictionary=w.simulation_climate.clock.state();st.elapsed_game_ms=12483000000;st.fractional_game_ms=0.;st.paused=true
 assert(w.simulation_climate.clock.restore(st));w.simulation_climate._sync();w.climate_director.apply_sample();w.geometry.update_weather_appearance(w.simulation_climate.sample());w.apply_a55_sample(w.simulation_climate.sample())
 var cam:=get_viewport().get_camera_3d();var target:=Vector3(-75.25,.116868,-77.75)
 for distance in [2,6]:
  var eye:=target+Vector3(sqrt(float(distance*distance)-2.25),1.5,0.)
  cam.global_position=eye;cam.look_at(target,Vector3.UP)
  w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
  await get_tree().physics_frame
  await render_shot(w,out,"grass-%dm-candidate-B"%distance)
  await render_shot(w,out,"grass-%dm-candidate-B2"%distance)
 await actual_wet_weather(w,out)
 await render_shot(w,out,"wet-combined-B2")
 memory_report["pre_release_views"]=rows.duplicate(true);rows.clear()
 memory_report["pre_release_actual_wet_weather"]=report.actual_wet_weather.duplicate(true)
 write_memory()
func visual_review(w:Node,out:String)->void:
 assert(world_count==2 and report.normal_menu_new_save_continue and report.canonical_goods_state_equal)
 if not capture_live_canonical(w):return
 var pre:=out.path_join("memory-before");DirAccess.make_dir_recursive_absolute(pre)
 await pre_release_visual_review(w,pre)
 if not restore_canonical_qa_boundary(w,"before_release"):return
 if not await memory_release(w,"continue",false):return
 # Both banks independently sampled actual source/array mips. Semantic equality,
 # not reused resource IDs, proves exact offline rehydration.
 var a:Dictionary=memory_report["new"];var b:Dictionary=memory_report["continue"]
 var source_equal:bool=a.before_gpu_and_source_mips==b.before_gpu_and_source_mips
 var state_equal:=true
 for k in ["regions","scalar_tables","shader_override_sha256","blend_sharpness","macro_variation_enabled","collision_mode","render_layers","source_material_owner_bindings_exact"]:
  if a.before_fixed_bank[k]!=b.before_fixed_bank[k]:state_equal=false
 memory_report["offline_rehydration_exact"]={"source_and_gpu_mips":source_equal,"regions_and_scalar_state":state_equal,"offline_binding_sha256":memory_report.continue_fresh_offline_bank.binding_file_sha256}
 if not source_equal or not state_equal:
  fail_memory(w,"fresh Continue offline source bank differs");return
 # Original exact A151R4 route, including A/A-B/B, forced rollback, restored
 # source tile, same actual root rays, canonical dry and historic wet weather.
 await super.visual_review(w,out)
 await render_shot(w,out,"wet-combined-B2")
 var wet2:Dictionary=rows.pop_back()
 memory_report["post_release_views"]=rows.duplicate(true);memory_report.post_release_views.append(wet2)
 memory_report["post_release_actual_wet_weather"]=report.actual_wet_weather.duplicate(true)
 # Original verifier expects the actual live previsual state, not this
 # staged dry/wet comparison state.
 var real:Dictionary=memory_report.continue_live_before_visual
 report["previsual_live_clock"]=real.clock;report["previsual_live_weather"]=real.weather;report["previsual_leaf_materials"]=real.leaf_materials;report["previsual_canonical_wetness"]=real.canonical_wetness;report["previsual_terrain_wetness"]=real.terrain_wetness
 if not restore_canonical_qa_boundary(w,"after_release_visual"):return
 var probe:=MemoryProbe.new()
 var native:Variant=w.terrain_a151.native
 var final_fixed:Dictionary=probe.fixed_bank_state(native.terrain)
 var now:Dictionary=b.after_fixed_bank.duplicate(true)
 memory_report["final_after_source_rollback_and_resume"]={"same_bank_exact":final_fixed==now,"authoring_count":native.terrain.assets.get_texture_count(),"active":native.active,"source_visible":w.terrain_a151.tile.is_visible_in_tree(),"canonical_wetness":w.terrain_a151.tile.get_active_material(0).get_shader_parameter("wetness"),"terrain_wetness":native.live_wetness,"normal_menu_new_save_continue":report.normal_menu_new_save_continue,"original_forced_rollback":report.forced_postapply_exact_rollback,"original_visual_owner_gate":report.visual_geometry_and_weather_parity}
 if not final_fixed==now or native.terrain.assets.get_texture_count()!=0 or not native.active or w.terrain_a151.tile.is_visible_in_tree():
  fail_memory(w,"native array bank/owner changed after original rollback and resume");return
 memory_report["ok"]=true;write_memory()
 print("A151_WORLD_MEMORY_NORMAL_ENTRY_CAPTURED ",a.released_texture_bytes_final," ",b.released_texture_bytes_final)
