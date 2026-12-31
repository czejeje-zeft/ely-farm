extends "res://vegetation_gl_route.gd"
# One normal-New actual GL native review. No production change, save or rain replay.
# Exact approval config and all linked manifest SHA values must be externally
# reviewed first. This route does not forge or synthesize authority.
const STAGE=preload("res://shared_vegetation_policy_qa.gd")
const AUTHORITY=preload("res://qa/world-light/world_light_snapshot.gd")
const REGISTRY=preload("res://family_visible_view_registry_runtime_color.gd")
const VALIDATOR=preload("res://world_material_rule_validator.gd")
var review_config:Dictionary={}
var source_manifest:Dictionary={}
var payloads:Dictionary={}
var shader:Shader
var world_validator:RefCounted=VALIDATOR.new()
var stage_worker:Node
var previous_authoritative:RefCounted
var world_pose_digests:Dictionary={}
var full_inventory_ms:float=-1.
func capture(w:Node,out:String,tag:String)->Dictionary:
 assert(w.climate_director.world_light_qa_enabled() and w.climate_director.world_light_qa_source_valid() and w.climate_director.world_light_arm_count_qa==1 and w.climate_director.world_light_failures_qa==0)
 var active:RefCounted=w.climate_director.current_snapshot_qa
 assert(active and active.verify_authoritative(w),"No actual raw capture before valid armed authority")
 var row:Dictionary=await super.capture(w,out,tag)
 assert(active==w.climate_director.current_snapshot_qa and active.verify_authoritative(w),"Authority changed across actual raw capture")
 # Software native runtime cost only: no physical Android or GPU perf claim.
 row["actual_native_cost"]={"fps":Performance.get_monitor(Performance.TIME_FPS),"process_s":Performance.get_monitor(Performance.TIME_PROCESS),"physics_s":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS),"static_memory_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"video_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"texture_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),"buffer_bytes":Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED),"actual_native_adapter":RenderingServer.get_video_adapter_name(),"hardware_android_not_measured":true}
 report["last_actual_capture"]=row
 if not report.has("actual_native_costs"):report["actual_native_costs"]={}
 report["actual_native_costs"][tag]=row.actual_native_cost
 flush_report()
 return row
func read_json(path:String)->Dictionary:
 assert(FileAccess.file_exists(path))
 var j:Variant=JSON.parse_string(FileAccess.get_file_as_string(path));assert(j is Dictionary);return j
func review_setup()->void:
 var path:=OS.get_environment("ELY_SHARED_VEGETATION_REVIEW_CONFIG")
 var exact_sha:=OS.get_environment("ELY_SHARED_VEGETATION_REVIEW_CONFIG_SHA256")
 assert(exact_sha.length()==64 and FileAccess.get_sha256(path)==exact_sha,"External reviewed exact QA config required")
 review_config=read_json(path)
 assert(review_config.get("isolated_review_authorized",false) and not review_config.get("production_accepted",true))
 assert(review_config.schema=="world_light_v1" and review_config.renderer=="gl_compatibility" and review_config.families==["island_tree_02"])
 shader=load(review_config.shader_path) as Shader
 assert(shader and FileAccess.get_sha256(shader.resource_path)==review_config.shader_sha256)
 source_manifest=read_json(review_config.source_manifest_path)
 for k in review_config.payload_manifest_paths:payloads[k]=read_json(review_config.payload_manifest_paths[k])
 assert(payloads.keys()==review_config.families)
func registry_factory(p:RefCounted,mode:String)->RefCounted:
 assert(review_config.approvals.has(mode))
 var approval:Dictionary=review_config.approvals[mode]
 assert(approval.mode==mode and approval.shader_sha256==review_config.shader_sha256)
 var r:=REGISTRY.new()
 r.configure(p,shader,source_manifest,payloads,approval,int(review_config.payload_byte_cap))
 return r
