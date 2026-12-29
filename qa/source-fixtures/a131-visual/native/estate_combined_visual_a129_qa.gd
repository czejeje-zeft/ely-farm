extends "res://estate_integrated_a115_life_s7d_review.gd"
## Combined Linux actual native A/B, exactly ONE inherited A125 world startup.
## Neither source candidate changes default production; restore original world
## after each lane and release its transient resources before the next.
const MangoA126=preload("res://tree_private_mango_a126.gd")
var mango:MangoA126
var rows:Array=[]
var physical:Array=[]
var source_before:Array=[]
var source_layout:Array=[]
var facade:Dictionary={}
var canonical_count:int=0
var belt_count:int=0
var terrain_binding:Dictionary={}
const LocalProbe=preload("res://interior_ambient_a123_candidate.gd")
var indoor123:RefCounted
var views123:Array=[]
var actual_room123:Dictionary={}
var before123:Dictionary={}
var pose123:Dictionary={}
var facade123:Dictionary={}
var geometry123:Dictionary={}
var optional_lawn123:Dictionary={}
var actual_parity123:Array=[]

var combined_results:Dictionary={}
var combined_out:String
var startup_count:int=0
var startup_duration_ms:int=0
var combined_start_ms:int=0
var initial_probe:Dictionary={}
var all_restored:bool=true
func a33_path()->String:return "user://elyfarm-combined-visual-129-qa-save.json"
func settings_path()->String:return "user://elyfarm-combined-visual-129-qa-settings.json"
func control_path()->String:return "user://elyfarm-combined-visual-129-qa-controls.json"
func _ready()->void:
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 startup_count+=1
 var startup_ms:=Time.get_ticks_msec()
 await super._ready()
 startup_duration_ms=Time.get_ticks_msec()-startup_ms
 if DisplayServer.get_name()=="headless" or not simulation_fault.is_empty():
  push_error("Combined visual requires actual native A125 world and clean simulation");get_tree().quit(2);return
 facade=home.house.facade_a55_proof();facade123=facade.duplicate(true)
 assert(facade.all_wall_surfaces_exact_material and facade.original_wood_trim_door_roof_retained and facade.white_gable_panels==4 and lights_a55.fixture_count==45)
 assert(is_instance_valid(tree_light_a122) and tree_light_a122.proof().actual_material_slots==44 and is_instance_valid(probe_a55))
 assert(lawn_a54.sites.size()==1677 and garden_proof113r2.native_selected_count==24)
 for p in get_property_list():
  if p.name=="lawn_pbr_proof_a125r2":terrain_binding=get("lawn_pbr_proof_a125r2").duplicate(true)
 optional_lawn123=terrain_binding.duplicate(true)
 combined_out=ProjectSettings.globalize_path("res://../qa/quality/M6/combined-visual-source-ab")
 DirAccess.make_dir_recursive_absolute(combined_out)
 a131_actual_resource_census(self,combined_out,"pre-lanes")
 call_deferred("run_all")
func texture_census_material(m:Material,seen_materials:Dictionary,textures:Dictionary)->void:
 if not m or seen_materials.has(m.get_instance_id()):return
 seen_materials[m.get_instance_id()]=true
 var candidates:Array=[]
 if m is ShaderMaterial and m.shader:
  for u in m.shader.get_shader_uniform_list():
   var v:Variant=m.get_shader_parameter(u.name)
   if v is Texture2D:candidates.append(v)
 elif m is StandardMaterial3D:
  for prop in m.get_property_list():
   if not (int(prop.usage)&PROPERTY_USAGE_STORAGE):continue
   var v:Variant=m.get(prop.name)
   if v is Texture2D:candidates.append(v)
 for t:Texture2D in candidates:
  var id:=t.get_instance_id()
  if not textures.has(id):textures[id]={"path":str(t.resource_path),"width":t.get_width(),"height":t.get_height(),"pixels":t.get_width()*t.get_height()}
