extends Node
# Source-only exact R5 actual residence diagnostic. Never loaded by game.
func _ready()->void:
 var r:=Runner.new();r.name="S37ResidenceRunner";get_tree().root.add_child.call_deferred(r)

class Runner extends Node:
 const MENU="res://menu_integrated_a124_farm_life_review.tscn"
 const WORLD="res://estate_integrated_a124_farm_life_review.tscn"
 const SAVE="user://elyfarm-a124-farm-life-review-save.json"
 const SITES=[{"id":"living","at":Vector2(7.10,5.45),"target":Vector3(6.41,2.05,3.825)},{"id":"vestibule","at":Vector2(7.10,3.825),"target":Vector3(5.65,2.38,3.825)},{"id":"bedroom-threshold","at":Vector2(5.42,3.92),"target":Vector3(5.42,1.55,2.85)}]
 var out:String
 var report:Dictionary={}
 var holder:Node3D
 var original_transform:Transform3D
 var staged_transform:Transform3D
 var pair:Array=[]
 var physical_members:Array=[]
 var baseline_gate:bool=false
 var stopped:bool=false
 var owner_ready:bool=false
 func _ready()->void:process_mode=Node.PROCESS_MODE_ALWAYS;call_deferred("run")
 func fail(s:String)->bool:
  if owner_ready and is_instance_valid(holder):holder.global_transform=original_transform
  stopped=true;print("S37_REJECTED ",s);push_error(s);get_tree().quit(1);return false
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
 func actual_pos(w:Node,x:float,z:float,y:float)->Vector3:
  return w.home.to_global(w.home.house.at(x,z,y))
 func identity(w:Node)->Dictionary:
  var h:Node3D=w.home.house;var f:Dictionary=h.facade_a55_proof()
  if f.solid_wall_meshes!=108 or f.white_gable_panels!=4 or not f.all_wall_surfaces_exact_material or w.use_a56_facade() or w.lights_a55.fixture_count!=45 or w.lights_a55.entries.size()!=75 or h.source_anchors.size()!=51:return {}
  var p:StandardMaterial3D=h.mats.plaster
  if p.albedo_color.to_html()!="e9e1d6ff" or not is_equal_approx(p.normal_scale,.14) or not is_equal_approx(p.roughness,.91) or not p.uv1_scale.is_equal_approx(Vector3.ONE*.72):return {}
  var walls:Array=[]
  for m:MeshInstance3D in h.facade_wall_surfaces+h.facade_gables:
   if m.get_active_material(0)!=p:return {}
   walls.append([str(m.get_path()),m.mesh.get_instance_id(),str(m.global_transform),m.get_active_material(0).get_instance_id()])
  var anchors:Array=[]
  for id in h.source_anchors:
   var a:Dictionary=h.source_anchors[id];anchors.append([id,str(a.position),str(a.basis),str(a.aabb),str(a.plan_center),a.source_asset,a.actual_mesh_count])
  var doors:Array=[]
  for id in h.doors:doors.append([id,str(h.doors[id].global_transform),h.doors[id].get_instance_id(),h.doors[id].state()])
  var collisions:Array=[]
  for c:CollisionShape3D in h.find_children("*","CollisionShape3D",true,false):
   collisions.append([str(c.get_path()),c.get_instance_id(),str(c.global_transform),c.shape.get_instance_id() if c.shape else 0,str(c.shape.get("size")) if c.shape is BoxShape3D else (c.shape.get_class() if c.shape else ""),c.disabled,c.get_parent().get_instance_id()])
  if collisions.size()!=246 or doors.size()!=12:return {}
  var mesh_rows:Array=[]
  for n:MeshInstance3D in h.find_children("*","MeshInstance3D",true,false):
   if n.mesh==null:continue
   var mats:Array=[]
   for i in range(n.mesh.get_surface_count()):var a:Material=n.get_active_material(i);mats.append(a.get_instance_id() if a else 0)
   mesh_rows.append([str(n.get_path()),n.mesh.get_instance_id(),str(n.global_transform),n.visible,n.is_visible_in_tree(),mats])
  var env:Environment=w.get_world_3d().environment
  var source_ids:Array=[]
  for n in [w.lawn_a54,w.stream_a54,w.micro60,w.gm66,w.gravel66,w.geometry]:
   if not is_instance_valid(n):return {}
   source_ids.append([n.get_instance_id(),n.get_script().resource_path])
  return {"wall_total":108,"gables":4,"wall_sha":sha(walls),"white":[p.get_instance_id(),p.albedo_color.to_html(),p.normal_scale,p.roughness,str(p.uv1_scale)],"anchor_count":anchors.size(),"anchors_sha":sha(anchors),"doors":doors.size(),"door_sha":sha(doors),"collision_count":collisions.size(),"collision_sha":sha(collisions),"residence_mesh_sha":sha(mesh_rows),"sources_sha":sha(source_ids),"clock":w.simulation_climate.clock.state(),"weather":w.simulation_climate.sample(),"goods_sha":sha(w.shared_runtime.director.goods.state()),"inventory_sha":sha(w.shared_runtime.tool_inventory_state()),"sky_id":env.sky.get_instance_id() if env.sky else 0,"sky_material_id":env.sky.sky_material.get_instance_id() if env.sky and env.sky.sky_material else 0,"exposure":env.tonemap_exposure,"ambient":env.ambient_light_energy,"probe_count":w.find_children("*","ReflectionProbe",true,false).size(),"fault":str(w.simulation_fault)}
 func geometry_owner(w:Node)->bool:
  var h:Node3D=w.home.house
  if str(h.plan.version)!="A100-interior-layout-candidate-r4":return fail("exact R4 plan version")
  var hall:Array=[]
  for row in h.plan.rooms:
   if row.id=="hall":hall=row.rects
  if hall.size()!=1 or hall[0].size()!=4:return fail("exact vestibule bounds")
  for i in range(4):
   if not is_equal_approx(float(hall[0][i]),[4.82,3.15,3.18,1.35][i]):return fail("exact vestibule bounds")
  var rig:Node3D=w.lights_a55
  var found:Array=[]
  for x:float in [2.,6.,10.,13.5]:
   var at:=actual_pos(w,x,4.68,2.78);var matching:Array=[]
   for n in rig.get_children():
    if n is Node3D and n.global_position.distance_to(at)<.001:matching.append(n)
   if matching.size()!=1:return fail("ambiguous/missing exact original hall holder at "+str(x))
   var n:Node3D=matching[0];var matches:Array=[]
   for e in rig.entries:
    if e.light.get_parent()==n:matches.append(e)
   if matches.size()!=2:return fail("actual hall holder source pair")
   if x==6.:holder=n;pair=matches
   found.append({"x":x,"path":str(n.get_path()),"transform":str(n.global_transform)})
  if not is_instance_valid(holder):return fail("exact source holder")
  original_transform=holder.global_transform;owner_ready=true;staged_transform=original_transform;staged_transform.origin=actual_pos(w,6.41,3.825,2.78)
  var spots:Array=[];var omnis:Array=[]
  for e in pair:
   if e.group!="hall" or e.light.light_color.to_html()!="ffe1b2ff":return fail("original hall source group/color")
   if e.light is SpotLight3D:spots.append(e)
   if e.light is OmniLight3D:omnis.append(e)
  if spots.size()!=1 or omnis.size()!=1:return fail("exact source spot/omni")
  var sl:SpotLight3D=spots[0].light;var ol:OmniLight3D=omnis[0].light
  if not is_equal_approx(float(spots[0].power),.48) or not is_equal_approx(sl.spot_range,2.8) or not is_equal_approx(sl.spot_angle,58.) or not is_equal_approx(float(omnis[0].power),.1632) or not is_equal_approx(ol.omni_range,2.296) or omnis[0].get("aux",false)!=true:return fail("exact source powers/ranges")
  if not sl.position.is_equal_approx(Vector3(0,-.055,0)) or not ol.position.is_equal_approx(Vector3(0,-.07,0)):return fail("exact source offsets")
  for n in holder.find_children("*","MeshInstance3D",true,false):
   if n.get_parent()!=holder or not n.is_visible_in_tree() or n.mesh==null:return fail("actual fixture geometry")
   physical_members.append(n)
  if physical_members.size()!=3:return fail("expected 3 fixture meshes")
  report.owner={"holders":found,"holder_path":str(holder.get_path()),"holder_id":holder.get_instance_id(),"old_transform":str(original_transform),"target_transform":str(staged_transform),"old_inside_plan_hall":false,"target_inside_plan_hall":true,"exact_fixture_mesh_count":3,"exact_source_count":2,"config_sha":config_hash(w)}
  return true
 func config_hash(w:Node)->String:
  var rows:Array=[]
  for e in w.lights_a55.entries:
   var l:Light3D=e.light;var rang:float=l.spot_range if l is SpotLight3D else l.omni_range
   rows.append([str(l.get_path()),l.get_instance_id(),str(l.transform),l.light_color.to_html(),e.power,e.group,e.shadow,e.get("aux",false),rang,l.light_specular,l.get_parent().get_instance_id()])
  for n:MeshInstance3D in physical_members:
   rows.append([str(n.get_path()),n.get_instance_id(),str(n.transform),n.mesh.get_instance_id(),n.get_active_material(0).get_instance_id()])
  return sha(rows)
 func light_ledger(w:Node)->Dictionary:
  var rows:Array=[];var transforms:Array=[];var stable_transforms:Array=[]
  for l:Light3D in w.find_children("*","Light3D",true,false):
   rows.append([str(l.get_path()),l.get_instance_id(),str(l.global_transform),l.light_color.to_html(),l.light_energy,l.shadow_enabled,l.visible])
  for e in w.lights_a55.entries:
   var l:Light3D=e.light
   transforms.append([str(l.get_path()),str(l.global_transform)])
   if l.get_parent()!=holder:stable_transforms.append([str(l.get_path()),str(l.global_transform)])
  return {"world_count":rows.size(),"state_sha":sha(rows),"source_transform_sha":sha(transforms),"other_source_transforms_sha":sha(stable_transforms),"config_sha":config_hash(w),"rows":rows}
 func roof_hit(w:Node,p:Vector3)->Dictionary:
  # The ceiling is actual visible geometry, not a physics body. Test original
  # and exact visible batched meshes, with actual transformed triangles.
  var h:Node3D=w.home.house;var best:float=INF;var hit_path:String=""
  for m:MeshInstance3D in h.roof.find_children("*","MeshInstance3D",true,false):
   if m.mesh==null or not m.is_visible_in_tree() or m.get_active_material(0)!=h.mats.plaster:continue
   var bounds:AABB=m.global_transform*m.mesh.get_aabb()
   if p.x<bounds.position.x-.001 or p.x>bounds.end.x+.001 or p.z<bounds.position.z-.001 or p.z>bounds.end.z+.001 or bounds.end.y<p.y:continue
   var ff:=m.mesh.get_faces()
   for i in range(0,ff.size(),3):
    var hit:Variant=Geometry3D.ray_intersects_triangle(p,Vector3.UP,m.global_transform*ff[i],m.global_transform*ff[i+1],m.global_transform*ff[i+2])
    if hit is Vector3:
     var d:float=hit.y-p.y
     if d>=0. and d<best:best=d;hit_path=str(m.get_path())
  return {"path":hit_path,"gap_above_holder_origin_m":best if not hit_path.is_empty() else -1.}
 func ray(w:Node,a:Vector3,b:Vector3)->Dictionary:
  var q:=PhysicsRayQueryParameters3D.create(a,b)
  q.collide_with_areas=false
  if w.player is CollisionObject3D:q.exclude=[w.player.get_rid()]
  var r:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(q)
  return r
 func source_ray(w:Node,l:Light3D,p:Vector3)->Dictionary:
  var d:=p-l.global_position;var dist:=d.length();var reach:float=l.spot_range if l is SpotLight3D else l.omni_range
  var in_range:bool=dist<=reach and dist>.001
  var cone:bool=not l is SpotLight3D or (-l.global_transform.basis.z.normalized()).dot(d.normalized())>=cos(deg_to_rad(l.spot_angle))
  var hit:Dictionary={}
  if in_range and cone and l.visible and l.light_energy>=.05:hit=ray(w,l.global_position,p)
  var blocked:bool=not hit.is_empty()
  return {"eligible":in_range and cone and l.visible and l.light_energy>=.05,"visible":in_range and cone and l.visible and l.light_energy>=.05 and not blocked,"occluder":str(hit.collider.get_path()) if blocked else ""}
 func coverage(w:Node)->Dictionary:
  var rows:Array=[];var pair_clear:int=0;var all_clear:int=0;var pair_blocked:int=0
  for x:float in [5.10,5.65,6.20,6.75,7.30,7.75]:
   for z:float in [3.37,3.825,4.28]:
    var p:=actual_pos(w,x,z,w.home.house.floor_y+.045)
    var row:Dictionary={"x":x,"z":z,"world":str(p),"local_pair":[],"all_direct_count":0}
    var any_pair:bool=false;var blocked_pair:bool=false
    for e in w.lights_a55.entries:
     var l:Light3D=e.light;var r:=source_ray(w,l,p)
     if r.visible:row.all_direct_count+=1
     if l.get_parent()==holder:
      row.local_pair.append({"path":str(l.get_path()),"sample":r});any_pair=any_pair or r.visible;blocked_pair=blocked_pair or (r.eligible and not r.visible)
    if any_pair:pair_clear+=1
    if blocked_pair and not any_pair:pair_blocked+=1
    if row.all_direct_count>0:all_clear+=1
    rows.append(row)
  return {"rows":rows,"floor_samples":18,"pair_clear":pair_clear,"pair_blocked":pair_blocked,"any_a55_direct_clear":all_clear,"all_direct_uncovered":18-all_clear}
 func fixture_rects()->Array:
  var rows:Array=[];var cam:=get_viewport().get_camera_3d()
  for n:MeshInstance3D in physical_members:
   var box:=n.mesh.get_aabb();var lo:=Vector2.INF;var hi:=-Vector2.INF;var count:int=0
   for i in range(8):
    var p:=n.global_transform*box.get_endpoint(i)
    if cam.is_position_behind(p):continue
    var s:=cam.unproject_position(p);lo=lo.min(s);hi=hi.max(s);count+=1
   if count>0:
    var rect:=Rect2(lo,hi-lo).intersection(get_viewport().get_visible_rect())
    if rect.has_area():rows.append([floori(rect.position.x),floori(rect.position.y),ceili(rect.end.x),ceili(rect.end.y)])
  return rows
 func snapshot(w:Node,period:String)->bool:
  if w.is_processing() or w.simulation_climate.running:return fail("no live clock manipulation")
  var hour:int=21 if period=="night" else 11 if period=="day" else 18
  var minute:int=30 if period=="day" else 0
  var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":hour,"minute":minute,"second":0}))
  var st:Dictionary=w.simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
  if not w.simulation_climate.clock.restore(st):return fail("exact stage clock")
  w.simulation_climate._sync();w.climate_director.apply_sample()
  var sample:Dictionary=w.simulation_climate.sample();w.geometry.update_weather_appearance(sample);w.apply_a55_sample(sample)
  if period=="night" and (sample.source_index!=29781 or float(sample.solar_wm2)>.01):return fail("exact night sample")
  if period=="day" and (sample.source_index!=29771 or absf(float(sample.cloud_cover_pct)-13.5)>.01 or absf(float(sample.solar_wm2)-794.)>.01):return fail("exact day sample")
  return true
 func pose(w:Node,s:Dictionary)->bool:
  get_tree().paused=false
  var h:Node3D=w.home.house
  var p:Vector3=h.to_global(h.at(s.at.x,s.at.y,h.floor_y+.030))
  var floor_hit:=ray(w,p+Vector3.UP*.30,p-Vector3.UP*.25)
  if floor_hit.is_empty() or not h.is_ancestor_of(floor_hit.collider):return fail("actual floor/eye point "+s.id)
  w.player.global_position=p;w.player.velocity=Vector3.ZERO;await w.aim_a30(h.to_global(h.at(s.target.x,s.target.z,s.target.y)))
  w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true)
  await frames(8)
  w.apply_a55_sample(w.simulation_climate.sample())
  await frames(3);get_tree().paused=true
  return true
 func shot(w:Node,period:String,s:Dictionary,variant:String,baseline:Dictionary={}) -> Dictionary:
  if not await pose(w,s):return {}
  var id:String=period+"-"+s.id+"-"+variant
  print("S37_PROGRESS DRAW "+id)
  for i in range(2):await RenderingServer.frame_post_draw
  var contract:=identity(w);var ledger:=light_ledger(w);var cam:=get_viewport().get_camera_3d()
  if contract.is_empty() or ledger.world_count!=100 or ledger.config_sha!=report.owner.config_sha or contract.fault!="" or contract.probe_count!=1:fail("actual original source identity "+id);return {}
  var cam_state:Dictionary={"world":str(cam.global_transform),"fov":cam.fov,"scale":get_viewport().scaling_3d_scale}
  if not baseline.is_empty():
   if contract!=baseline.contract or cam_state!=baseline.camera or ledger.other_source_transforms_sha!=baseline.light_ledger.other_source_transforms_sha:fail("unrelated source/geometry/camera state "+id);return {}
   if variant=="restored" and ledger.state_sha!=baseline.light_ledger.state_sha:fail("light state did not restore "+id);return {}
  var im:=get_viewport().get_texture().get_image()
  if not im or im.get_size()!=Vector2i(1280,720) or im.save_png(out.path_join(id+".png"))!=OK:fail("actual native frame "+id);return {}
  var c:=coverage(w)
  var rects:=fixture_rects();var owner_hit:=ray(w,cam.global_position,holder.global_position)
  var owner_visible:bool=not rects.is_empty() and owner_hit.is_empty()
  var data:Dictionary={"id":id,"actual_native_staged_eye":true,"size":[im.get_width(),im.get_height()],"contract":contract,"camera":cam_state,"light_ledger":ledger,"fixture_rects":rects,"fixture_owner_unoccluded":owner_visible,"fixture_owner_occluder":str(owner_hit.collider.get_path()) if not owner_hit.is_empty() else "","coverage":c,"holder_transform":str(holder.global_transform)}
  report.views.append(data);print("S37_PROGRESS CAPTURE "+id)
  return data
 func pair_period(w:Node,period:String,sites:Array,night_only_gate:bool)->bool:
  get_tree().paused=false;holder.global_transform=original_transform
  if not snapshot(w,period):return false
  var baselines:Array=[]
  for s in sites:
   var b:=await shot(w,period,s,"baseline")
   if b.is_empty():return false
   baselines.append(b)
  if night_only_gate:
   var b:Dictionary=baselines[1].coverage
   # A genuinely deficient actual corridor must be evidenced, not just a
   # plan label mismatch. Count floor points inaccessible to ALL A55 sources.
   var old_visible:bool=false
   for v in baselines:old_visible=old_visible or v.fixture_owner_unoccluded
   baseline_gate=b.pair_blocked>=4 and b.all_direct_uncovered>=3 and old_visible
   report.baseline_gate={"passed":baseline_gate,"actual_baseline_owner_visible":old_visible,"pair_blocked":b.pair_blocked,"all_direct_uncovered":b.all_direct_uncovered,"required_pair_blocked":4,"required_all_direct_uncovered":3,"note":"source geometry/physics-only threshold plus actual raw images, not a photoreal claim"}
   if not baseline_gate:return true
  get_tree().paused=false;holder.global_transform=staged_transform
  var candidates:Array=[]
  for i in range(sites.size()):
   var c:=await shot(w,period,sites[i],"candidate",baselines[i])
   if c.is_empty():return false
   candidates.append(c)
  get_tree().paused=false;holder.global_transform=original_transform
  for i in range(sites.size()):
   var r:=await shot(w,period,sites[i],"restored",baselines[i])
   if r.is_empty():return false
  if night_only_gate:
   var old:Dictionary=baselines[1].coverage;var new:Dictionary=candidates[1].coverage
   var new_visible:bool=false
   for v in candidates:new_visible=new_visible or v.fixture_owner_unoccluded
   report.night_actual_coverage_improved=new.pair_clear>old.pair_clear and new.all_direct_uncovered<old.all_direct_uncovered and new_visible
   report.actual_candidate_owner_visible=new_visible
  return true
 func run()->void:
  out=OS.get_environment("ELY_S37_OUT")
  var expected:=OS.get_environment("ELY_S37_RENDERER")
  if DisplayServer.get_name()=="headless" or not "--s37-hall-source-review" in OS.get_cmdline_user_args() or expected not in ["gl_compatibility","mobile"] or RenderingServer.get_current_rendering_method()!=expected or out.is_empty() or FileAccess.file_exists(out.path_join("proof.json")) or FileAccess.file_exists(SAVE) or ProjectSettings.get_setting("application/run/main_scene")!=MENU:fail("explicit native opt-in clean R5 stage");return
  if DirAccess.make_dir_recursive_absolute(out)!=OK:fail("output");return
  GameState.render_quality=1;GameState.adaptive_resolution=false;GameState.resume_requested=false
  report={"base":"2dec8ab1d2245c1d79e648ec31b449958afd55cb","s32_source":"caea63df72ff3ea9d209fa47c5d3415c21d728e6","actual_native":true,"stage_only":true,"visual_acceptance_pending":true,"continuous_play_claimed":false,"renderer":expected,"views":[]}
  print("S37_PROGRESS MENU_START")
  get_tree().change_scene_to_file(MENU);var m:=await wait_scene(MENU)
  if not m:return
  await frames(8)
  if not m.continue_game.disabled or not await click(m.new_game):fail("clean actual New");return
  var w:=await wait_scene(WORLD)
  if not w:return
  print("S37_PROGRESS WORLD_READY")
  w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;w.player.set_pov(false);w.player.set_control(false)
  get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X
  if not geometry_owner(w):return
  var oldroof:=roof_hit(w,original_transform.origin);var newroof:=roof_hit(w,staged_transform.origin)
  report.ceiling_support={"old":oldroof,"proposed":newroof,"note":"actual visible plaster mesh triangle ray, not claimed attached; existing floating gap reported"}
  if oldroof.path.is_empty() or newroof.path.is_empty() or newroof.gap_above_holder_origin_m>oldroof.gap_above_holder_origin_m+.015 or newroof.gap_above_holder_origin_m>.25:fail("actual ceiling support geometry");return
  if not await pair_period(w,"night",SITES,true):return
  if baseline_gate and report.get("night_actual_coverage_improved",false) and "--s37-conditional-day-dusk" in OS.get_cmdline_user_args():
   if not await pair_period(w,"day",[SITES[0]],false):return
   if not await pair_period(w,"dusk",[SITES[1]],false):return
  if holder.global_transform!=original_transform or FileAccess.file_exists(SAVE):fail("unexpected final transform/save");return
  report.status="night_ab_restored_visual_review_pending" if baseline_gate else "baseline_only_no_defect_gate"
  var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
  if not f:fail("proof");return
  f.store_string(JSON.stringify(report,"  ")+"\n");f.close();print("S37_ACTUAL_NATIVE_HALL_QA_COMPLETE ",report.status);get_tree().quit(0)
