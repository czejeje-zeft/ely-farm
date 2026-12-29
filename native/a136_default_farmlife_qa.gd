extends Node
const MENU="res://menu_integrated_a124_farm_life_review.tscn"
const WORLD="res://estate_integrated_a124_farm_life_review.tscn"
const SAVE="user://elyfarm-a124-farm-life-review-save.json"
var rows:Array=[]
var report:Dictionary={}
func _ready()->void:call_deferred("run")
func frames(n:int=4)->void:
 for i in range(n):await get_tree().process_frame
func wait_scene(path:String)->Node:
 for i in range(18000):
  var s:=get_tree().current_scene
  if is_instance_valid(s) and s.scene_file_path==path:
   if path==WORLD and not str(s.get("simulation_fault")).is_empty():
    push_error("A136 default source rejected: "+str(s.simulation_fault));get_tree().quit(1);return null
   if path==MENU:await frames(8);return s
   if is_instance_valid(s.get("preservation_bindings")) and bool(s.get("needs_ready")) and not s.get("garden_proof113r2").is_empty() and not s.get("lawn_pbr_proof_a125r2").is_empty() and s.get("source_ready8")==true and s.get("source_ready12")==true:
    await frames(8)
    if not is_instance_valid(s) or not s.simulation_fault.is_empty():push_error("A136 late source fault");get_tree().quit(1);return null
    return s
  await get_tree().process_frame
 push_error("A136 expected default scene not ready");get_tree().quit(1);return null
func click(b:Button)->void:
 assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled)
 var p:=b.get_global_rect().get_center()
 var ev:=InputEventMouseMotion.new();ev.position=p;ev.global_position=p;get_viewport().push_input(ev,true)
 for down in [true,false]:
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=p;e.global_position=p;get_viewport().push_input(e,true);await frames(3)
func key(k:int)->void:
 for down in [true,false]:
  var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=down;Input.parse_input_event(e)
  for i in range(5):await get_tree().physics_frame
func shot(w:Node,out:String,id:String)->void:
 for i in range(6):await RenderingServer.frame_post_draw
 var vp:=w.get_viewport() as Viewport
 var img:=vp.get_texture().get_image();assert(img.save_png(out.path_join(id+".png"))==OK)
 rows.append({"id":id,"size":[img.get_width(),img.get_height()],"camera":str(vp.get_camera_3d().global_transform),"msaa":vp.msaa_3d,"scale":vp.scaling_3d_scale})
 print("A55_DEFAULT_ACTUAL_VIEW ",id)
func native_review(w:Node,out:String)->void:
 w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;w.player.set_pov(false);w.player.set_control(false)
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":11,"minute":30,"second":0}));var st:Dictionary=w.simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true;assert(w.simulation_climate.clock.restore(st));w.simulation_climate._sync();w.climate_director.apply_sample();w.apply_a55_sample(w.simulation_climate.sample())
 var roof_batch:Node=w.house_batches[2];assert(roof_batch.get_parent()==w.home.house.roof)
 roof_batch.set_batched(false)
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X
 for v in [{"id":"courtyard","at":Vector2(124.,44.),"target":Vector2(130.,29.)},{"id":"reverse","at":Vector2(129.,17.),"target":Vector2(129.,31.)}]:
  var target:Vector3=w.geometry.v(v.target.x,v.target.y,1.6)
  await w.staged_view(v.at,target);target.y=w.player.head.global_position.y;await w.aim_a30(target)
  w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true)
  for m in w.home.house.facade_gables:m.material_override=w.home.house.mats.timber
  await shot(w,out,v.id+"-before-gables")
  for m in w.home.house.facade_gables:m.material_override=w.home.house.mats.plaster
  await shot(w,out,v.id+"-after-gables")
  assert(rows[-1].camera==rows[-2].camera)
 roof_batch.set_batched(true);await shot(w,out,"reverse-production-batched")
 assert(w.home.house.facade_a55_proof().all_wall_surfaces_exact_material)
 # Visual clock staging never resumes the live receipt chain.