func a131_actual_resource_census(w:Node,out:String,stage_label:String)->void:
 var seen_materials:Dictionary={};var textures:Dictionary={}
 for n in w.find_children("*","GeometryInstance3D",true,false):
  texture_census_material(n.material_override,seen_materials,textures)
  texture_census_material(n.material_overlay,seen_materials,textures)
  if n is MeshInstance3D and n.mesh:
   for i in range(n.mesh.get_surface_count()):texture_census_material(n.get_active_material(i),seen_materials,textures)
  elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
   for i in range(n.multimesh.mesh.get_surface_count()):texture_census_material(n.multimesh.mesh.surface_get_material(i),seen_materials,textures)
 var family:Dictionary={}
 for t in textures.values():
  var parts:Array=t.path.trim_prefix("res://").split("/")
  var name:String="runtime/no_file" if t.path.is_empty() else str(parts[2]) if parts.size()>2 and parts[0]=="assets" and parts[1]=="generated" else str(parts[1]) if parts.size()>1 else str(parts[0])
  if not family.has(name):family[name]={"textures":0,"base_mip_pixel_area":0}
  family[name].textures+=1;family[name].base_mip_pixel_area+=t.pixels
 var ranked:Array=[]
 for k in family:ranked.append({"family":k,"textures":family[k].textures,"base_mip_pixel_area":family[k].base_mip_pixel_area})
 ranked.sort_custom(func(a,b):return a.base_mip_pixel_area>b.base_mip_pixel_area)
 var top:Array=textures.values();top.sort_custom(func(a,b):return a.pixels>b.pixels)
 var report:Dictionary={"actual_native_world":true,"actual_renderer":RenderingServer.get_current_rendering_method(),"actual_gpu_name":RenderingServer.get_video_adapter_name(),"stage":stage_label,"unique_materials":seen_materials.size(),"unique_2d_texture_resources":textures.size(),"ranked_pixel_area":ranked,"top_textures_by_pixel_area":top.slice(0,32),"godot_tracked_static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"godot_tracked_static_peak_bytes":Performance.get_monitor(Performance.MEMORY_STATIC_MAX),"render_video_mem_monitor_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"render_texture_mem_monitor_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),"render_buffer_mem_monitor_bytes":Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED),"pixel_area_not_vram_bytes":true,"user_device_memory_claim":false}
 var f:=FileAccess.open(out.path_join("a131-native-resource-census-"+stage_label+".json"),FileAccess.WRITE)
 assert(f);f.store_string(JSON.stringify(report,"\t"));f.close()
 print("A131_ACTUAL_GRAPHICAL_RESOURCE_CENSUS ",stage_label," textures ",textures.size()," materials ",seen_materials.size())

func probe_snapshot()->Dictionary:
 return {"id":probe_a55.get_instance_id(),"tf":str(probe_a55.global_transform),"size":str(probe_a55.size),"interior":probe_a55.interior,"blend":probe_a55.blend_distance,"ambient_mode":probe_a55.ambient_mode,"ambient_color":probe_a55.ambient_color,"ambient_energy":probe_a55.ambient_color_energy,"update_mode":probe_a55.update_mode,"intensity":probe_a55.intensity}
func original_lawn()->bool:
 var current:Dictionary={}
 for p in get_property_list():
  if p.name=="lawn_pbr_proof_a125r2":current=get("lawn_pbr_proof_a125r2")
 return current==terrain_binding
func record_failure(lane:String,stage:String,detail:Dictionary)->void:
 combined_results[lane]={"ok":false,"failed_stage":stage,"detail":detail}
 print("COMBINED_VISUAL_LANE_FAILED ",lane," ",stage," ",JSON.stringify(detail))
func save_combined()->void:
 var f:=FileAccess.open(combined_out.path_join("proof.json"),FileAccess.WRITE)
 if f:
  f.store_string(JSON.stringify({"actual_native_world":true,"world_startup_count":startup_count,"actual_startup_duration_ms":startup_duration_ms,"original_world_restored_between_lanes":all_restored,"no_clock_resume_or_save":true,"actual_optional_A125_lawn":terrain_binding,"elapsed_ms":Time.get_ticks_msec()-combined_start_ms,"requested_damp_bed":OS.get_environment("ELY_COMBINED_DAMP_BED")=="1","lanes":combined_results,"actual_capture_count":rows.size()+views123.size()+int(combined_results.get("damp_bed",{}).get("capture_count",0)),"visual_acceptance_pending":true},"\t"))
  f.close()
func run_all()->void:
 combined_start_ms=Time.get_ticks_msec()
 lookdev_mode=true;set_process(false);set_physics_process(false);simulation_climate.running=false
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false);Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 # Same field of view/aspect for every pair; defaults to bounded Xvfb run.
 var width:int=1280
 if OS.has_environment("ELY_COMBINED_VISUAL_WIDTH"):width=clampi(OS.get_environment("ELY_COMBINED_VISUAL_WIDTH").to_int(),960,1920)
 get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(width,roundi(float(width)*1050./1920.))
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X if width>=1920 else Viewport.MSAA_2X
 initial_probe=probe_snapshot()
 print("COMBINED_VISUAL_STARTUP_ONCE ",startup_count," viewport=",get_window().size)
 var started:=Time.get_ticks_msec()
 print("COMBINED_VISUAL_LANE_BEGIN mango")
 var mango_ok:bool=await run_mango()
 # Even preflight/staging failure is recoverable only if physical/source
 # restore verifies. No later lane runs against a modified tree baseline.
 var restored_mango:=true
 if is_instance_valid(mango):
  if mango.ready_source and mango.enabled:restored_mango=mango.set_enabled(false)
  if not source_before.is_empty():restored_mango=restored_mango and ids()==source_before and invariant()
  mango.queue_free()
  await get_tree().process_frame
 if not restored_mango or probe_snapshot()!=initial_probe or not original_lawn():
  all_restored=false;record_failure("mango","restoration_guard",{});save_combined();get_tree().quit(6);return
 mango=null
 # The per-lane exact proof already persisted; do not retain redundant
 # canonical record/collider copies during the next native visual lane.
 source_layout.clear();source_before.clear();physical.clear()
 combined_results["mango"]={"ok":mango_ok,"capture_count":rows.size(),"elapsed_ms":Time.get_ticks_msec()-started,"restored":true,"proof_folder":"a126-private-mango-actual","failure":combined_results.get("mango",{}) if not mango_ok else {}}
 save_combined()
 print("COMBINED_VISUAL_LANE_END mango ",mango_ok)
 started=Time.get_ticks_msec()
 print("COMBINED_VISUAL_LANE_BEGIN local_ambient")
 out_a30=combined_out.path_join("a123r2-indoor-probe-ab")
 DirAccess.make_dir_recursive_absolute(out_a30)
 var probe_ok:bool=await run_probe123()
 # Re-capture restored original source probe after candidate; it is not left
 # with a candidate cubemap when optional damp-bed baseline begins.
 if indoor123 and indoor123.installed:indoor123.restore()
 indoor123=null
 var restored_probe:=probe_snapshot()==initial_probe and same_geometry123() and original_lawn()
 if not restored_probe:
  all_restored=false;record_failure("local_ambient","restoration_guard",{});save_combined();get_tree().quit(7);return
 combined_results["local_ambient"]={"ok":probe_ok,"capture_count":views123.size(),"elapsed_ms":Time.get_ticks_msec()-started,"restored":true,"proof_folder":"a123r2-indoor-probe-ab"}
 save_combined()
 print("COMBINED_VISUAL_LANE_END local_ambient ",probe_ok)
 var damp_ok:=true
 if OS.get_environment("ELY_COMBINED_DAMP_BED")=="1":
  started=Time.get_ticks_msec()
  print("COMBINED_VISUAL_LANE_BEGIN damp_bed")
  # Optional dependency only loaded when explicitly requested.
  var source:=load("res://combined_damp_bed_a126_adapter.gd") as GDScript
  if source==null:record_failure("damp_bed","missing_optional_adapter",{});damp_ok=false
  else:
   var damp:Variant=source.new()
   var s:=time_at(11,30)
   await refresh_probe123()
   var result:Dictionary=await damp.run(self,s)
   damp_ok=result.get("ok",false)
   combined_results["damp_bed"]=result
   combined_results["damp_bed"]["elapsed_ms"]=Time.get_ticks_msec()-started
   damp=null
   if not result.get("restored",false) or not same_geometry123() or probe_snapshot()!=initial_probe or not original_lawn():
    all_restored=false;record_failure("damp_bed","restoration_guard",result);save_combined();get_tree().quit(8);return
  print("COMBINED_VISUAL_LANE_END damp_bed ",damp_ok)
 else:
  combined_results["damp_bed"]={"ok":true,"skipped":true,"capture_count":0,"reason":"optional lane not requested"}
 assert(startup_count==1 and not simulation_climate.running and not is_processing() and not is_physics_processing() and home.house.facade_a55_proof()==facade and lights_a55.fixture_count==45 and original_lawn() and probe_snapshot()==initial_probe)
 save_combined()
 if mango_ok and probe_ok and damp_ok:
  print("COMBINED_VISUAL_NATIVE_AB_COMPLETE ",rows.size()+views123.size()+int(combined_results.damp_bed.capture_count))
  get_tree().quit(0)
 else:
  print("COMBINED_VISUAL_NATIVE_AB_PARTIAL_FAILURE ",JSON.stringify(combined_results))
  get_tree().quit(9)
