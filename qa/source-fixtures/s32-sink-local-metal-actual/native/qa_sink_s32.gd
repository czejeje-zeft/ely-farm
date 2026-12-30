extends Node
func _ready()->void:
 var runner:=Runner.new();runner.name="S32SinkReviewRunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 const Finish=preload("res://kitchen_finish_s31.gd")
 const BatchOwner=preload("res://kitchen_batch_owner_s31r2.gd")
 const SinkFinish=preload("res://sink_finish_s32.gd")
 const SinkBatch=preload("res://sink_batch_s32.gd")
 const LocalMetal=preload("res://local_metal_capture_s32.gd")
 const MENU="res://menu_integrated_a124_farm_life_review.tscn"
 const WORLD="res://estate_integrated_a124_farm_life_review.tscn"
 const SAVE="user://elyfarm-a124-farm-life-review-save.json"
 var out:String
 var report:Dictionary
 var frozen:Dictionary
 func _ready()->void:process_mode=Node.PROCESS_MODE_ALWAYS;call_deferred("run")
 func fail(s:String)->bool:print("S32_REJECTED ",s);push_error(s);get_tree().quit(1);return false
 func frames(n:int)->void:
  for i in range(n):await get_tree().process_frame
 func wait_scene(path:String)->Node:
  var deadline:=Time.get_ticks_msec()+180000
  while Time.get_ticks_msec()<deadline:
   var w:=get_tree().current_scene
   if is_instance_valid(w) and w.scene_file_path==path:
    if path==MENU:return w
    if not str(w.get("simulation_fault")).is_empty():fail(str(w.get("simulation_fault")));return null
    if w.get("source_ready8")==true and w.get("source_ready12")==true and w.get("needs_ready")==true:await frames(4);return w
   await get_tree().process_frame
  fail("scene readiness "+path);return null
 func click(b:Button)->bool:
  if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:return fail("actual New button unavailable")
  var p:=b.get_global_rect().get_center();var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;get_viewport().push_input(m,true)
  for down in [true,false]:
   var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=p;e.global_position=p;get_viewport().push_input(e,true);await frames(3)
  return true
 func sha(v:Variant)->String:return JSON.stringify(v).sha256_text()
 func contract(w:Node)->Dictionary:
  var h:Node3D=w.home.house;var f:Dictionary=h.facade_a55_proof()
  if f.solid_wall_meshes!=108 or f.white_gable_panels!=4 or not f.all_wall_surfaces_exact_material or w.use_a56_facade() or w.lights_a55.fixture_count!=45 or h.source_anchors.size()!=51:return {}
  var walls:Array=[]
  for m:MeshInstance3D in h.facade_wall_surfaces+h.facade_gables:
   if m.get_active_material(0)!=h.mats.plaster:return {}
   walls.append([str(m.get_path()),m.mesh.get_instance_id(),str(m.global_transform),m.get_active_material(0).get_instance_id()])
  var p:StandardMaterial3D=h.mats.plaster
  if p.albedo_color.to_html()!="e9e1d6ff" or not is_equal_approx(p.normal_scale,.14) or not is_equal_approx(p.roughness,.91):return {}
  var anchors:Array=[]
  for id in h.source_anchors:
   var a:Dictionary=h.source_anchors[id];anchors.append([id,str(a.position),str(a.basis),str(a.aabb),str(a.plan_center),a.source_asset,a.actual_mesh_count])
  var doors:Array=[]
  for id in h.doors:doors.append([id,str(h.doors[id].global_transform),h.doors[id].get_instance_id(),h.doors[id].state()])
  var collisions:Array=[]
  for c:CollisionShape3D in h.find_children("*","CollisionShape3D",true,false):
   collisions.append([str(c.get_path()),c.get_instance_id(),str(c.global_transform),c.shape.get_instance_id() if c.shape else 0,str(c.shape.get("size")) if c.shape is BoxShape3D else (c.shape.get_class() if c.shape else ""),c.disabled,c.get_parent().get_instance_id()])
  var lights:Array=[]
  for l:Light3D in w.find_children("*","Light3D",true,false):lights.append([str(l.get_path()),l.get_instance_id(),str(l.global_transform),l.light_color.to_html(),l.light_energy,l.shadow_enabled,l.visible])
  var cam:=get_viewport().get_camera_3d();var env:Environment=w.get_world_3d().environment
  return {"wall_total":108,"gables":4,"wall_sha":sha(walls),"white":[p.get_instance_id(),p.albedo_color.to_html(),p.normal_scale,p.roughness,str(p.uv1_scale)],"anchor_count":anchors.size(),"anchors_sha":sha(anchors),"doors":doors.size(),"door_sha":sha(doors),"collision_count":collisions.size(),"collision_sha":sha(collisions),"light_count":lights.size(),"lights_sha":sha(lights),"fixtures":45,"clock":w.simulation_climate.clock.state(),"weather":w.simulation_climate.sample(),"goods_sha":sha(w.shared_runtime.director.goods.state()),"inventory_sha":sha(w.shared_runtime.tool_inventory_state()),"camera":str(cam.global_transform),"fov":cam.fov,"scale":get_viewport().scaling_3d_scale,"exposure":env.tonemap_exposure,"ambient":env.ambient_light_energy,"probe_count":w.find_children("*","ReflectionProbe",true,false).size(),"fault":str(w.simulation_fault)}
 func screen_rect(m:MeshInstance3D)->Array:
  var cam:=get_viewport().get_camera_3d();var a:=m.mesh.get_aabb();var lo:=Vector2.INF;var hi:=-Vector2.INF
  for i in range(8):
   var q:Vector3=m.global_transform*a.get_endpoint(i)
   if cam.is_position_behind(q):return []
   var p:=cam.unproject_position(q);lo=lo.min(p);hi=hi.max(p)
  var r:=Rect2(lo,hi-lo).intersection(get_viewport().get_visible_rect())
  if r.size.x<6. or r.size.y<6.:return []
  return [floori(r.position.x),floori(r.position.y),ceili(r.end.x),ceili(r.end.y)]

 func shot(w:Node,id:String,finish:RefCounted,batch:RefCounted,extra:Dictionary={}) -> bool:
  print("S32_PROGRESS DRAW "+id)
  for i in range(2):await RenderingServer.frame_post_draw
  if frozen!=contract(w) or not batch.verify_active():return fail("source/physical/camera/visible-owner state "+id)
  var im:=get_viewport().get_texture().get_image()
  if not im or im.get_size()!=Vector2i(1280,720) or im.save_png(out.path_join(id+".png"))!=OK:return fail("actual native frame "+id)
  var data:Dictionary={"id":id,"actual_native_staged_eye":true,"size":[im.get_width(),im.get_height()],"contract":frozen,"finish":finish.proof.duplicate(true),"batch":batch.proof.duplicate(true)}
  data.merge(extra)
  report.views.append(data);print("S32_PROGRESS CAPTURE "+id);return true
 func time_snapshot(w:Node,night:bool)->bool:
  # Staged visual only: director was disabled before any clock snapshot.
  if w.is_processing() or w.simulation_climate.running:return fail("no live clock manipulation")
  var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":21 if night else 11,"minute":0 if night else 30,"second":0}))
  var st:Dictionary=w.simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
  if not w.simulation_climate.clock.restore(st):return fail("exact staged clock")
  w.simulation_climate._sync();w.climate_director.apply_sample();var sample:Dictionary=w.simulation_climate.sample();w.geometry.update_weather_appearance(sample);w.apply_a55_sample(sample)
  if night and float(sample.solar_wm2)>.01:return fail("actual source night sample")
  if not night and (absf(float(sample.cloud_cover_pct)-13.5)>.01 or absf(float(sample.solar_wm2)-794.)>.01):return fail("exact source day sample")
  return true
 func full_sink_frame(f:SinkFinish)->Array:
  var cam:=get_viewport().get_camera_3d();var lo:=Vector2.INF;var hi:=-Vector2.INF;var rois:Array=[]
  for m:MeshInstance3D in f.sink_nodes:
   var a:=m.mesh.get_aabb()
   for j in range(8):
    var pos:Vector3=m.global_transform*a.get_endpoint(j)
    if cam.is_position_behind(pos):return []
    var p:=cam.unproject_position(pos);lo=lo.min(p);hi=hi.max(p)
   var r:=screen_rect(m)
   if not r.is_empty():rois.append(r)
  if lo.x<5 or lo.y<5 or hi.x>1275 or hi.y>715 or hi.x-lo.x<140 or hi.y-lo.y<100:return []
  return rois
 func run()->void:
  out=OS.get_environment("ELY_S32_OUT")
  if DisplayServer.get_name()=="headless" or not "--s32-local-metal-sink-review" in OS.get_cmdline_user_args() or out.is_empty() or FileAccess.file_exists(out.path_join("proof.json")) or FileAccess.file_exists(SAVE) or ProjectSettings.get_setting("application/run/main_scene")!=MENU:fail("explicit native opt-in clean R5 stage");return
  if DirAccess.make_dir_recursive_absolute(out)!=OK:fail("output");return
  GameState.render_quality=1;GameState.adaptive_resolution=false;GameState.resume_requested=false
  report={"base":"2dec8ab1d2245c1d79e648ec31b449958afd55cb","comparison":"exact S31R2 reviewed countertop context (not production)","actual_native":true,"stage_only":true,"continuous_play_claimed":false,"visual_acceptance_pending":true,"views":[],"reflection_captures":{}}
  print("S32_PROGRESS MENU_START")
  get_tree().change_scene_to_file(MENU);var m:=await wait_scene(MENU)
  if not m:return
  await frames(8)
  if not m.continue_game.disabled or not await click(m.new_game):fail("clean actual New");return
  var w:=await wait_scene(WORLD)
  if not w:return
  print("S32_PROGRESS WORLD_READY")
  w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;w.player.set_pov(false);w.player.set_control(false)
  get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X
  var h:Node3D=w.home.house
  for period in ["day","night"]:
   get_tree().paused=false
   if not time_snapshot(w,period=="night"):return
   var local:=LocalMetal.new()
   for s in [{"id":"medium","at":Vector2(8.65,11.62),"target":Vector3(7.4,1.25,10.82)},{"id":"close","at":Vector2(8.25,10.93),"target":Vector3(7.4,1.23,10.58)}]:
    get_tree().paused=false
    w.player.global_position=h.to_global(h.at(s.at.x,s.at.y,h.floor_y+.030));w.player.velocity=Vector3.ZERO;await w.aim_a30(h.to_global(h.at(s.target.x,s.target.z,s.target.y)))
    w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true)
    await frames(8);get_tree().paused=true
    var site:String=period+"-"+s.id;print("S32_PROGRESS SITE_SOURCE_STABLE "+site)
    frozen=contract(w)
    if frozen.is_empty() or frozen.collision_count!=246 or frozen.fault!="":fail("exact 246 collider source context");return
    var original:=Finish.new();var original_batch:=BatchOwner.new()
    if not original_batch.snapshot(h) or not original.select(h) or not original_batch.activate(original):fail("exact S31R2 original comparison context "+original_batch.failure+" "+original.failure);return
    var context:Dictionary=original.proof.duplicate(true)
    if not await shot(w,site+"-baseline",original,original_batch):return
    if not original_batch.restore(original):fail("baseline original owner restore");return
    var candidate:=SinkFinish.new();var candidate_batch:=SinkBatch.new()
    if not candidate_batch.snapshot(h) or not candidate.select(h) or not candidate_batch.activate(candidate):fail("exact original sink source owner candidate "+candidate_batch.failure+" "+candidate.failure);return
    for k in ["cabinets","fronts_adjusted","slab_count","backdrop"]:
     if context[k]!=candidate.proof[k]:fail("S31R2 comparison finish context changed "+k);return
    var roi:=full_sink_frame(candidate)
    if roi.is_empty():fail("full sink/faucet not visible inside actual framing "+site);return
    if not local.texture:
     if not await local.capture(w,candidate_batch,period,out):fail(local.failure);return
     report.reflection_captures[period]=local.proof.duplicate(true)
    if not local.apply_to(candidate_batch):fail(local.failure);return
    if not await shot(w,site+"-candidate",candidate,candidate_batch,{"rois":roi,"metal_reflection":local.proof.duplicate(true)}):return
    if not candidate_batch.restore(candidate):fail("exact candidate source restore "+candidate_batch.failure);return
    var restored:=Finish.new();var restored_batch:=BatchOwner.new()
    if not restored_batch.snapshot(h) or not restored.select(h) or not restored_batch.activate(restored):fail("exact S31R2 restored comparison");return
    if not await shot(w,site+"-restored",restored,restored_batch):return
    if not restored_batch.restore(restored):fail("original R5 visible owner final restore");return
  if FileAccess.file_exists(SAVE):fail("unexpected save in visual stage");return
  var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
  if not f:fail("proof");return
  f.store_string(JSON.stringify(report,"  ")+"\n");f.close();print("S32_ACTUAL_NATIVE_SINK_LOCAL_METAL_AB_COMPLETE_VISUAL_REVIEW_PENDING");get_tree().quit(0)
