extends Node
func _ready()->void:
 var runner:=Runner.new();runner.name="ArchitectureS29Runner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 ## Explicit actual full-world native A/B. Must be separately staged and run
 ## with clean XDG directories; no source/default/production startup mutation.
 const Review=preload("res://architecture_source_guard_s28.gd")
 const Overlay=preload("res://window_optics_s29.gd")
 const MENU="res://menu_integrated_a124_farm_life_review.tscn"
 const WORLD="res://estate_integrated_a124_farm_life_review.tscn"
 var out:String
 var report:Dictionary
 var frozen:Dictionary
 var roi:Dictionary
 var optics:Overlay
 var reflection_receipt:Dictionary={}
 func _ready()->void:process_mode=Node.PROCESS_MODE_ALWAYS;call_deferred("run")
 func fail(reason:String)->void:
  print("S29_ARCHITECTURE_REJECTED ",reason);push_error(reason);get_tree().quit(1)
 func wait_scene(path:String)->Node:
  var deadline:int=Time.get_ticks_msec()+180000
  while Time.get_ticks_msec()<deadline:
   var w:=get_tree().current_scene
   if is_instance_valid(w) and w.scene_file_path==path:
    if path==MENU:return w
    if not str(w.get("simulation_fault")).is_empty():fail(str(w.get("simulation_fault")));return null
    if w.get("source_ready8")==true and w.get("source_ready12")==true and w.get("needs_ready")==true:return w
   await get_tree().process_frame
  fail("world/menu readiness timeout");return null
 func frames(n:int)->void:
  for i in range(n):await get_tree().process_frame
 func click(b:Button)->void:
  var p:=b.get_global_rect().get_center();var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;get_viewport().push_input(m,true)
  for down in [true,false]:
   var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=p;e.global_position=p;get_viewport().push_input(e,true);await frames(4)
 func digest(v:Variant)->String:
  return JSON.stringify(v).sha256_text()
 func props(obj:Object,names:Array)->Dictionary:
  var r:Dictionary={}
  if not is_instance_valid(obj):return r
  var available:Array=[]
  for q in obj.get_property_list():available.append(String(q.name))
  for k in names:
   if k in available:r[k]=str(obj.get(k))
  return r
 func scene_state(w:Node)->Dictionary:
  var mesh:Array=[];var multi:Array=[];var collision:Array=[]
  for n:MeshInstance3D in w.geometry.find_children("*","MeshInstance3D",true,false):
   if n.has_meta("s28_review_overlay"):continue
   mesh.append([str(n.get_path()),str(n.global_transform),n.mesh.get_instance_id() if n.mesh else 0,n.visible,n.is_visible_in_tree(),n.layers,n.cast_shadow])
  for n:MultiMeshInstance3D in w.geometry.find_children("*","MultiMeshInstance3D",true,false):
   var mm:=n.multimesh
   multi.append([str(n.get_path()),str(n.global_transform),n.is_visible_in_tree(),mm.mesh.get_instance_id() if mm and mm.mesh else 0,mm.visible_instance_count if mm else -1,mm.instance_count if mm else -1])
  for n:CollisionShape3D in w.find_children("*","CollisionShape3D",true,false):
   var body:CollisionObject3D=n.get_parent() as CollisionObject3D
   collision.append([str(n.get_path()),str(n.global_transform),n.disabled,n.shape.get_instance_id() if n.shape else 0,body.collision_layer if body else 0,body.collision_mask if body else 0])
  var cam:=get_viewport().get_camera_3d();var env:Environment=w.geometry.world_environment
  var light:Array=[]
  for n:Light3D in w.lights_a55.find_children("*","Light3D",true,false):
   light.append([str(n.get_path()),str(n.global_transform),n.light_color.to_html(),n.light_energy,n.visible,n.shadow_enabled])
  var attrs:=props(cam.attributes,["exposure_multiplier","exposure_sensitivity","auto_exposure_enabled","auto_exposure_speed","auto_exposure_scale"])
  return {"mesh_sha":digest(mesh),"mesh_count":mesh.size(),"multimesh_sha":digest(multi),"multimesh_count":multi.size(),"collision_sha":digest(collision),"collision_count":collision.size(),"camera":str(cam.global_transform),"camera_fov":cam.fov,"environment":props(env,["tonemap_mode","tonemap_exposure","tonemap_white","ambient_light_color","ambient_light_energy","reflected_light_source","ambient_light_source","background_mode","background_energy_multiplier","adjustment_enabled","adjustment_brightness","adjustment_contrast","adjustment_saturation","sky","sky_rotation"]),"camera_attributes":attrs,"clock":w.simulation_climate.clock.state(),"weather":w.simulation_climate.sample(),"lights_sha":digest(light),"fixture_count":w.lights_a55.fixture_count,"probe_count":w.find_children("*","ReflectionProbe",true,false).size(),"terrain_material_count":w.geometry.terrain_materials.size(),"terrain_material_ids":material_ids(w.geometry.terrain_materials),"goods_sha":digest(w.shared_runtime.director.goods.state()),"inventory_sha":digest(w.shared_runtime.tool_inventory_state()),"paused":get_tree().paused,"scaling":get_viewport().scaling_3d_scale,"msaa":get_viewport().msaa_3d}
 func material_ids(mats:Array)->Array:
  var out_ids:Array=[]
  for m in mats:out_ids.append(m.get_instance_id() if is_instance_valid(m) else 0)
  return out_ids
 func broker_settle(w:Node)->bool:
  var deadline:int=Time.get_ticks_msec()+90000
  while Time.get_ticks_msec()<deadline:
   var brokers:=get_tree().get_nodes_in_group("vehicle_low_request_brokers")
   var pending:int=0
   for n in w.geometry.find_children("*","Node3D",true,false):
    if n is VehicleLodA51:pending+=int(n.metrics().pending_low_requests)
   if brokers.is_empty() and pending==0:
    var before:Dictionary=scene_state(w)
    await frames(4)
    if before==scene_state(w):return true
   await get_tree().process_frame
  fail("bounded actual source broker/scene not stable");return false
 func screen_rect(cam:Camera3D,m:MeshInstance3D)->Rect2:
  var a:AABB=m.mesh.get_aabb()
  var minv:=Vector2.INF;var maxv:Vector2=-Vector2.INF
  for i in range(8):
   var pos:Vector3=m.global_transform*a.get_endpoint(i)
   if cam.is_position_behind(pos):return Rect2()
   var v:Vector2=cam.unproject_position(pos)
   minv=minv.min(v);maxv=maxv.max(v)
  return Rect2(minv,maxv-minv).intersection(get_viewport().get_visible_rect())
 func roi_rows(w:Node,entries:Array)->Array:
  var cam:=get_viewport().get_camera_3d();var rows:Array=[]
  for row in entries:
   if not is_instance_valid(row.get("body")):continue
   var rect:Rect2=screen_rect(cam,row.node)
   if rect.size.x<22. or rect.size.y<22.:continue
   rect=rect.grow(-3.0)
   var tests:int=0;var hits:int=0
   for iy in range(5):
    for ix in range(5):
     var pixel:Vector2=rect.position+rect.size*Vector2((float(ix)+.5)/5.,(float(iy)+.5)/5.)
     var origin:Vector3=cam.project_ray_origin(pixel);var dir:Vector3=cam.project_ray_normal(pixel)
     var q:=PhysicsRayQueryParameters3D.create(origin,origin+dir*30.0)
     q.exclude=[w.player.get_rid()]
     var hit:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(q)
     tests+=1
     if hit.get("collider")==row.body:hits+=1
   if hits>=18:
    rows.append({"node":str(row.node.get_path()),"id":str(row.get("id","wall")),"rect":[ceili(rect.position.x),ceili(rect.position.y),floori(rect.size.x)-1,floori(rect.size.y)-1],"ray_hits":hits,"ray_tests":tests,"area":rect.get_area()})
  rows.sort_custom(func(a,b):return float(a.area)>float(b.area))
  return rows
 func shot(w:Node,id:String,review:Review)->bool:
  print("S29_PROGRESS DRAW "+id)
  for i in range(2):await RenderingServer.frame_post_draw
  if not review.verify_source_for_s28(optics.selected()) or not optics.verify() or frozen!=scene_state(w):fail("source geometry/material/light/camera/exposure/terrain/clock guard "+id);return false
  var vp:=get_viewport();var img:=vp.get_texture().get_image()
  if img==null or img.get_width()<720 or img.get_height()<500 or img.save_png(out.path_join(id+".png"))!=OK:fail("native frame "+id);return false
  var source_receipt:Dictionary=review.receipt();source_receipt.all_source_guards=review.verify_source_for_s28(optics.selected())
  report.views.append({"id":id,"camera":str(vp.get_camera_3d().global_transform),"resolution":[img.get_width(),img.get_height()],"plaster_active":false,"variant":optics.variant,"receipt":source_receipt,"s29_receipt":optics.receipt(),"reflection_receipt":reflection_receipt,"scene_state":scene_state(w),"roi":roi})
  print("S29_ARCHITECTURE_CHECKPOINT ",id);return true
 func run()->void:
  out=OS.get_environment("ELY_S29_OUT")
  if DisplayServer.get_name()=="headless" or not "--a55-architecture-s29-native-ab" in OS.get_cmdline_user_args() or out.is_empty() or FileAccess.file_exists(out.path_join("proof.json")) or ProjectSettings.get_setting("application/run/main_scene")!=MENU:
   fail("explicit native opt-in, clean default R5 stage/output required");return
  if FileAccess.file_exists("user://elyfarm-a124-farm-life-review-save.json"):fail("fresh isolated XDG required");return
  if DirAccess.make_dir_recursive_absolute(out)!=OK:fail("output unavailable");return
  for view_id in ["front","grazing"]:
   for variant in ["baseline","sky-only","local-only","restored"]:
    if FileAccess.file_exists(out.path_join(view_id+"-"+variant+".png")):fail("output frame already exists");return
  report={"base":"2dec8ab1d2245c1d79e648ec31b449958afd55cb","actual_native_world":true,"stage_only":true,"visual_acceptance_pending":true,"views":[]}
  GameState.render_quality=1;GameState.adaptive_resolution=false;GameState.resume_requested=false
  print("S29_PROGRESS MENU_START")
  # Runner must persist across actual menu/world transitions.
  get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU)
  if not is_instance_valid(menu):return
  await frames(8)
  if not menu.continue_game.disabled:fail("expected clean New");return
  print("S29_PROGRESS NEW_WORLD_START")
  await click(menu.new_game)
  var w:=await wait_scene(WORLD);if not is_instance_valid(w):return
  print("S29_PROGRESS WORLD_READY")
  await frames(6)
  var r:=Review.new();if not r.select(w):fail("A55 role/probe/pane selection: "+r.select_reason);return
  w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;w.player.set_pov(false);w.player.set_control(false)
  var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":11,"minute":30,"second":0}))
  var st:Dictionary=w.simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
  if not w.simulation_climate.clock.restore(st):fail("visual clock");return
  w.simulation_climate._sync();w.climate_director.apply_sample();var sample:Dictionary=w.simulation_climate.sample();w.geometry.update_weather_appearance(sample);w.apply_a55_sample(sample)
  if absf(float(sample.cloud_cover_pct)-13.5)>.01 or absf(float(sample.solar_wm2)-794.)>.01:fail("exact source daylight sample mismatch");return
  get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X
  optics=Overlay.new()
  if not optics.install(w,r):fail("S29 exact source sky/pergola/tree reflection install "+optics.local.reason);return
  print("S29_PROGRESS EXACT_SOURCE_SKY_PANES_READY")
  var origin:Vector3=w.geometry.v(0.,0.,0.)
  var view_sites:Array=[]
  # Same near actual east pane as S27, and west pane from oblique outer
  # courtyard angle. Camera remains player-eye height, same exposure/state.
  for spec in [{"id":"front","pane":r.panes[1].node,"offset":Vector2(.35,3.)},{"id":"grazing","pane":r.panes[0].node,"offset":Vector2(-3.35,1.70)}]:
   var pane:MeshInstance3D=spec.pane
   var pane_root:Node3D=pane.get_parent().get_parent()
   var basis:Basis=pane_root.global_transform.basis
   var normal:Vector3=basis.z.normalized()
   var side:Vector3=basis.x.normalized()
   var pos:Vector3=pane.global_position+side*spec.offset.x+normal*spec.offset.y
   var at:=Vector2(pos.x-origin.x,pos.z-origin.z)
   view_sites.append({"id":spec.id,"at":at,"target":pane.global_position,"selected_pane":pane,"normal":normal})
  for view in view_sites:
   print("S29_PROGRESS SITE_START "+view.id)
   get_tree().paused=false
   var target:Vector3=view.target
   await w.staged_view(view.at,target);target.y=w.player.head.global_position.y;await w.aim_a30(target)
   w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true)
   get_tree().paused=true
   if not await broker_settle(w):return
   if not optics.rebase_source_visibility():fail("source reflection LOD visibility rebase");return
   print("S29_PROGRESS SITE_SOURCE_STABLE "+view.id)
   var wall_rois:Array=roi_rows(w,r.walls);var pane_rois:Array=roi_rows(w,r.panes)
   if wall_rois.is_empty() or pane_rois.is_empty():fail("no verified visible wall/pane crop at "+view.id);return
   var row:Dictionary={}
   for item in pane_rois:
    if item.node==str(view.selected_pane.get_path()):row=item;break
   if row.is_empty():fail("selected living pane not visible at "+view.id);return
   var cam:=get_viewport().get_camera_3d()
   var rect:=Rect2(row.rect[0],row.rect[1],row.rect[2],row.rect[3])
   var r_visible:int=0;var cos_values:Array=[];var sky_pixels:Array=[]
   for iy in range(10):
    for ix in range(10):
     var pixel:=rect.position+rect.size*Vector2((float(ix)+.5)/10.,(float(iy)+.5)/10.)
     var v:Vector3=-cam.project_ray_normal(pixel)
     var n:Vector3=view.normal
     if n.dot(v)<0.:n=-n
     var q:=PhysicsRayQueryParameters3D.create(cam.project_ray_origin(pixel),cam.project_ray_origin(pixel)-v*30.)
     q.exclude=[w.player.get_rid()]
     var hit:Dictionary=w.get_world_3d().direct_space_state.intersect_ray(q)
     if hit.get("collider")!=view.selected_pane.get_parent():continue
     var ci:=clampf(n.dot(v),0.,1.);var refl:Vector3=-v+2.*n*ci
     cos_values.append(ci)
     if refl.y>.10:r_visible+=1;sky_pixels.append([int(pixel.x),int(pixel.y)])
   if r_visible<10 or cos_values.size()<65:fail("insufficient visible hit/upper-sky angular coverage "+view.id);return
   cos_values.sort()
   var med:float=cos_values[cos_values.size()/2]
   if (view.id=="front" and med<.80) or (view.id=="grazing" and med>.70):fail("insufficient actual normal/grazing angular separation "+str(med));return
   roi={"wall":wall_rois[0],"pane":row,"sky_direction_samples":r_visible,"sky_sample_pixels":sky_pixels,"median_cos_incidence":med,"angle_samples":cos_values.size()}
   frozen=scene_state(w)
   print("S29_PROGRESS ROI_READY "+view.id+" "+JSON.stringify(roi))
   if str(frozen.camera_attributes.get("auto_exposure_enabled","false"))=="true":fail("auto exposure must be inactive for matched render");return
   reflection_receipt={}
   if not await shot(w,view.id+"-baseline",r):return
   if not optics.select_variant(1):fail("S28 sky-only reference");return
   if not await shot(w,view.id+"-sky-only",r):return
   print("S29_PROGRESS REFLECTION_VIEW "+view.id)
   var mirror_proof:Dictionary=optics.capture_local(get_viewport().get_camera_3d())
   if mirror_proof.is_empty():fail("actual source mirror ray parity "+view.id);return
   for i in range(2):await RenderingServer.frame_post_draw
   var im:Image=optics.local_image()
   if not im or im.is_empty() or im.get_width()!=640 or im.get_height()!=360:fail("reflection target image "+view.id);return
   var cov:int=0;var empty:int=0
   for y in range(0,360,3):
    for x in range(0,640,3):
     var alpha:float=im.get_pixel(x,y).a
     if alpha>.5:cov+=1
     elif alpha<.01:empty+=1
   if cov<40 or empty<40:fail("actual isolated reflection target lacks geometry or transparent background "+view.id);return
   var hit_samples:int=0
   for v in roi.sky_sample_pixels:
    var xx:int=clampi(639-int(float(v[0])*.5),0,639);var yy:int=clampi(int(float(v[1])*.5),0,359)
    if im.get_pixel(xx,yy).a>.5:hit_samples+=1
   if hit_samples<3:fail("actual reflection no visible local geometry in upper pane rays "+view.id);return
   if im.save_png(out.path_join(view.id+"-local-reflection-target.png"))!=OK:fail("reflection target save");return
   reflection_receipt={"mirror":mirror_proof,"geometry_coverage_samples":cov,"background_samples":empty,"upper_pane_geometry_hit_samples":hit_samples,"target_size":[640,360],"one_update_per_site":true}
   if not optics.select_variant(2):fail("local geometry reflection variant");return
   if not await shot(w,view.id+"-local-only",r):return
   if not optics.select_variant(0):fail("source restoration");return
   if not await shot(w,view.id+"-restored",r):return
   for i in range(1,4):
    if report.views[-1].camera!=report.views[-1-i].camera or report.views[-1].resolution!=report.views[-1-i].resolution:fail("camera/resolution changed");return
  print("S29_PROGRESS FINAL_EXACT_RESTORE")
  if not r.verify() or not optics.verify() or optics.variant!=0 or optics.local.updates!=2 or r.active_glass or r.active_plaster or w.lights_a55.fixture_count!=45:fail("final original source guard");return
  report["restored_exact_source"]=true;report["no_save_written"]=not FileAccess.file_exists("user://elyfarm-a124-farm-life-review-save.json")
  if not report.no_save_written:fail("unexpected save");return
  var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
  if f==null:fail("proof output");return
  f.store_string(JSON.stringify(report,"  ")+"\n");f.close()
  print("S29_ACTUAL_NATIVE_LOCAL_GLASS_AB_CAPTURED_VISUAL_ACCEPTANCE_PENDING");get_tree().quit(0)