func mismatch(a:Variant,b:Variant,path:String)->String:
 var ta:int=typeof(a);var tb:int=typeof(b)
 if ta in [TYPE_INT,TYPE_FLOAT] and tb in [TYPE_INT,TYPE_FLOAT]:
  return "" if float(a)==float(b) else path+": numeric values "+str(a)+" != "+str(b)
 if ta!=tb:return path+": type differs "+str(ta)+" != "+str(tb)
 if ta==TYPE_DICTIONARY:
  if a.size()!=b.size():return path+": dictionary size differs "+str(a.size())+" != "+str(b.size())
  for k in a:
   if not b.has(k):return path+"/"+str(k)+": absent"
   var why:=mismatch(a[k],b[k],path+"/"+str(k));if not why.is_empty():return why
  return ""
 if ta==TYPE_ARRAY:
  if a.size()!=b.size():return path+": list size differs"
  for i in range(a.size()):
   var why:=mismatch(a[i],b[i],path+"/"+str(i));if not why.is_empty():return why
  return ""
 return "" if a==b else path+": values "+str(a)+" != "+str(b)
func runtime_visual_review(w:Node,out:String)->void:
 assert(w.tree_light_proof_a122.applied and w.tree_light_proof_a122.actual_material_slots==44 and is_instance_valid(w.tree_light_a122))
 assert(w.find_children("FarTreePhysicalLightA122","Node",true,false).size()==1)
 w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.set_physics_process(false)
 w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;w.player.set_pov(false);w.player.set_control(false)
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":11,"minute":30,"second":0}))
 var st:Dictionary=w.simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
 assert(w.simulation_climate.clock.restore(st));w.simulation_climate._sync();w.climate_director.apply_sample();w.geometry.update_weather_appearance(w.simulation_climate.sample());w.apply_a55_sample(w.simulation_climate.sample())
 await w.staged_view(Vector2(125.3,47.4),w.geometry.v(123.3,42.4,1.76))
 w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
 var camera:=get_viewport().get_camera_3d();var pose:=camera.global_transform
 for site in [{"id":"clear","day":25,"hour":11,"minute":30},{"id":"overcast","day":10,"hour":11,"minute":30},{"id":"night","day":25,"hour":21,"minute":0}]:
  t=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":site.day,"hour":site.hour,"minute":site.minute}))
  st=w.simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
  assert(w.simulation_climate.clock.restore(st));w.simulation_climate._sync();w.climate_director.apply_sample();w.geometry.update_weather_appearance(w.simulation_climate.sample());w.apply_a55_sample(w.simulation_climate.sample())
  assert(camera.global_transform.is_equal_approx(pose))
  assert(w.climate_director.get("celestial_binding110").get("photo_enabled"))
  assert(w.tree_light_a122.proof().actual_material_slots==44)
  if site.id=="night":assert(w.tree_light_a122.proof().latest.night_emission_zero)
  await shot(w,out,"runtime-A122-A121R2-"+site.id)
  rows[-1]["tree_light"]=w.tree_light_a122.proof()
  rows[-1]["actual_photo_enabled"]=true
 assert(w.home.house.facade_a55_proof().all_wall_surfaces_exact_material and w.lights_a55.fixture_count==45)
 print("A122_A121R2_ACTUAL_DEFAULT_PRESENTATION_PASS")
 # Never resume the historical test-only clock.
func menu_back_button(menu:Node,caption:String)->Button:
 for b in menu.find_children("*","Button",true,false):
  if b.text==caption and b.is_visible_in_tree():return b
 return null