func time_at(hour:int,minute:int)->Dictionary:
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":hour,"minute":minute,"second":0}))
 var state:Dictionary=simulation_climate.clock.state()
 state.elapsed_game_ms=int((t-float(state.start_local_unix))*1000.);state.fractional_game_ms=0.;state.paused=true
 assert(simulation_climate.clock.restore(state))
 simulation_climate._sync();simulation_climate.running=false
 climate_director.apply_sample()
 var s:Dictionary=simulation_climate.sample()
 geometry.update_weather_appearance(s);apply_a55_sample(s)
 assert(absf(simulation_climate.precise_local_unix()-t)<.001)
 return s
func ids()->Array:
 var result:Array=[]
 for t:TreeA26 in home.dynamic_trees:
  result.append([t.near_model.get_instance_id(),t.mid_model.get_instance_id(),t.shade_model.get_instance_id(),t.far_model.get_instance_id()])
 return result
func current_physics()->Array:
 var result:Array=[]
 for t:TreeA26 in home.dynamic_trees:result.append(mango.receipt(t))
 return result
func non_target_ids_equal()->bool:
 var src:=ids()
 for i in home.dynamic_trees.size():
  if home.dynamic_trees[i].species!="island_tree_01" and src[i]!=source_before[i]:return false
 return true
