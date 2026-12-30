extends "res://a136_default_farmlife_qa.gd"
const Rejected=preload("res://a150_grass_rejecting_adapter.gd")
func grass_gate(w:Node,expected:bool)->void:
 a125_gate(w)
 assert(w.source_ready8 and w.source_ready12 and w.simulation_fault.is_empty())
 assert(w.shared_runtime.state().version==5 and w.shared_runtime.tool_inventory_state().version==2)
 assert(w.home.house.facade_a55_proof().all_wall_surfaces_exact_material and w.lights_a55.fixture_count==45)
 assert(w.grass_proof_a150.applied==expected and not w.grass_proof_a150.r5_terrain)
 if expected:
  assert(w.grass_a150.mode==2 and w.grass_a150.rows.size()==4)
  assert(w.climate_director.get("celestial_binding110").get("photo_enabled"))
  for r in w.grass_a150.proof().rows:assert(r.same_material_owner and r.candidate_active and r.triangle_budget==9240 and r.original_triangles==9240)
func live_weather(w:Node)->Array:
 var a:Array=[]
 for r in w.grass_a150.rows:
  var m:ShaderMaterial=r.material
  a.append({"owner":m.get_instance_id(),"wind":m.get_shader_parameter("wind_strength"),"wetness":m.get_shader_parameter("wetness"),"lod":m.get_shader_parameter("lod")})
 return a
func render_shot(w:Node,out:String,tag:String)->void:
 await shot(w,out,tag)
 rows[-1]["grass_mode"]=w.grass_a150.mode
 rows[-1]["live_leaf_params"]=live_weather(w)
 rows[-1]["clock"]=w.simulation_climate.clock.state()
 rows[-1]["weather"]=w.simulation_climate.sample()
 rows[-1]["fixtures"]=w.lights_a55.fixture_count
 rows[-1]["photo_enabled"]=w.climate_director.get("celestial_binding110").get("photo_enabled")
func visual_review(w:Node,out:String)->void:
 var a:Variant=w.grass_a150
 report["previsual_live_clock"]=w.simulation_climate.clock.state()
 report["previsual_live_weather"]=w.simulation_climate.sample()
 report["previsual_leaf_materials"]=live_weather(w)
 # Ordinary New/Save/Continue already complete. Never resume staged clock.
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
  var pose:=cam.global_transform
  var before:Dictionary=a.fixed_receipt()
  var weather:Array=live_weather(w);var sample:Dictionary=w.simulation_climate.sample()
  assert(a.set_enabled(false) and live_weather(w)==weather and a.fixed_receipt()==before)
  if distance==2:
   var rejecting:=Rejected.new();var setup:Dictionary=rejecting.setup(w)
   assert(setup.ok and not rejecting.set_enabled(true) and rejecting.mode==0 and rejecting.fixed_receipt()==before)
   report["forced_postapply_exact_rollback"]=true
  await render_shot(w,out,"grass-%dm-original-A"%distance)
  await render_shot(w,out,"grass-%dm-original-A2"%distance)
  assert(a.set_enabled(true) and live_weather(w)==weather and a.fixed_receipt()==before)
  await render_shot(w,out,"grass-%dm-candidate-B"%distance)
  await render_shot(w,out,"grass-%dm-candidate-B2"%distance)
  assert(cam.global_transform==pose and w.simulation_climate.sample()==sample and live_weather(w)==weather and a.fixed_receipt()==before)
  var root:Dictionary=a.root_world_receipt();assert(root.ok)
  if distance==2:
   var maxerr:=0.;var hits:=0
   for r in root.cpu_interpolation_samples:
    var p:=Vector3(r.world_xz[0],r.physical_height,r.world_xz[1])
    var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.5,p-Vector3.UP*.5);q.exclude=[w.player.get_rid()]
    var hit:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(q)
    if not hit.is_empty() and hit.collider is Node and hit.collider.get_parent()==w.ground57.mesh_node:
     hits+=1;maxerr=maxf(maxerr,absf(hit.position.y-p.y))
   assert(hits>=12 and maxerr<=.0005);report["actual_a57_roots"]={"hits":hits,"max_height_error_m":maxerr}
  assert(a.set_enabled(false) and a.fixed_receipt()==before and live_weather(w)==weather)
  await render_shot(w,out,"grass-%dm-original-restored"%distance)
  assert(a.set_enabled(true) and a.fixed_receipt()==before and live_weather(w)==weather)
  assert(cam.global_transform==pose and w.simulation_climate.sample()==sample)
 report["visual_geometry_and_weather_parity"]=true
 report["native_clock_staged_visual_only"]=true
func run()->void:
 assert(ProjectSettings.get_setting("application/run/main_scene")==MENU)
 assert(not FileAccess.file_exists(SAVE),"A150 QA needs isolated empty user data")
 var args:=OS.get_cmdline_user_args()
 var expected:bool="--a150-grass-only" in args and not "--a150-grass-r5" in args and DisplayServer.get_name()!="headless"
 var out:=OS.get_environment("ELY_A150_OUT");assert(not out.is_empty());DirAccess.make_dir_recursive_absolute(out)
 var menu:=await wait_scene(MENU);assert(is_instance_valid(menu) and menu.continue_game.disabled)
 await click(menu.new_game);var w:=await wait_scene(WORLD);assert(is_instance_valid(w))
 await frames(4);grass_gate(w,expected);report["new"]=w.grass_proof_a150
 report["live_clock_started"]=w.simulation_climate.clock.state()
 await frames(4);report["live_clock_later"]=w.simulation_climate.clock.state()
 assert(report.live_clock_later.elapsed_game_ms>report.live_clock_started.elapsed_game_ms)
 await key(KEY_ESCAPE);assert(w.pause_ui.visible)
 var b:Button
 for n in w.pause_ui.find_children("*","Button",true,false):
  if n.text=="Save & Main Menu":b=n;break
 assert(b);await click(b);menu=await wait_scene(MENU)
 assert(is_instance_valid(menu) and not menu.continue_game.disabled)
 var saved:Dictionary=GameState.read_json(SAVE);assert(saved.version==2 and saved.farm_runtime_s4.version==5 and saved.inventory.version==2)
 await click(menu.continue_game);w=await wait_scene(WORLD);assert(is_instance_valid(w) and GameState.resume_requested)
 await frames(4);grass_gate(w,expected);report["continue"]=w.grass_proof_a150
 assert(mismatch(w.shared_runtime.state().director.goods,saved.farm_runtime_s4.director.goods,"goods").is_empty())
 report["canonical_goods_state_equal"]=true
 report["normal_menu_new_save_continue"]=true
 if expected:await visual_review(w,out)
 report["actual_native"]=DisplayServer.get_name()!="headless";report["mode"]="grass-only" if expected else "original";report["views"]=rows
 var f:=FileAccess.open(out.path_join("a150-proof.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify(report,"\t"));f.close()
 print("A150_NORMAL_ENTRYPOINT_REVIEW_CAPTURED ",report.mode);get_tree().quit(0)