func a125_menu_back_gate(menu:Node)->void:
 assert(is_instance_valid(menu.menu_back) and get_tree().get_nodes_in_group("ely_menu_back_router_s10").size()==1 and get_tree().get_nodes_in_group("ely_android_back_router_s10").is_empty())
 var settings:=menu_back_button(menu,"Settings");assert(settings)
 await click(settings);assert(menu.settings.visible and not menu.actions.visible)
 menu.menu_back.notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(5)
 assert(menu.actions.visible and not menu.settings.visible)
 var credits:=menu_back_button(menu,"Credits");assert(credits)
 await click(credits);assert(is_instance_valid(menu.credits_panel) and menu.credits_panel.visible)
 menu.menu_back.notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(5)
 assert(menu.actions.visible and not is_instance_valid(menu.credits_panel))
 menu.menu_back.notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(5)
 assert(menu.menu_back.confirmation_open() and not menu.actions.visible)
 menu.menu_back.notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(5)
 assert(not menu.menu_back.confirmation_open() and menu.actions.visible and menu.menu_back.exits==0)
 print("A125_ACTUAL_MENU_SYSTEM_BACK_PASS")
func a125_gate(w:Node)->void:
 assert(w.home.house.facade_a55_proof().all_wall_surfaces_exact_material and w.lights_a55.fixture_count==45)
 assert(get_tree().get_nodes_in_group("ely_menu_back_router_s10").is_empty() and get_tree().get_nodes_in_group("ely_android_back_router_s10").size()==1)
 assert(w.road60.segments==30 and w.road60.triangles==119616 and w.road60.chunks.size()==30)
 assert(w.road60.used_prebuilt_a128 or not w.road60.prebuilt_fallback_a128.is_empty())
 var p:Dictionary=w.lawn_pbr_proof_a125r2
 if DisplayServer.get_name()=="headless":
  assert(p.headless_visual_skip and not p.applied and w.lawn_pbr_a125r2==null)
 else:
  assert(p.ok and p.applied and p.exact_owned_materials==7 and p.coverage.exact_court_site_count==1677 and p.coverage.court_pixels==6527 and p.coverage.world_pixels==20455 and p.coverage.overlap_pixels==0)
  assert(w.tree_light_proof_a122.applied and w.tree_light_proof_a122.actual_material_slots==44)
  for m in w.lawn_pbr_a125r2.targets:
   assert(m.shader.resource_path.ends_with("a125r2_lawn_pbr_candidate.gdshader") and m.get_shader_parameter("lawn_enabled125"))
func a128_actual_road_gate(w:Node)->void:
 await get_tree().physics_frame
 await get_tree().physics_frame
 for point in [Vector2(120.,123.),Vector2(137.5,90.),Vector2(343.,88.)]:
  var origin:Vector3=w.geometry.v(point.x,point.y,2.)
  var query:=PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*4.)
  query.exclude=[w.player.get_rid()]
  var hit:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(query)
  assert(not hit.is_empty() and hit.collider.get_parent().name.begins_with("PhysicalRuttedFarmLane"),"canonical road collision missing")
 print("A128_ACTUAL_DEFAULT_ROAD_GATE ",w.road60.used_prebuilt_a128," ",w.road60.proof())
func a125_native_review(w:Node,out:String)->void:
 a125_gate(w)
 w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.set_physics_process(false)
 w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;w.player.set_pov(false);w.player.set_control(false)
 get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(1280,720)
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
 await w.staged_view(Vector2(125.3,47.4),w.geometry.v(123.3,42.4,1.76))
 w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
 for site in [{"id":"clear","hour":11,"minute":30},{"id":"night","hour":21,"minute":0}]:
  var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":site.hour,"minute":site.minute,"second":0}))
  var st:Dictionary=w.simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
  assert(w.simulation_climate.clock.restore(st));w.simulation_climate._sync();w.climate_director.apply_sample();w.geometry.update_weather_appearance(w.simulation_climate.sample());w.apply_a55_sample(w.simulation_climate.sample())
  a125_gate(w)
  if site.id=="night":assert(w.tree_light_a122.proof().latest.night_emission_zero)
  await shot(w,out,"runtime-A125R2-"+site.id)
  rows[-1]["lawn_binding"]=w.lawn_pbr_proof_a125r2
 print("A125R2_ACTUAL_DEFAULT_NATIVE_PASS")