func world_readback(w:Node,tag:String,variant:String)->Dictionary:
 var current:RefCounted=w.get_meta("world_light_snapshot_qa")
 assert(current and current.verify_authoritative(w))
 # Same actual canonical environment and fixed pose on each candidate.
 # Full ecosystem scan first clear baseline, optional on clear candidate
 # only if explicitly approved measured budget. Compact scan otherwise.
 var use_full:bool=tag=="clear-A" or (tag=="clear-C-calibrated" and full_inventory_ms>=0. and full_inventory_ms<=float(review_config.get("full_inventory_wall_budget_ms",-1.)))
 var out:Dictionary=world_validator.capture(w,tag,variant) if use_full else world_validator.capture_world(w,tag,variant)
 assert(current.verify_authoritative(w))
 out["authoritative_world_light_snapshot"]=current.receipt()
 if tag=="clear-A":full_inventory_ms=float(out.capture_wall_ms)
 var phase:="moon-down" if tag.begins_with("moon-down-") else ("clear" if tag.begins_with("clear-") else "overcast")
 var digest:String=out.world_light_v1_same_world_pose_sha256
 if not world_pose_digests.has(phase):world_pose_digests[phase]=digest
 else:assert(world_pose_digests[phase]==digest,"Actual same-world pose environment changed within policy A/B")
 return out
func actual_a55_rank(w:Node)->Dictionary:
 var rig=w.lights_a55
 var cam:=get_viewport().get_camera_3d()
 assert(cam and rig.entries.size()==75 and rig.fixture_count==45)
 var rank:Array=[]
 var rows:Array=[]
 for e in rig.entries:
  var l:Light3D=e.light
  var d:float=cam.global_position.distance_to(l.global_position)
  if e.shadow and l.visible and l.light_energy>.12 and d<18.:rank.append({"light":l,"score":d/l.light_energy})
  rows.append({"id":l.get_instance_id(),"path":str(l.get_path()),"group":e.group,"distance":d,"visible":l.visible,"energy":l.light_energy,"shadow_enabled":l.shadow_enabled})
 rank.sort_custom(func(a,b):return a.score<b.score)
 var selected:Dictionary={}
 for i in range(mini(rig.shadow_budget,rank.size())):selected[rank[i].light.get_instance_id()]=true
 for row in rows:assert(row.shadow_enabled==selected.has(row.id),"Actual A55 rank differs from exact same-camera source")
 return {"metrics":rig.metrics(),"shadow_budget":rig.shadow_budget,"eligible":rank.size(),"selected":selected.keys(),"rows":rows}
func refresh_a55_same_snapshot(w:Node,current:RefCounted)->Dictionary:
 assert(current and current==w.climate_director.current_snapshot_qa and w.get_meta(AUTHORITY.META)==current and current.verify_authoritative(w))
 var rig=w.lights_a55
 var receipt:Dictionary=w.get_meta("world_light_local_receipt_qa")
 var id:int=int(current.receipt().sample_id)
 assert(int(receipt.sample_id)==id and int(receipt.fixture_applied_id)==id and rig.world_light_last_id_qa==id and rig.current_sample==current.sample())
 assert(rig.process_mode==Node.PROCESS_MODE_DISABLED)
 var before:int=rig.world_light_camera_refreshes_qa
 var old_metrics:Dictionary=rig.metrics()
 var clock:Dictionary=w.simulation_climate.clock.state()
 var camera:Transform3D=get_viewport().get_camera_3d().global_transform
 var started:int=Time.get_ticks_msec()
 var frames_waited:int=0
 rig.process_mode=Node.PROCESS_MODE_INHERIT
 assert(rig.can_process() and rig.is_processing())
 while rig.world_light_camera_refreshes_qa==before and frames_waited<90 and Time.get_ticks_msec()-started<45000:
  await get_tree().process_frame
  frames_waited+=1
 rig.process_mode=Node.PROCESS_MODE_DISABLED
 assert(rig.world_light_camera_refreshes_qa==before+1,"No exactly one real A55 timer refresh")
 assert(current==w.climate_director.current_snapshot_qa and w.get_meta(AUTHORITY.META)==current and current.verify_authoritative(w))
 assert(w.simulation_climate.clock.state()==clock and get_viewport().get_camera_3d().global_transform==camera)
 assert(rig.world_light_last_id_qa==id and rig.current_sample==current.sample() and w.get_meta("world_light_local_receipt_qa")==receipt)
 return {"sample_id":id,"same_snapshot":true,"same_clock":true,"same_camera":true,"unchanged_source_commit_receipt":receipt,"camera_refresh_before":before,"camera_refresh_after":rig.world_light_camera_refreshes_qa,"real_process_frames":frames_waited,"wall_ms":Time.get_ticks_msec()-started,"pre_pose_rank_metrics":old_metrics,"post_pose_actual":actual_a55_rank(w)}
