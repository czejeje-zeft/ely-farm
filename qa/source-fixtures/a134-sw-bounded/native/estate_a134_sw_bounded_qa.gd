extends "res://estate_integrated_a124_farm_life_review.gd"
## Independent opt-in actual R5 QA. One orientation only; no terrain mutation.
## Each scenario runs a fresh world with a matched baseline/candidate raster.
const Probe134=preload("res://sky_a134_ab_probe.gd")
var p134:=Probe134.new()
var start134:int
var out134:String
var scenario134:String
var aa134:int
var milestones134:Array=[]
var rows134:Array=[]
var original134:Shader
var original_params134:Dictionary={}
var active_material134:ShaderMaterial
var failed134:=false
func a33_path()->String:return "user://ely-a134-sw-bounded-save.json"
func settings_path()->String:return "user://ely-a134-sw-bounded-settings.json"
func control_path()->String:return "user://ely-a134-sw-bounded-controls.json"
func write_a30_save()->bool:return false
func write134(name:String,value:Variant)->bool:
 var f:=FileAccess.open(out134.path_join(name),FileAccess.WRITE)
 if not f:return false
 f.store_string(JSON.stringify(value,"\t"));f.close();return true
func mark134(tag:String)->void:
 var row:Dictionary={"tag":tag,"elapsed_ms":Time.get_ticks_msec()-start134}
 milestones134.append(row);print("A134_SW_CHECKPOINT ",JSON.stringify(row))
 if not out134.is_empty():write134("checkpoints.json",milestones134)
func fail134(reason:String)->void:
 if failed134:return
 failed134=true
 if is_instance_valid(active_material134) and original134:
  active_material134.shader=original134
  for k in original_params134:active_material134.set_shader_parameter(k,original_params134[k])
 if not out134.is_empty():write134("REJECTED.json",{"reason":reason,"checkpoints":milestones134,"shots":rows134})
 push_error("A134_SW_REJECTED "+reason);get_tree().quit(1)
func _ready()->void:
 start134=Time.get_ticks_msec()
 out134=OS.get_environment("ELY_A134_OUT")
 scenario134=OS.get_environment("ELY_A134_SCENARIO")
 aa134=int(OS.get_environment("ELY_A134_MSAA"))
 if DisplayServer.get_name()=="headless" or out134.is_empty() or scenario134 not in ["clear","overcast","night"] or aa134!=1:
  fail134("explicit native output, scenario, and AA mode required");return
 if DirAccess.make_dir_recursive_absolute(out134)!=OK or FileAccess.file_exists(a33_path()) or FileAccess.file_exists(settings_path()) or FileAccess.file_exists(control_path()):
  fail134("fresh isolated user sandbox required");return
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 mark134("inherited-ready-start")
 await super._ready()
 mark134("inherited-ready-complete")
 if not simulation_fault.is_empty() or not lawn_pbr_proof_a125r2.applied or not source_ready8 or not source_ready12:
  fail134("actual FarmLife source not ready");return
 call_deferred("run134")
 mark134("deferred-queued")
func seek134()->Dictionary:
 var day:int=10 if scenario134=="overcast" else 25
 var hour:int=21 if scenario134=="night" else 11
 var minute:int=0 if scenario134=="night" else 30
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":day,"hour":hour,"minute":minute,"second":0}))
 var st:Dictionary=simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
 if not simulation_climate.clock.restore(st):return {}
 simulation_climate._sync();simulation_climate.running=false
 climate_director.apply_sample();var sample:Dictionary=simulation_climate.sample()
 geometry.update_weather_appearance(sample);apply_a55_sample(sample)
 var cloud:float=13.5 if scenario134=="clear" else (97.5 if scenario134=="overcast" else 98.)
 var ghi:float=794. if scenario134=="clear" else (515. if scenario134=="overcast" else 0.)
 if absf(float(sample.cloud_cover_pct)-cloud)>.01 or absf(float(sample.solar_wm2)-ghi)>.01:return {}
 return sample
func shot134(tag:String)->Dictionary:
 mark134("frame-wait-"+tag+"-start")
 var count:Array[int]=[0]
 var observe:=func():count[0]+=1
 RenderingServer.frame_post_draw.connect(observe)
 var deadline:int=Time.get_ticks_msec()+120000
 var last:int=0
 var times:Array[float]=[]
 var previous:int=Time.get_ticks_usec()
 while count[0]<4:
  await get_tree().process_frame
  if Time.get_ticks_msec()>deadline:
   RenderingServer.frame_post_draw.disconnect(observe);fail134("native frame wait "+tag);return {}
  if count[0]>last:
   var now:int=Time.get_ticks_usec();times.append(float(now-previous)/1000.);previous=now;last=count[0]
   mark134("frame-"+tag+"-"+str(last))
 RenderingServer.frame_post_draw.disconnect(observe)
 mark134("capture-"+tag+"-start")
 var cam:=get_viewport().get_camera_3d()
 var im:Image=get_viewport().get_texture().get_image()
 if not cam or not im or im.is_empty() or Vector2i(im.get_width(),im.get_height())!=Vector2i(1280,720) or im.save_png(out134.path_join(tag+".png"))!=OK:
  fail134("invalid native capture "+tag);return {}
 var d:Dictionary={"tag":tag,"camera":str(cam.global_transform),"camera_forward":str(-cam.global_basis.z),"fov":cam.fov,"projection":cam.projection,"clock":simulation_climate.clock.game_ms,"size":[im.get_width(),im.get_height()],"observed_frames":count[0],"frame_ms_samples":times}
 rows134.append(d);write134("shots.json",rows134);mark134("capture-"+tag+"-done")
 return d