func invariant()->bool:
 return current_physics()==physical and non_target_ids_equal() and trees86.tree_records==source_layout and trees86.tree_records.size()==canonical_count and forest_a54.count==belt_count and lights_a55.fixture_count==45 and home.house.facade_a55_proof()==facade and tree_light_a122.proof().actual_material_slots==44
func view_clear(t:TreeA26,cam:Camera3D)->bool:
 # Verify actual player-eye line of sight to the crown and trunk, and real
 # screen bounds. No invisible world geometry or fake camera.
 var viewport_rect:=get_viewport().get_visible_rect()
 var target:Vector3=t.global_position+Vector3.UP*t.height*.45
 for p:Vector3 in [t.global_position+Vector3.UP*.10,t.global_position+Vector3.UP*t.height*.99,target]:
  if cam.is_position_behind(p) or not viewport_rect.grow(-18.).has_point(cam.unproject_position(p)):return false
 var exclude:Array[RID]=[]
 if player is CollisionObject3D:exclude.append(player.get_rid())
 var space:=get_world_3d().direct_space_state
 for p:Vector3 in [t.global_position+Vector3.UP*1.05,target]:
  var q:=PhysicsRayQueryParameters3D.create(cam.global_position,p)
  q.exclude=exclude
  var hit:=space.intersect_ray(q)
  if hit.is_empty():continue
  var n:Node=hit.collider
  var owner_ok:bool=false
  while is_instance_valid(n):
   if n==t:owner_ok=true;break
   n=n.get_parent()
  if not owner_ok:return false
 return true