func run_stage(w:Node,kind:String,stamp:int,index:int,cloud:float)->void:
 historical(w,stamp,index,cloud)
 await pose6(w)
 # Existing local camera rank has to refresh from this actual pose under the
 # same published snapshot before raw. No extra director sample or forced rank.
 var current:RefCounted=w.climate_director.current_snapshot_qa
 report["actual_a55_post_pose_"+kind]=await refresh_a55_same_snapshot(w,current);flush_report()
 # Preserve actual raw before later owner/material validation.
 var baseline_row:Dictionary=await capture(w,path_out,kind+"-A")
 baseline_gate(baseline_row)
 assert(current and w.has_meta(AUTHORITY.META) and w.get_meta(AUTHORITY.META)==current,"Actual patched A121R2 director did not publish authority")
 assert(current.verify_authoritative(w) and w.climate_director.world_light_failures_qa==0)
 assert(w.has_meta("world_light_local_receipt_qa"))
 var local_receipt:Dictionary=w.get_meta("world_light_local_receipt_qa")
 assert(int(local_receipt.sample_id)==int(current.receipt().sample_id) and int(local_receipt.fixture_applied_id)==int(current.receipt().sample_id))
 if is_instance_valid(previous_authoritative):
  assert(previous_authoritative!=current and not previous_authoritative.verify_authoritative(w))
  assert(int(current.receipt().sample_id)>int(previous_authoritative.receipt().sample_id))
 previous_authoritative=current
 report["authority_"+kind]={"receipt":current.receipt(),"payload":current.payload(),"actual_fixture_receipt":local_receipt};flush_report()
 if kind=="moon-down":
  assert(not current.payload().moon_visible,"Actual historical source moon visible; no moon-down acceptance")
 var cap:=func(world:Node,out:String,tag:String)->Dictionary:return await capture(world,out,tag)
 var physical_cb:=func()->Dictionary:return physical(w)
 var registry_cb:=func(p:RefCounted,mode:String)->RefCounted:return registry_factory(p,mode)
 var validator_cb:=func(world:Node,tag:String,variant:String)->Dictionary:return world_readback(world,tag,variant)
 report["stages"][kind]=await stage_worker.run_shared_policy_stage(w,path_out,kind,cap,physical_cb,current,review_config.shader_sha256,registry_cb,validator_cb,baseline_row)
 assert(current.verify_authoritative(w),"Current actual authority must remain valid until next real commit")
 flush_report()
func live_checkpoint(w:Node)->Dictionary:
 var clock:Dictionary=w.simulation_climate.clock.state();var runtime:Dictionary=w.shared_runtime.state();var tools:Dictionary=w.shared_runtime.tool_inventory_state()
 assert(not w.lookdev_mode and w.simulation_climate.running and not w.simulation_climate.clock.paused and runtime.version==5 and tools.version==2)
 assert(w.shared_runtime.director.last_game_ms==clock.elapsed_game_ms)
 return {"clock":clock.duplicate(true),"runtime":runtime.duplicate(true),"tools":tools.duplicate(true),"climate_state":w.simulation_climate.state().duplicate(true),"sample":w.simulation_climate.sample().duplicate(true),"receipt":w.simulation_climate.last_receipt.duplicate(true),"moisture":w.moisture.state().duplicate(true),"lookdev":w.lookdev_mode,"running":w.simulation_climate.running,"process":w.is_processing(),"physics":w.is_physics_processing(),"director_mode":w.climate_director.process_mode,"lights_mode":w.lights_a55.process_mode,"pov":w.player.third_person,"control":w.player.control_enabled,"player":w.player.global_transform,"velocity":w.player.velocity,"yaw":w.player.yaw,"pitch":w.player.pitch,"first_camera":w.player.first_camera.transform,"third_camera":w.player.third_camera.transform,"window_mode":get_window().mode,"window_size":get_window().size,"scale":get_viewport().scaling_3d_scale,"msaa":get_viewport().msaa_3d}