func run()->void:
 assert(ProjectSettings.get_setting("application/run/main_scene")==MENU)
 assert(not FileAccess.file_exists(SAVE),"QA requires isolated clean user data")
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a136-default-facade-review"+("-headless" if DisplayServer.get_name()=="headless" else ""));DirAccess.make_dir_recursive_absolute(out)
 var menu:=await wait_scene(MENU)
 if not is_instance_valid(menu):return
 assert(menu.continue_game.disabled)
 await a125_menu_back_gate(menu)
 print("A136_DEFAULT_PROJECT_MENU_REAL ",menu.scene_file_path," ",OS.get_user_data_dir())
 await click(menu.new_game);var w:=await wait_scene(WORLD)
 if not is_instance_valid(w):return
 assert(not GameState.resume_requested)
 a125_gate(w)
 await a128_actual_road_gate(w)
 report["new"]=w.home.house.facade_a55_proof();assert(w.lights_a55.fixture_count==45 and not w.use_a56_facade())
 if DisplayServer.get_name()=="headless":assert(w.tree_light_a122==null and w.tree_light_proof_a122.headless_visual_skip and not w.tree_light_proof_a122.applied)
 assert(w.shared_runtime.state().version==5 and w.shared_runtime.tool_inventory_state().version==2 and w.source_ready8 and w.source_ready12)
 print("A136_DEFAULT_ACTUAL_NEW_PASS")
 if DisplayServer.get_name()!="headless":
  if "--a125-runtime-presentation" in OS.get_cmdline_user_args():await a125_native_review(w,out)
  elif "--a122-runtime-presentation" in OS.get_cmdline_user_args():await runtime_visual_review(w,out)
  else:await native_review(w,out)
  report["native"]=true;report["views"]=rows;report["native_clock_staged_visual_only"]=true
  var f:=FileAccess.open(out.path_join("native-visual-proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close()
  print("A136_FARMLIFE_DEFAULT_NATIVE_VISUAL_ONLY_PASS");get_tree().quit(0);return
 await key(KEY_ESCAPE);assert(w.pause_ui.visible)
 var b:Button
 for n in w.pause_ui.find_children("*","Button",true,false):
  if n.text=="Save & Main Menu":b=n;break
 assert(b);await click(b);menu=await wait_scene(MENU)
 if not is_instance_valid(menu):return
 assert(not menu.continue_game.disabled)
 var saved:Dictionary=GameState.read_json(SAVE);assert(saved.version==2 and saved.farm_runtime_s4.version==5 and saved.inventory.version==2)
 print("A136_DEFAULT_ACTUAL_SAVE_PASS")
 await click(menu.continue_game);w=await wait_scene(WORLD)
 if not is_instance_valid(w):return
 assert(GameState.resume_requested)
 a125_gate(w)
 await a128_actual_road_gate(w)
 report["continue"]=w.home.house.facade_a55_proof();assert(report["new"]==report.continue)
 assert(w.tree_light_a122==null and w.tree_light_proof_a122.headless_visual_skip and not w.tree_light_proof_a122.applied)
 assert(w.shared_runtime.state().version==5 and w.shared_runtime.tool_inventory_state().version==2)
 var diff:=mismatch(w.shared_runtime.state().director.goods,saved.farm_runtime_s4.director.goods,"goods");assert(diff.is_empty(),diff)
 report["canonical_goods_state_equal"]=true
 report["actual_default_menu"]=MENU;report["native"]=DisplayServer.get_name()!="headless";report["views"]=rows
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close()
 print("A136_FARMLIFE_DEFAULT_HEADLESS_NEW_CONTINUE_PASS")
 print("A136_FARMLIFE_DEFAULT_ACTUAL_MENU_FACADE_PASS");get_tree().quit(0)