func refresh_stage()->void:
 lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true);trees86.refresh(true)
func choose_point(t:TreeA26,points:Array,expected_lod:int)->Dictionary:
 var target:=t.global_position+Vector3.UP*t.height*.46
 for p:Vector2 in points:
  await staged_view(p,target)
  var cam:=get_viewport().get_camera_3d()
  var d:=cam.global_position.distance_to(t.global_position+Vector3.UP*t.height*.28)
  t.update_state(d,true)
  if t.state==expected_lod and view_clear(t,cam):
   refresh_stage()
   return {"ok":true,"p":p,"aim":target,"camera":cam.global_transform,"distance":d,"lod":t.state}
 return {"ok":false,"lod":expected_lod}
func restore_view(v:Dictionary,t:TreeA26)->bool:
 await staged_view(v.p,v.aim)
 refresh_stage()
 var cam:=get_viewport().get_camera_3d()
 var d:=cam.global_position.distance_to(t.global_position+Vector3.UP*t.height*.28)
 t.update_state(d,true)
 return cam.global_transform.is_equal_approx(v.camera) and t.state==v.lod and view_clear(t,cam)
func shot(out:String,id:String,t:TreeA26,s:Dictionary)->void:
 for i in range(5):await RenderingServer.frame_post_draw
 var ms:Array[float]=[];var prev:=Time.get_ticks_usec()
 for i in range(6):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();ms.append(float(now-prev)/1000.);prev=now
 ms.sort()
 var cam:=get_viewport().get_camera_3d()
 var im:=get_viewport().get_texture().get_image();assert(im.save_png(out.path_join(id+".png"))==OK)
 var f:=mango.far_node(t)
 var shader:=f.card.material_override as ShaderMaterial
 var day_weight:=float(shader.get_shader_parameter("baked_day_weight"))
 var measured_target:=cam.unproject_position(t.global_position+Vector3.UP*t.height*.45)
 assert(shader.shader.resource_path.ends_with("forest_standard_card_a122.gdshader") and shader.get_shader_parameter("canopy")==f.material.albedo_texture)
 if id.contains("night"):assert(day_weight<=.00001 and tree_light_a122.proof().latest.night_emission_zero)
 else:assert(day_weight>=.999)
 var p:Dictionary=tree_light_a122.proof()
 var screen:=cam.unproject_position(t.global_position+Vector3.UP*.1)
 rows.append({"id":id,"actual_width":im.get_width(),"actual_height":im.get_height(),"camera":str(cam.global_transform),"root":str(t.global_position),"target_pixel":str(measured_target),"trunk_base_pixel":str(screen),"tree_lod":t.state,"tree_triangles":t.tri_counts.duplicate(),"far_texture":f.material.albedo_texture.resource_path,"far_shader":shader.shader.resource_path,"baked_day_weight":day_weight,"weather_radiance_ratio":shader.get_shader_parameter("weather_radiance_ratio"),"cloud_pct":s.cloud_cover_pct,"solar_wm2":s.solar_wm2,"local_unix":simulation_climate.precise_local_unix(),"a122_latest":p.latest,"viewport_scale":get_viewport().scaling_3d_scale,"msaa":get_viewport().msaa_3d,"frame_median_ms":(ms[2]+ms[3])*.5,"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
 print("A126_ACTUAL_PRIVATE_TREE_VIEW ",id," lod=",t.state," dayweight=",day_weight)
func pair(out:String,label:String,t:TreeA26,v:Dictionary,s:Dictionary)->bool:
 if not await restore_view(v,t):return false
 var cam:=get_viewport().get_camera_3d();var pose:=cam.global_transform
 var before_light:Dictionary=tree_light_a122.proof().latest.duplicate(true)
 assert(mango.set_enabled(false) and invariant())
 await shot(out,"before-"+label,t,s)
 assert(mango.set_enabled(true) and invariant())
 await shot(out,"after-"+label,t,s)
 assert(cam.global_transform.is_equal_approx(pose) and t.state==v.lod and tree_light_a122.proof().latest==before_light)
 assert(mango.set_enabled(false) and ids()==source_before and invariant())
 return true
func material_receipt123()->Dictionary:
 var d:Dictionary={}
 for name in home.house.mats:
  d[name]=home.house.mats[name].get_instance_id()
 return d
func source_geometry_receipt123()->Dictionary:
 var h:Node3D=home.house
 var mesh_records:Dictionary={}
 var shapes:Dictionary={}
 var doors:Dictionary={}
 # Actual structure and all furniture geometry/colliders unchanged; camera
 # LOD visibility is deliberately not a physical identity criterion.
 for n:MeshInstance3D in h.find_children("*","MeshInstance3D",true,false):
  if n.mesh:
   mesh_records[str(n.get_instance_id())]=[n.mesh.get_instance_id(),str(n.global_transform)]
 for c:CollisionShape3D in h.find_children("*","CollisionShape3D",true,false):
  if c.shape:
   shapes[str(c.get_instance_id())]=[c.shape.get_instance_id(),str(c.global_transform),c.disabled]
 for key in home.house.doors:
  var door:EstateDoor=home.house.doors[key]
  doors[key]=[door.get_instance_id(),str(door.global_transform),door.opened,door.moving]
 return {"mesh_records":mesh_records,"collider_records":shapes,"doors":doors,"materials":material_receipt123(),"facade":home.house.facade_a55_proof()}
func same_geometry123()->bool:
 return source_geometry_receipt123()==geometry123
func seek123(day:int,hour:int,minute:int)->Dictionary:
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":day,"hour":hour,"minute":minute,"second":0}))
 var state:Dictionary=simulation_climate.clock.state();state.elapsed_game_ms=int((t-float(state.start_local_unix))*1000.);state.fractional_game_ms=0.;state.paused=true
 assert(simulation_climate.clock.restore(state));simulation_climate._sync();simulation_climate.running=false
 climate_director.apply_sample();var s:Dictionary=simulation_climate.sample()
 geometry.update_weather_appearance(s);apply_a55_sample(s)
 if indoor123 and indoor123.installed:indoor123.apply(s,geometry.world_environment)
 assert(absf(simulation_climate.precise_local_unix()-t)<.001)
 return s
func light_state123()->Dictionary:
 var entries:Array=[]
 for e in lights_a55.entries:
  var l:Light3D=e.light;entries.append({"id":l.get_instance_id(),"transform":l.global_transform,"color":l.light_color,"energy":l.light_energy,"visible":l.visible,"shadow":l.shadow_enabled})
 return {"fixture_count":lights_a55.fixture_count,"entries":entries,"ambient_energy":geometry.world_environment.ambient_light_energy,"ambient_color":geometry.world_environment.ambient_light_color,"primary_energy":geometry.sun.light_energy,"primary_dir":geometry.sun.global_basis.z,"material_ids":material_receipt123(),"facade":home.house.facade_a55_proof()}
func place123(site:String)->void:
 if site=="courtyard":
  await staged_view(Vector2(125.3,47.4),geometry.v(123.3,42.4,1.76))
 else:
  # Previously validated A100R5.1 actual entry-closed eye position/target.
  var h:HouseA15Builder=home.house
  player.global_position=h.to_global(h.at(3.35,8.35,h.floor_y+.030));player.velocity=Vector3.ZERO
  await aim_a30(h.to_global(h.at(1.72,4.83,1.10)))
 geometry.foliage.update_near(true);lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true);trees86.refresh(true)
 if pose123.has(site):assert(get_viewport().get_camera_3d().global_transform.is_equal_approx(pose123[site]),"actual matched camera")
 else:pose123[site]=get_viewport().get_camera_3d().global_transform
func refresh_probe123()->void:
 # UPDATE_ONCE, do not leave costly UPDATE_ALWAYS. Official documented
 # movement invalidates probe once; both A/B recaptured in same weather.
 var tf:=probe_a55.global_transform;probe_a55.global_position+=Vector3(.0005,0.,0.);probe_a55.global_transform=tf
 for i in range(14):await RenderingServer.frame_post_draw
func capture123(id:String,site:String,s:Dictionary,candidate:bool)->void:
 await refresh_probe123()
 assert(same_geometry123(),"A123 R2 exact physical and architectural source parity")
 var light:=light_state123()
 if candidate:assert(light==before123[id],"actual A55 local source/geometry/ambient/light/material parity")
 else:before123[id]=light
 var intervals:Array[float]=[];var prev:=Time.get_ticks_usec()
 for i in range(8):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();intervals.append(float(now-prev)/1000.);prev=now
 intervals.sort()
 var file:=("after-" if candidate else "before-")+id+".png";var im:=get_viewport().get_texture().get_image();assert(im.save_png(out_a30.path_join(file))==OK)
 assert(im.get_width()>0 and im.get_height()>0)
 views123.append({"file":file,"actual_size":[im.get_width(),im.get_height()],"actual_render_scale":get_viewport().scaling_3d_scale,"actual_msaa":get_viewport().msaa_3d,"candidate":candidate,"site":site,"camera":str(get_viewport().get_camera_3d().global_transform),"calendar":simulation_climate.clock.calendar_label(),"actual_cloud":s.cloud_cover_pct,"actual_ghi":s.solar_wm2,"daylight":s.daylight,"global_ambient":geometry.world_environment.ambient_light_energy,"fixture_count":lights_a55.fixture_count,"window_lights":lights_a55.metrics().groups.daylight,"median_interval_ms":(intervals[3]+intervals[4])*.5,"local_probe":indoor123.latest if candidate else {},"probe_size":str(probe_a55.size),"probe_interior":probe_a55.interior,"probe_ambient_mode":probe_a55.ambient_mode})
 print("A123_ACTUAL_INDOOR_PROBE_VIEW ",file)
func run_mango()->bool:
 var day:=time_at(11,30)
 assert(day.cloud_cover_pct<=20. and day.solar_wm2>700.)
 mango=MangoA126.new();add_child(mango)
 var setup:=mango.setup(self,true)
 if not setup.ok:
  record_failure("mango","source_preflight",setup);return false
 physical=current_physics();source_before=ids();source_layout=trees86.tree_records.duplicate(true);canonical_count=source_layout.size();belt_count=forest_a54.count
 var focus:TreeA26=mango.roots[0].tree
 # Actual source01 #1 (118.7,53) root, inspect from physical valid game
 # approach points. At most 4 attempts per view. Never hide buildings.
 var near_points:Array=[Vector2(125.3,47.4),Vector2(118.7,45.),Vector2(111.,53.),Vector2(122.7,59.2)]
 var far_points:Array=[Vector2(118.7,75.),Vector2(97.,53.),Vector2(132.,71.),Vector2(118.7,28.)]
 var near:=await choose_point(focus,near_points,0)
 var far:=await choose_point(focus,far_points,2)
 if not near.ok or not far.ok:
  record_failure("mango","unobstructed_staging",{"near":near,"far":far});return false
 var out:=combined_out.path_join("a126-private-mango-actual")
 DirAccess.make_dir_recursive_absolute(out)
 if not await pair(out,"clear-near",focus,near,day):record_failure("mango","clear_near",{});return false
 if not await pair(out,"clear-far",focus,far,day):record_failure("mango","clear_far",{});return false
 var night:=time_at(21,0)
 if not await pair(out,"night-far",focus,far,night):record_failure("mango","night_far",{});return false
 assert(invariant() and ids()==source_before and rows.size()==6 and not is_processing() and not is_physics_processing() and not simulation_climate.running)
 var proof:Dictionary={"actual_native_world":true,"source_only_opt_in":true,"source_uid":"4b186052228d43d8b3fbb63213677de8","license":"CC BY 4.0","real_camera_and_clock":true,"selected_root":str(focus.global_position),"near_distance":near.distance,"far_distance":far.distance,"exact_root_colliders_and_original_A122_materials":physical,"original_world_restored":true,"canonical_tree_records_unchanged":canonical_count,"forest_belt_unchanged":belt_count,"facade_unchanged":facade,"lawn_a125r2_actual_optional":terrain_binding,"source_receipt":setup,"views":rows,"visual_acceptance_pending":true}
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify(proof,"\t"));f.close()
 print("A126_ACTUAL_PRIVATE_MANGO_AB_DONE ",rows.size());return true