func restore_unstaged_live(w:Node,saved:Dictionary)->void:
 # Never adjust the director to the staged historical clock; only restore
 # the actual captured live S0 clock and observe the real receipt chain.
 assert(w.lookdev_mode and not w.simulation_climate.running and w.shared_runtime.director.last_game_ms==saved.clock.elapsed_game_ms)
 assert(w.shared_runtime.state().is_empty(),"Expected staged historical/S4 separation")
 assert(w.moisture.state()==saved.moisture and w.simulation_climate.last_receipt==saved.receipt)
 assert(w.simulation_climate.clock.restore(saved.clock));w.simulation_climate._sync()
 assert(w.simulation_climate.clock.state()==saved.clock and w.simulation_climate.state()==saved.climate_state and w.simulation_climate.sample()==saved.sample)
 assert(w.shared_runtime.state()==saved.runtime and w.shared_runtime.tool_inventory_state()==saved.tools and w.shared_runtime.director.last_game_ms==w.simulation_climate.clock.game_ms)
 report["unstaged_exact_clock_and_runtime_before_resume"]={"clock":saved.clock,"director_game_ms":w.shared_runtime.director.last_game_ms,"runtime_version":w.shared_runtime.state().version,"runtime_sha256":JSON.stringify(w.shared_runtime.state()).sha256_text(),"climate_receipt_unchanged":true,"goods_and_tools_exact":true,"director_unmodified":true};flush_report()
 w.player.global_transform=saved.player;w.player.velocity=saved.velocity;w.player.yaw=saved.yaw;w.player.pitch=saved.pitch
 w.player.set_pov(saved.pov);w.player.first_camera.transform=saved.first_camera;w.player.third_camera.transform=saved.third_camera
 get_window().mode=saved.window_mode;get_window().size=saved.window_size;get_viewport().scaling_3d_scale=saved.scale;get_viewport().msaa_3d=saved.msaa
 w.climate_director.apply_sample();w.geometry.update_weather_appearance(w.simulation_climate.sample());w.apply_a55_sample(w.simulation_climate.sample())
 # Re-evaluate live camera streaming from its original position, not a visual stage.
 w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
 assert(w.shared_runtime.state()==saved.runtime and w.moisture.state()==saved.moisture)
 w.player.set_control(saved.control);w.lookdev_mode=saved.lookdev;w.climate_director.process_mode=saved.director_mode;w.lights_a55.process_mode=saved.lights_mode
 w.simulation_climate.running=saved.running;w.set_process(saved.process);w.set_physics_process(saved.physics)
 var prior_ms:int=w.simulation_climate.clock.game_ms
 await frames(8)
 assert(w.simulation_fault.is_empty() and not w.lookdev_mode and w.simulation_climate.running and w.simulation_climate.clock.game_ms>prior_ms,"Actual unstaged clock did not advance")
 assert(w.shared_runtime.director.last_game_ms==w.simulation_climate.clock.game_ms and w.shared_runtime.state().version==5 and w.shared_runtime.tool_inventory_state().version==2)
 var receipt:Dictionary=w.simulation_climate.last_receipt
 assert(int(receipt.from_ms)>=prior_ms and int(receipt.to_ms)==w.simulation_climate.clock.game_ms and not FileAccess.file_exists(SAVE))
 report["actual_unstaged_live_clock_receipt"]={"restored_ms":prior_ms,"advanced_ms":w.simulation_climate.clock.game_ms,"director_game_ms":w.shared_runtime.director.last_game_ms,"last_actual_receipt":receipt,"runtime_version":w.shared_runtime.state().version,"simulation_fault":w.simulation_fault,"no_save":true};flush_report()