func run134()->void:
 mark134("deferred-run-start")
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false)
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false);Engine.max_fps=0
 get_window().size=Vector2i(1280,720);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X if aa134==4 else Viewport.MSAA_DISABLED
 var facade:Dictionary=home.house.facade_a55_proof()
 if not facade.all_wall_surfaces_exact_material or lights_a55.fixture_count!=45:
  fail134("A55 facade or fixture gate");return
 mark134("seek-start")
 var sample:Dictionary=seek134()
 if sample.is_empty():fail134("historical source mismatch");return
 mark134("seek-done")
 var focal:TreeA26=null
 for tree:TreeA26 in home.dynamic_trees:
  if tree.global_position.distance_to(Vector3(-81.3,-.07,-72.))<.1:focal=tree;break
 if not focal:fail134("exact source mango root missing");return
 mark134("staged-view-start")
 await staged_view(Vector2(125.3,47.4),focal.global_position+Vector3.UP*focal.height*.46)
 mark134("staged-view-done")
 mark134("refresh-lawn-start");lawn_a54.refresh(true);mark134("refresh-lawn-done")
 mark134("refresh-stream-start");stream_a54.refresh(true);mark134("refresh-stream-done")
 mark134("refresh-micro-start");micro60.refresh(true);mark134("refresh-micro-done")
 mark134("refresh-mask-start");gm66.refresh(true);mark134("refresh-mask-done")
 mark134("refresh-gravel-start");gravel66.refresh(true);mark134("refresh-gravel-done")
 mark134("refresh-trees-start");trees86.refresh(true);mark134("refresh-trees-done")
 var m:ShaderMaterial=climate_director.sky_shader
 var binding:Variant=climate_director.get("celestial_binding110")
 if not binding or not binding.get("photo_enabled") or not m or m.shader.resource_path!=Probe134.ORIGINAL or m.shader.code.sha256_text()!=Probe134.ORIGINAL_SHA:
  fail134("exact baseline sky/photo path mismatch");return
 var d:Dictionary=p134.uniforms(m)
 var cal:Dictionary=binding.get("last").duplicate(true)
 if absf(float(d.cloud_mix)*100.-float(sample.cloud_cover_pct))>.01 or absf(float(cal.photo_weather_calibration.ghi_wm2)-float(sample.solar_wm2))>.01:
  fail134("actual shader historical calibration mismatch");return
 var lighting:Dictionary=p134.lighting(climate_director.environment,climate_director.sun)
 var tree_before:Dictionary=tree_light_a122.proof().duplicate(true)
 var clock_before:Dictionary=simulation_climate.clock.state().duplicate(true)
 original134=m.shader;original_params134=d;active_material134=m
 var tag:String=scenario134+"-sw-noaa"
 mark134("baseline-screenshot-start")
 var before:Dictionary=await shot134(tag+"-before")
 if before.is_empty():return
 mark134("candidate-shader-swap-start")
 p134.set_shader(m,Probe134.CANDIDATE,d)
 if m.shader.resource_path!=Probe134.CANDIDATE or m.shader.code.sha256_text()!=Probe134.CANDIDATE_SHA or p134.uniforms(m)!=d:
  fail134("candidate shader or explicit uniform/texture parity mismatch");return
 var candidate_uniforms:Dictionary=p134.serial(p134.uniforms(m))
 mark134("candidate-shader-swap-done")
 var after:Dictionary=await shot134(tag+"-after")
 if after.is_empty():return
 if before.camera!=after.camera or before.clock!=after.clock or before.size!=after.size or before.fov!=after.fov or before.projection!=after.projection or p134.uniforms(m)!=d or candidate_uniforms!=p134.serial(d) or int(before.observed_frames)<4 or int(after.observed_frames)<4 or get_viewport().msaa_3d!=Viewport.MSAA_DISABLED or get_viewport().scaling_3d_scale!=1.:
  fail134("camera/clock/uniform parity");return
 if p134.lighting(climate_director.environment,climate_director.sun)!=lighting or binding.get("last")!=cal or simulation_climate.clock.state()!=clock_before or tree_light_a122.proof()!=tree_before:
  fail134("sun/moon/ambient/tree or clock parity");return
 mark134("source-restore-start")
 p134.set_shader(m,Probe134.ORIGINAL,d)
 if m.shader!=original134 or p134.uniforms(m)!=d or home.house.facade_a55_proof()!=facade or lights_a55.fixture_count!=45:
  fail134("source/facade/fixtures restore mismatch");return
 if not write134("proof.json",{"actual_world":true,"qa_only":true,"is_candidate_runtime":false,"scenario":scenario134,"source_ref":"2dec8ab1d2245c1d79e648ec31b449958afd55cb","gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"msaa":get_viewport().msaa_3d,"requested_aa_samples":aa134,"capture_profile":"sw-noaa-diagnostic","minimum_observed_frames":4,"frame_wait_bound_ms":120000,"scale":get_viewport().scaling_3d_scale,"rows":[{"tag":tag,"before":before,"after":after,"uniforms":p134.serial(d),"candidate_uniforms":candidate_uniforms,"uniform_texture_parity":true,"lighting":lighting,"celestial":str(cal),"tree_slots":tree_before.actual_material_slots,"source_restored":true}],"facade_preserved":true,"lamps_preserved":45,"clock_parity":true,"sky_shader_restored":true,"weather_sample":sample,"checkpoints":milestones134}):
  fail134("proof write failed");return
 mark134("proof-complete")
 print("A134_SW_ACTUAL_WORLD_SKY_AB_CAPTURED ",scenario134," AA=",aa134);get_tree().quit(0)