func run_probe123()->bool:
 geometry123=source_geometry_receipt123()
 assert(geometry123.mesh_records.size()>0 and geometry123.collider_records.size()>0 and geometry123.doors.size()==12)
 var door:EstateDoor=home.house.doors["front-entry"];assert(not door.opened and not door.moving)
 await place123("interior")
 for e in [["clear",25,11,30],["overcast",10,11,30],["night",25,21,0]]:
  var s:=seek123(e[1],e[2],e[3]);await capture123(e[0],"interior",s,false)
 await place123("courtyard");var s:=seek123(25,11,30);await capture123("courtyard-clear","courtyard",s,false)
 # Same exact actual source probe is changed; no extra probe or new lighting.
 indoor123=LocalProbe.new();actual_room123=indoor123.install(probe_a55,home)
 assert(actual_room123.actual_material_paths.plaster.ends_with("clean-plaster.jpg") and actual_room123.actual_material_paths.wood.ends_with("diffuse.jpg"))
 s=seek123(25,11,30);await capture123("courtyard-clear","courtyard",s,true)
 await place123("interior")
 for e in [["clear",25,11,30],["overcast",10,11,30],["night",25,21,0]]:
  s=seek123(e[1],e[2],e[3]);await capture123(e[0],"interior",s,true)
 indoor123.restore();assert(home.house.facade_a55_proof()==facade123 and lights_a55.fixture_count==45 and same_geometry123() and not is_processing() and not simulation_climate.running)
 var final_terrain:Dictionary={}
 for property in get_property_list():
  if property.name=="lawn_pbr_proof_a125r2":final_terrain=get("lawn_pbr_proof_a125r2")
 assert(final_terrain==optional_lawn123)
 var f:=FileAccess.open(out_a30.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_full_native_world":true,"actual_source_room_measurements":actual_room123,"actual_geometry_mesh_count":geometry123.mesh_records.size(),"actual_geometry_collider_count":geometry123.collider_records.size(),"door_count":geometry123.doors.size(),"same_exact_geometry_collision_and_door_ids":true,"A125R2_optional_unchanged":optional_lawn123,"source_fixture_count_and_materials_unchanged":true,"same_weather_and_actual_pose":true,"views":views123,"no_save_or_clock_resume":true,"visual_acceptance_pending":true},"\t"));f.close()
 if views123.size()!=8:return false
 print("A123R2_ACTUAL_FULL_INTERIOR_PROBE_CAPTURE_PASS ",views123.size());return true