func run()->void:
 assert(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility" and "--world-light-authority-qa" in OS.get_cmdline_user_args())
 assert(ProjectSettings.get_setting("application/run/main_scene")==MENU and not FileAccess.file_exists(SAVE))
 path_out=OS.get_environment("ELY_A151_OUT");assert(not path_out.is_empty());DirAccess.make_dir_recursive_absolute(path_out)
 review_setup()
 report["far_normal_oracle_unverified"]=true;report["far_physical_acceptance_held"]=true;report["far_pixel_mask_scope"]="representative pooled Island02 not per-instance, transition or global";report["actual_backend"]="gl_compatibility";report["normal_new"]=false;report["save_continue_not_retested"]=true;report["no_rain_replay"]=true;report["shared_policy_candidate_not_visual_acceptance"]=true;report["stages"]={}
 var menu:=await wait_scene(MENU);assert(menu and menu.continue_game.disabled)
 await click(menu.new_game);var w:=await wait_scene(WORLD);assert(w)
 await frames(4);grass_gate(w,true);var first:Dictionary=w.simulation_climate.clock.state();await frames(4);assert(w.simulation_climate.clock.state().elapsed_game_ms>first.elapsed_game_ms)
 # All normal New ready handlers have completed and gameplay clock is advancing.
 # Make one fresh real post-ready commit before any diagnostic capture.
 assert(w.climate_director.world_light_qa_requested() and w.climate_director.world_light_qa_enabled() and w.climate_director.world_light_qa_source_valid() and w.climate_director.world_light_arm_count_qa==1 and w.climate_director.world_light_failures_qa==0)
 w.climate_director.apply_sample()
 var boot_authority:RefCounted=w.climate_director.current_snapshot_qa
 assert(boot_authority and boot_authority.verify_authoritative(w) and w.climate_director.world_light_failures_qa==0)
 var boot_local:Dictionary=w.get_meta("world_light_local_receipt_qa")
 assert(int(boot_local.sample_id)==int(boot_authority.receipt().sample_id) and int(boot_local.fixture_applied_id)==int(boot_authority.receipt().sample_id))
 report["actual_world_light_boot_authority"]={"armed_once":true,"receipt":boot_authority.receipt(),"local_receipt":boot_local,"failures":w.climate_director.world_light_failures_qa};flush_report()
 original_world_protected=canonical_protected(w);fixed_collision=original_world_protected.collision
 var saved:=live_checkpoint(w)
 report["normal_new"]=true;report["initial_protected"]=original_world_protected;report["previsual_actual_live_clock"]=saved.clock;report["previsual_runtime_sha256"]=JSON.stringify(saved.runtime).sha256_text();flush_report()
 w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.set_physics_process(false)
 w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 w.player.set_pov(false);w.player.set_control(false);get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(1280,700);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 stage_worker=STAGE.new();add_child(stage_worker)
 await run_stage(w,"clear",1811244600,29771,13.5)
 await run_stage(w,"overcast",1809183600,29199,94.)
 await run_stage(w,"moon-down",1811278800,29781,98.)
 await restore_unstaged_live(w,saved)
 var live_authority:RefCounted=w.climate_director.current_snapshot_qa
 assert(live_authority and live_authority.verify_authoritative(w) and not previous_authoritative.verify_authoritative(w))
 assert(int(live_authority.receipt().sample_id)>int(previous_authoritative.receipt().sample_id) and w.climate_director.world_light_failures_qa==0)
 report["final_live_authority"]=live_authority.receipt()
 var final_protected:=canonical_protected(w);assert(final_protected==original_world_protected and not FileAccess.file_exists(SAVE))
 report["final_protected"]=final_protected;report["exact_protected_state_restored"]=true;report["actual_unstaged_live_restore_verified"]=true;flush_report()
 stage_worker.queue_free();print("A151_SHARED_VEGETATION_POLICY_ACTUAL_REVIEW_COMPLETE");get_tree().quit(0)
