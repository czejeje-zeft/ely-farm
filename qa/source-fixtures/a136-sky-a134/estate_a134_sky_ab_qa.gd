extends "res://estate_integrated_a124_farm_life_review.gd"
## Actual native A/B on integrated A136R2/A124 scene. No source terrain, clock,
## lighting, reflection, facade or root mutation. QA-only isolated save.
const Probe134=preload("res://sky_a134_ab_probe.gd")
var p134:=Probe134.new()
var out134:String
var rows134:Array=[]
func a33_path()->String:return "user://ely-a134-sky-qa-save.json"
func settings_path()->String:return "user://ely-a134-sky-qa-settings.json"
func control_path()->String:return "user://ely-a134-sky-qa-controls.json"
func _ready()->void:
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(DisplayServer.get_name()!="headless" and simulation_fault.is_empty() and lawn_pbr_proof_a125r2.applied and source_ready8 and source_ready12)
 call_deferred("run134")
func seek134(day:int,hour:int,minute:int)->Dictionary:
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":day,"hour":hour,"minute":minute,"second":0}))
 var st:Dictionary=simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
 assert(simulation_climate.clock.restore(st));simulation_climate._sync();simulation_climate.running=false
 climate_director.apply_sample();var sample:Dictionary=simulation_climate.sample()
 geometry.update_weather_appearance(sample);apply_a55_sample(sample)
 return sample
func shot134(tag:String)->Dictionary:
 # Allow incremental sky radiance and temporal renderer settling. This is
 # QA-only; save neither a frozen renderer nor a diagnostic material.
 for i in range(12):await RenderingServer.frame_post_draw
 var cam:=get_viewport().get_camera_3d();var im:=get_viewport().get_texture().get_image()
 assert(im and not im.is_empty() and im.save_png(out134.path_join(tag+".png"))==OK)
 var d:Dictionary={"tag":tag,"camera":str(cam.global_transform),"camera_forward":str(-cam.global_basis.z),"fov":cam.fov,"clock":simulation_climate.clock.game_ms,"size":[im.get_width(),im.get_height()]}
 print("A134_ACTUAL_CAPTURE ",tag)
 return d
func pair134(tag:String,expected_cloud:float,expected_ghi:float)->void:
 var m:ShaderMaterial=climate_director.sky_shader
 var binding:Variant=climate_director.get("celestial_binding110")
 assert(binding and binding.get("photo_enabled") and m.shader.resource_path==Probe134.ORIGINAL)
 assert(m.shader.code.sha256_text()==Probe134.ORIGINAL_SHA)
 var d:Dictionary=p134.uniforms(m);assert(absf(float(d.cloud_mix)*100.-expected_cloud)<.01)
 var cal:Dictionary=binding.get("last").duplicate(true);assert(absf(float(cal.photo_weather_calibration.ghi_wm2)-expected_ghi)<.01)
 var lighting:=p134.lighting(climate_director.environment,climate_director.sun)
 var old:=m.shader;var tree_before:Dictionary=tree_light_a122.proof().duplicate(true)
 var before:=await shot134(tag+"-before")
 p134.set_shader(m,Probe134.CANDIDATE,d)
 var after:=await shot134(tag+"-after")
 assert(before.camera==after.camera and before.clock==after.clock and before.size==after.size and p134.uniforms(m)==d)
 assert(p134.lighting(climate_director.environment,climate_director.sun)==lighting and binding.get("last")==cal and tree_light_a122.proof()==tree_before)
 p134.set_shader(m,Probe134.ORIGINAL,d);assert(m.shader==old and p134.uniforms(m)==d)
 rows134.append({"tag":tag,"before":before,"after":after,"uniforms":p134.serial(d),"lighting":lighting,"celestial":str(cal),"tree_slots":tree_before.actual_material_slots,"source_restored":true})
func run134()->void:
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false)
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false);Engine.max_fps=0
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X
 out134=OS.get_environment("ELY_A134_OUT");assert(not out134.is_empty());DirAccess.make_dir_recursive_absolute(out134)
 var facade:Dictionary=home.house.facade_a55_proof();assert(facade.all_wall_surfaces_exact_material and lights_a55.fixture_count==45)
 var s:=seek134(25,11,30);assert(float(s.cloud_cover_pct)==13.5 and float(s.solar_wm2)==794.)
 # Previously accepted NW courtyard view, then alternate facing toward exact
 # mango root used in A126 CI diagnostic. Record actual camera matrix.
 await staged_view(Vector2(125.3,47.4),geometry.v(123.3,42.4,1.76))
 lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true);trees86.refresh(true)
 await pair134("clear-nw-courtyard",13.5,794.)
 var focal:TreeA26=null
 for tree:TreeA26 in home.dynamic_trees:
  if tree.global_position.distance_to(Vector3(-81.3,-.07,-72.))<.1:focal=tree;break
 assert(focal!=null)
 await staged_view(Vector2(125.3,47.4),focal.global_position+Vector3.UP*focal.height*.46)
 lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true);trees86.refresh(true)
 await pair134("clear-sw-mango",13.5,794.)
 s=seek134(10,11,30);assert(float(s.cloud_cover_pct)==97.5 and float(s.solar_wm2)==515.)
 await pair134("overcast-sw",97.5,515.)
 s=seek134(25,21,0);assert(float(s.cloud_cover_pct)==98. and float(s.solar_wm2)==0.)
 await pair134("night-sw",98.,0.)
 assert(home.house.facade_a55_proof()==facade and lights_a55.fixture_count==45)
 var f:=FileAccess.open(out134.path_join("proof.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"actual_world":true,"is_candidate_runtime":false,"qa_only":true,"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"msaa":get_viewport().msaa_3d,"scale":get_viewport().scaling_3d_scale,"rows":rows134,"facade_preserved":true,"lamps_preserved":45,"sky_shader_restored":true}, "\t"));f.close()
 print("A134_ACTUAL_WORLD_SKY_AB_CAPTURED ",rows134.size());get_tree().quit(0)
