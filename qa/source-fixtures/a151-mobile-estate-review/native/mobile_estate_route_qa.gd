extends "res://a136_default_farmlife_qa.gd"
## Actual Mobile/Vulkan whole-estate QA only. Default project/menu/game scripts
## unchanged; opt-in grass-only baseline keeps original terrain, no Terrain3D.
const WetReplay=preload("res://wet_history_replay_a151r4.gd")
const NightGate=preload("res://night_owner_gate.gd")
const SOURCE_SHA="f4e3780f22b81b6ebdc594d93af21d516f31a2150539bb278f26611297ddbcc7"
const REF_SHA="f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d"
const SKY_SHA="771c6c27e8ffa1ad23941ab65e3ee38adfe1e62a923925490ae89f6b59561481"
const ORIG_SKY_SHA="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f"
const TILE=Rect2(-92.,-109.,38.,50.)
const PROTECTED=Rect2(-88.,-107.,31.,31.5)
const ROAD=Rect2(-65.,-65.,5.,6.)
var src:Dictionary
var sky_ref:Dictionary
var out:String
var probe_events:Array=[]
var phase:String="menu"
var save_sha:String=""
var live_collision_semantic:=PackedStringArray()
var live_terrain:Dictionary={}
func sha(raw:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(raw);return h.finish().hex_encode()
func write_proof()->void:
 report["probe_events"]=probe_events;report["views"]=rows
 var f:=FileAccess.open(out.path_join("mobile-estate-proof.json"),FileAccess.WRITE)
 assert(f);f.store_string(JSON.stringify(report,"\t"));f.close()
func memory()->Dictionary:
 return {"static_bytes":OS.get_static_memory_usage(),"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),"video_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"objects":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
func renderer_gate()->Dictionary:
 var method:=RenderingServer.get_current_rendering_method();var driver:=RenderingServer.get_current_rendering_driver_name();var rd:=RenderingServer.get_rendering_device()
 assert(DisplayServer.get_name()!="headless" and method=="mobile" and driver=="vulkan" and rd!=null and not ClassDB.class_exists("Terrain3D"))
 var adapter:=RenderingServer.get_video_adapter_name();assert("llvmpipe" in adapter.to_lower() or "lavapipe" in adapter.to_lower())
 return {"actual_native":true,"method":method,"driver":driver,"adapter":adapter,"api":RenderingServer.get_video_adapter_api_version(),"physical_android":false,"software_wall_timing_not_gpu":true,"max_sampled_images_per_stage":rd.limit_get(RenderingDevice.LIMIT_MAX_TEXTURES_PER_SHADER_STAGE)}
func probe_added(n:Node)->void:
 if n is ReflectionProbe:
  var p:ReflectionProbe=n
  var row:Dictionary={"phase":phase,"owner":p.get_instance_id(),"name":str(p.name),"received_on_tree_add_before_postdraw":memory(),"native_frames":[]}
  probe_events.append(row);call_deferred("observe_probe_frames",p.get_instance_id(),row)
func observe_probe_frames(id:int,row:Dictionary)->void:
 for f in range(1,17):
  await RenderingServer.frame_post_draw
  if not is_instance_id_valid(id):return
  if f in [1,8,16]:row.native_frames.append({"frame":f,"memory":memory()})
 row["complete"]=true
func all_probes(w:Node)->Dictionary:
 var a:Array=[];var eligible:=0;var camera:=get_viewport().get_camera_3d()
 for n in w.find_children("*","ReflectionProbe",true,false):
  var p:ReflectionProbe=n
  if p.is_visible_in_tree():eligible+=1
  a.append({"path":str(p.get_path()),"owner":p.get_instance_id(),"position":str(p.global_position),"size":str(p.size),"transform":str(p.global_transform),"visible_in_tree":p.is_visible_in_tree(),"camera_center_frustum":camera.is_position_in_frustum(p.global_position),"update_mode":p.update_mode,"reflection_mask":p.reflection_mask,"cull_mask":p.cull_mask,"enable_shadows":p.enable_shadows})
 return {"total_world":a.size(),"simultaneous_visible_in_tree_upper_bound":eligible,"actual_gpu_atlas_occupancy_exposed":false,"root_total":get_tree().root.find_children("*","ReflectionProbe",true,false).size(),"atlas_size_effective":int(ProjectSettings.get_setting_with_override("rendering/reflections/reflection_atlas/reflection_size")),"atlas_count_effective":int(ProjectSettings.get_setting_with_override("rendering/reflections/reflection_atlas/reflection_count")),"roughness_layers_effective":int(ProjectSettings.get_setting_with_override("rendering/reflections/sky_reflections/roughness_layers")),"owners":a}
func tile_of(w:Node)->MeshInstance3D:
 var tile:=w.geometry.get_node_or_null("Rev07_M1_CourtyardRelief") as MeshInstance3D
 assert(tile and tile.mesh is PlaneMesh and tile.is_visible_in_tree())
 assert(not is_instance_valid(w.terrain_a151) and not w.terrain_proof_a151.get("applied",false))
 var plane:=tile.mesh as PlaneMesh
 assert(plane.size==Vector2(38.,50.) and plane.subdivide_width==95 and plane.subdivide_depth==125 and tile.global_position.is_equal_approx(Vector3(-73.,.04,-84.)))
 return tile
func qualifiers(code:String)->Dictionary:
 var rx:=RegEx.new();assert(rx.compile("uniform\\s+sampler2D\\s+(\\w+)\\s*:\\s*([^;]+);")==OK)
 var q:Dictionary={}
 for m in rx.search_all(code):
  var a:=m.get_string(2).replace(" ","").split(",");a.sort();q[m.get_string(1)]=",".join(a)
 return q
func source27(w:Node)->Dictionary:
 var tile:=tile_of(w);var mat:=tile.get_active_material(0) as ShaderMaterial
 assert(mat and mat.shader.code.sha256_text()==SOURCE_SHA)
 var q:=qualifiers(mat.shader.code);assert(q.size()==27)
 var rows2:Array=[];var total:=0
 for row in src.material_receipt.textures:
  var t:=mat.get_shader_parameter(row.name) as Texture2D;assert(t and q[row.name]==row.qualifiers)
  var im:=t.get_image();assert(im and not im.is_empty())
  var receipt:Dictionary={"name":row.name,"qualifiers":q[row.name],"image":{"path":t.resource_path,"size":str(im.get_size()),"format":im.get_format(),"mips":im.get_mipmap_count(),"bytes":im.get_data_size(),"sha256":sha(im.get_data())}}
  assert(mismatch(receipt,row,"source27/"+row.name).is_empty(),"source27 mismatch "+str(row.name));rows2.append(receipt);total+=im.get_data_size()
 assert(rows2.size()==27 and total==44670680)
 return {"tile_node_id":tile.get_instance_id(),"material_id":mat.get_instance_id(),"mesh_id":tile.mesh.get_instance_id(),"shader":SOURCE_SHA,"rows":rows2,"source_image_bytes_sum_not_GPU_allocation":total,"source_visible":tile.is_visible_in_tree(),"tile_transform":str(tile.global_transform),"tile_layer":tile.layers,"tile_shadow":tile.cast_shadow}
func collision_receipt(w:Node)->Dictionary:
 var owners:Array=[];var semantic:=PackedStringArray()
 for n in w.geometry.find_children("*","CollisionShape3D",true,false):
  var c:=n as CollisionShape3D;var p:=c.get_parent() as StaticBody3D
  if not p:continue
  assert(c.shape)
  var shape:Shape3D=c.shape;var shape_data:Variant=null
  if shape is BoxShape3D:shape_data=str(shape.size)
  elif shape is SphereShape3D:shape_data=shape.radius
  elif shape is CapsuleShape3D or shape is CylinderShape3D:shape_data=[shape.radius,shape.height]
  elif shape is ConcavePolygonShape3D:shape_data=sha(var_to_bytes(shape.get_faces()))
  elif shape is ConvexPolygonShape3D:shape_data=sha(var_to_bytes(shape.points))
  else:shape_data=shape.get_class()
  owners.append([str(c.get_path()),str(c.global_transform),c.disabled,shape.get_instance_id(),p.collision_layer,p.collision_mask])
  semantic.append(JSON.stringify([str(c.global_transform),c.disabled,shape.get_class(),shape_data,p.collision_layer,p.collision_mask]))
 assert(owners.size()==1003);semantic.sort()
 return {"count":owners.size(),"owner_sha256":JSON.stringify(owners).sha256_text(),"semantic":semantic,"semantic_sha256":JSON.stringify(semantic).sha256_text()}
func sky_texture(t:Texture2D)->Dictionary:
 var im:=t.get_image();assert(im and not im.is_empty())
 var r:Dictionary={"path":t.resource_path,"raw_source_sha256":FileAccess.get_sha256(t.resource_path),"width":im.get_width(),"height":im.get_height(),"format":im.get_format(),"mips":im.get_mipmap_count(),"encoded_sha256":sha(im.get_data())}
 if im.is_compressed():im=im.duplicate() as Image;assert(im.decompress()==OK)
 r["decoded_sha256"]=sha(im.get_data());return r
## Environment C++ storage is float32 (Godot 4.8 6b1d9928d environment.h
## 103,117-118,191,220-222), while JSON parses rounded decimal into float64.
## Require exact binary32 identity, never epsilon or environment mutation.
func sky_environment_bits(actual:Dictionary,expected:Dictionary)->Dictionary:
 var fields:=["tonemap_exposure","tonemap_white","adjustment_brightness","adjustment_contrast","adjustment_saturation","background_energy_multiplier","fog_sky_affect"]
 assert(actual.size()==fields.size()+1 and expected.size()==fields.size()+1)
 assert(typeof(actual.get("tonemap_mode"))==TYPE_INT and typeof(expected.get("tonemap_mode")) in [TYPE_INT,TYPE_FLOAT] and float(actual.tonemap_mode)==float(expected.tonemap_mode))
 var bits:Dictionary={"tonemap_mode":actual.tonemap_mode}
 for k in fields:
  assert(actual.has(k) and expected.has(k) and typeof(actual[k])==TYPE_FLOAT and typeof(expected[k]) in [TYPE_INT,TYPE_FLOAT])
  assert(is_finite(float(actual[k])) and is_finite(float(expected[k])))
  var a:=PackedFloat32Array([float(actual[k])]).to_byte_array().hex_encode()
  var b:=PackedFloat32Array([float(expected[k])]).to_byte_array().hex_encode()
  assert(a==b,"actual calibrated sky binary32 mismatch "+k+": "+a+" != "+b)
  bits[k]=a
 return bits
func sky_gate(w:Node,all_textures:bool)->Dictionary:
 var env:Environment=w.geometry.world_environment;var mat:ShaderMaterial=w.climate_director.sky_shader;var cel:Variant=w.climate_director.get("celestial_binding110")
 assert(cel and cel.photo_enabled and env.sky.sky_material==mat and cel.sky_mat==mat)
 assert(mat.shader.resource_path=="res://climate_sky_a121r2_photo_candidate.gdshader" and mat.shader.code.sha256_text()==SKY_SHA)
 assert(FileAccess.get_sha256("res://sky_rd_analytic.gdshaderinc")=="e9ea9f3a9297c7a0f606a54b7c58bf0b82c1e0cae0c1062e5c60a9467e63f9f6")
 var actual:Dictionary={"tonemap_mode":env.tonemap_mode,"tonemap_exposure":env.tonemap_exposure,"tonemap_white":env.tonemap_white,"adjustment_brightness":env.adjustment_brightness,"adjustment_contrast":env.adjustment_contrast,"adjustment_saturation":env.adjustment_saturation,"background_energy_multiplier":env.background_energy_multiplier,"fog_sky_affect":env.fog_sky_affect}
 var env_bits:=sky_environment_bits(actual,sky_ref.environment)
 assert(env.adjustment_enabled==sky_ref.source_BCS_enabled and env.glow_enabled==sky_ref.source_glow_enabled and get_viewport().use_hdr_2d==sky_ref.viewport_use_hdr_2d and get_viewport().transparent_bg==sky_ref.viewport_transparent_bg)
 var textures:Dictionary={}
 if all_textures:
  for k in sky_ref.source_texture_receipts:
   var t:=mat.get_shader_parameter(k) as Texture2D;assert(t)
   textures[k]=sky_texture(t);assert(mismatch(textures[k],sky_ref.source_texture_receipts[k],"sky texture/"+str(k)).is_empty())
 return {"actual_owner":mat.get_instance_id(),"photo_enabled":true,"source_shader":ORIG_SKY_SHA,"actual_shader":SKY_SHA,"environment":actual,"environment_binary32_le":env_bits,"texture_receipts":textures,"display_only_adapter":true,"source_IBL_branch_untouched":true}
func grass_lock(w:Node)->Dictionary:
 a125_gate(w)
 assert(w.source_ready8 and w.source_ready12 and w.simulation_fault.is_empty() and not w.use_a56_facade())
 assert(w.grass_proof_a150.applied and not w.grass_proof_a150.r5_terrain and w.grass_a150.mode==2 and w.grass_a150.rows.size()==4)
 var g:Dictionary=w.grass_a150.proof()
 for r in g.rows:assert(r.same_material_owner and r.candidate_active and r.triangle_budget==9240 and r.original_triangles==9240)
 return {"mode":w.grass_a150.mode,"fixed_receipt":w.grass_a150.fixed_receipt(),"owner_proof":g,"original_A145_locked_appearance":true,"shader_unchanged":true}
func source_world(w:Node,tag:String)->Dictionary:
 var c:=collision_receipt(w);var t:=source27(w);var sky:=sky_gate(w,true);var g:=grass_lock(w)
 var fac:Dictionary=w.home.house.facade_a55_proof();assert(fac.all_wall_surfaces_exact_material and fac.solid_wall_meshes==108 and fac.white_gable_panels==4 and w.lights_a55.fixture_count==45 and w.lights_a55.entries.size()==75)
 var probe:=all_probes(w);assert(probe.total_world>=1 and probe.atlas_size_effective==256 and probe.roughness_layers_effective==8)
 var actual_probe:ReflectionProbe=w.probe_a55;assert(actual_probe and actual_probe.is_visible_in_tree() and actual_probe.update_mode==ReflectionProbe.UPDATE_ONCE)
 assert((actual_probe.reflection_mask & int(t.tile_layer))!=0)
 if tag=="new":live_collision_semantic=c.semantic
 else:assert(c.semantic==live_collision_semantic,"canonical collision semantic state changed between worlds")
 return {"world_id":w.get_instance_id(),"terrain":t,"sky":sky,"grass":g,"facade":fac,"fixtures":w.lights_a55.fixture_count,"light_sources":w.lights_a55.entries.size(),"collisions":c,"probes":probe,"memory":memory(),"original_terrain_no_extension":true}
func canonical_live(w:Node)->Dictionary:
 var state:Dictionary=w.shared_runtime.state();var clock:Dictionary=w.simulation_climate.clock.state()
 assert(state.get("version")==5 and state.has("director") and int(state.director.last_game_ms)==int(clock.elapsed_game_ms))
 var inv:Dictionary=w.shared_runtime.tool_inventory_state();assert(inv.version==2)
 return {"clock":clock,"state":state,"inventory":inv,"goods_sha256":JSON.stringify(state.director.goods).sha256_text(),"state_sha256":JSON.stringify(state).sha256_text(),"player":str(w.player.global_transform)}
func light_state(w:Node)->Dictionary:
 var sun:DirectionalLight3D=w.geometry.sun;var env:Environment=w.geometry.world_environment
 var light:Array=[];var shadows:=0
 for e in w.lights_a55.entries:
  var l:Light3D=e.light
  if l.shadow_enabled and l.is_visible_in_tree() and l.light_energy>0.:shadows+=1
  light.append({"path":str(l.get_path()),"group":e.group,"type":l.get_class(),"energy":l.light_energy,"visible":l.is_visible_in_tree(),"shadow":l.shadow_enabled,"cull_mask":l.light_cull_mask})
 return {"primary_direction":str(sun.global_basis.z),"primary_energy":sun.light_energy,"primary_shadow_enabled":sun.shadow_enabled,"primary_shadow_distance":sun.directional_shadow_max_distance,"ambient_energy":env.ambient_light_energy,"ambient_color":env.ambient_light_color.to_html(),"fixture_count":w.lights_a55.fixture_count,"source_count":light.size(),"active_shadow_count":shadows,"actual_source_light_rows":light}
func capture(w:Node,tag:String,settle:int=16)->void:
 var wall:Array=[];var last:=Time.get_ticks_usec()
 assert(settle>=16 and settle<=64)
 for i in range(settle):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec()
  if i>=settle-4:wall.append(float(now-last)/1000.)
  last=now
 var vp:=w.get_viewport() as Viewport;var im:=vp.get_texture().get_image();assert(im and im.get_size()==Vector2i(1280,700))
 assert(im.save_png(out.path_join(tag+".png"))==OK)
 wall.sort()
 rows.append({"id":tag,"png_sha256":FileAccess.get_sha256(out.path_join(tag+".png")),"size":[im.get_width(),im.get_height()],"camera":str(vp.get_camera_3d().global_transform),"viewport_scale":vp.scaling_3d_scale,"msaa":vp.msaa_3d,"wall_frame_samples_ms":wall,"wall_median_ms":(wall[1]+wall[2])*.5,"timing_software_capped_not_hardware_fps":true,"memory":memory(),"clock":w.simulation_climate.clock.state(),"historical_visual_only":phase=="visual","tree_light":w.tree_light_a122.proof(),"source_sky_shader":SKY_SHA,"actual_lighting":light_state(w)})
 print("A151_MOBILE_ESTATE_NATIVE_VIEW ",tag);write_proof()
func refresh(w:Node)->void:
 w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
func camera_at(w:Node,at:Vector2,target:Vector3)->void:
 await w.staged_view(at,target);refresh(w);await get_tree().physics_frame
func history_sample(w:Node,stamp:int,index:int,cloud:float)->Dictionary:
 var st:Dictionary=w.simulation_climate.clock.state()
 st.elapsed_game_ms=int((float(stamp)-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
 assert(w.simulation_climate.clock.restore(st));w.simulation_climate._sync()
 var s:Dictionary=w.simulation_climate.sample()
 assert(int(s.seed)==149217 and int(s.source_index)==index and absf(float(s.cloud_cover_pct)-cloud)<.001)
 w.climate_director.apply_sample();w.geometry.update_weather_appearance(s);w.apply_a55_sample(s)
 sky_gate(w,false)
 assert(w.lookdev_mode and not w.simulation_climate.running and FileAccess.get_sha256(SAVE)==save_sha)
 return s
func geometric_roi(cam:Camera3D)->void:
 var size:=Vector2i(1280,700);var logical:=cam.get_viewport().get_visible_rect();var im:=Image.create(size.x,size.y,false,Image.FORMAT_RGB8);var exterior:=0;var road_count:=0
 assert(absf(logical.size.x/logical.size.y-float(size.x)/float(size.y))<.002)
 for y in range(size.y):
  for x in range(size.x):
   var uv:=logical.position+Vector2((x+.5)/float(size.x),(y+.5)/float(size.y))*logical.size
   var ro:=cam.project_ray_origin(uv);var rd:=cam.project_ray_normal(uv)
   if rd.y>=-.00001:continue
   var dist:float=(.04-ro.y)/rd.y
   if dist<=0.:continue
   var p:=ro+rd*dist;var q:=Vector2(p.x,p.z)
   if TILE.has_point(q) and not PROTECTED.has_point(q):
    var road:bool=ROAD.has_point(q);im.set_pixel(x,y,Color(1.,1. if road else 0.,0.));exterior+=1
    if road:road_count+=1
 assert(exterior>10000 and road_count>100 and im.save_png(out.path_join("terrain-exterior-geometric-roi.png"))==OK)
 report["terrain_exterior_geometric_roi"]={"physical_size":[size.x,size.y],"logical_rect":str(logical),"exterior_pixels":exterior,"road_pixels":road_count,"protected_A57_excluded":true}
func probe_refresh(w:Node)->void:
 for n in w.find_children("*","ReflectionProbe",true,false):
  var p:ReflectionProbe=n;p.reflection_mask=p.reflection_mask
func terrain_owner_witness(w:Node)->void:
 await camera_at(w,Vector2(138.5,64.5),Vector3(-72.,.04,-72.))
 var cam:=get_viewport().get_camera_3d();cam.global_position=Vector3(-61.5,2.6,-60.5);cam.look_at(Vector3(-72.,.04,-72.),Vector3.UP);refresh(w);await get_tree().physics_frame
 var tile:=tile_of(w);var old:=tile.material_override;assert(old==tile.get_active_material(0))
 var before:=source27(w);var collision:=collision_receipt(w);var pose:=cam.global_transform;var probes:=all_probes(w)
 geometric_roi(cam)
 var settle:=maxi(16,int(probes.total_world)*10+2);assert(settle<=64)
 await capture(w,"terrain-exterior-normal-probe",settle)
 probe_refresh(w);await capture(w,"terrain-exterior-source",settle)
 var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.)
 tile.material_override=marker;probe_refresh(w);await capture(w,"terrain-exterior-id",settle)
 tile.hide();probe_refresh(w);await capture(w,"terrain-exterior-background",settle)
 tile.material_override=old;tile.show();probe_refresh(w);await capture(w,"terrain-exterior-restored-source",settle)
 assert(source27(w)==before and collision_receipt(w)==collision and cam.global_transform==pose and all_probes(w)==probes)
 report["terrain_owner_native_witness"]={"source_material_exact_restored":true,"collision_owners_exact_restored":true,"real_probe_masks_unchanged":true,"full_R3_isolated_raster_equality_not_claimed_for_dynamic_world":true}
func actual_micro(w:Node,value:float)->Dictionary:
 var m:Variant=w.micro60;assert(m.can_process() and m.is_processing() and is_equal_approx(float(m.base_mat.get_shader_parameter("surface_wetness")),value))
 var last:float=m.timer;var wraps:=0;var rows2:Array=[];var start:=Time.get_ticks_usec()
 for i in range(90):
  await get_tree().process_frame
  var timer:float=m.timer;var dt:float=m.get_process_delta_time();var near:float=m.near_mat.get_shader_parameter("surface_wetness");var mid:float=m.medium_mat.get_shader_parameter("surface_wetness")
  if timer<last or (timer==0. and last+dt>=.18):wraps+=1
  rows2.append({"prev":last,"timer":timer,"delta":dt,"near":near,"mid":mid})
  if wraps>0 and is_equal_approx(near,value) and is_equal_approx(mid,value):return {"process_timer_wraps":wraps,"target":value,"frames":rows2}
  last=timer;assert(Time.get_ticks_usec()-start<30000000)
 assert(false,"real A59 propagation not observed");return {}
func night_views(w:Node,tag:String,stamp:int,index:int,cloud:float)->void:
 history_sample(w,stamp,index,cloud)
 var witnesses:Array=[];var far_count:=0
 for site in NightGate.actual_sites(w):
  await camera_at(w,site.at,site.target)
  if site.has("world_base"):
   w.player.global_position=site.world_base;w.player.velocity=Vector3.ZERO
   await w.aim_a30(site.target);refresh(w);await get_tree().physics_frame
  var proof:Dictionary=NightGate.capture(w,tag)
  assert(proof.ok and proof.physical_rays.kitchen.physical_clear_and_blocked_ray_pass,str(proof.get("failures",[])))
  far_count+=proof.actual_a122.far_owner_frustum.geometric_witnesses.size()
  await capture(w,tag+"-"+str(site.id))
  witnesses.append({"id":rows[-1].id,"owner_proof":proof})
 if far_count==0:
  await camera_at(w,Vector2(125.3,47.4),w.geometry.v(123.3,42.4,1.76))
  var p:Dictionary=NightGate.capture(w,tag);assert(p.ok and p.physical_rays.kitchen.physical_clear_and_blocked_ray_pass)
  far_count+=p.actual_a122.far_owner_frustum.geometric_witnesses.size()
  await capture(w,tag+"-far-foliage");witnesses.append({"id":rows[-1].id,"owner_proof":p})
 assert(far_count>0,"no actual far-foliage candidate in native camera frustum")
 report[tag]={"views":witnesses,"far_geometry_witness_count":far_count,"native_visual_pixel_review_required":true}
func visuals(w:Node)->void:
 phase="visual";w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.set_physics_process(false)
 w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 w.player.set_pov(false);w.player.set_control(false);get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(1280,700)
 # Same unscaled native visual capture as prior A150 review; no shader/mesh quality downgrade.
 get_viewport().scaling_3d_scale=1.
 var s:=history_sample(w,1811244600,29771,13.5);assert(float(s.rain_mm_per_hr)==0.)
 report["vegetation_priority"]={"historical_clear_stamp":1811244600,"source_index":29771,"cloud_cover_pct":13.5,"rain_mm_per_hr":0.,"matched_clear_views":["clear-courtyard","clear-grass-2m","clear-grass-6m"],"actual_views_written_before_remaining_route":false,"visual_acceptance_not_claimed":true}
 await camera_at(w,Vector2(125.3,47.4),w.geometry.v(123.3,42.4,1.76));await capture(w,"clear-courtyard")
 # Exact prior A150 actual grass framing (2 m and 6 m), same accepted source.
 var target:=Vector3(-75.25,.116868,-77.75)
 var cam:=get_viewport().get_camera_3d()
 for distance in [2,6]:
  cam.global_position=target+Vector3(sqrt(float(distance*distance)-2.25),1.5,0.)
  cam.look_at(target,Vector3.UP);refresh(w);await get_tree().physics_frame
  await capture(w,"clear-grass-%dm"%distance)
 report["vegetation_priority"]["actual_views_written_before_remaining_route"]=true;write_proof()
 await terrain_owner_witness(w)
 await camera_at(w,Vector2(343.,88.),w.geometry.v(350.,88.,1.5));await capture(w,"clear-farm-road")
 var sites:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/world/animal-sites.json"));assert(sites is Array)
 var cow:Dictionary={}
 for e in sites:
  if e.type=="cow":cow=e;break
 assert(not cow.is_empty())
 var plan:=Vector2(float(cow.x),float(cow.z));await camera_at(w,plan+Vector2(3.2,2.4),w.geometry.v(plan.x,plan.y,.78));await capture(w,"clear-livestock-yard")
 await night_views(w,"moon-down",1811278800,29781,98.)
 await night_views(w,"moon-up",1815861600,31054,8.)
 s=history_sample(w,1809183600,29199,94.);assert(is_equal_approx(float(s.rain_mm_per_hr),1.5))
 var wet:float=(tile_of(w).get_active_material(0) as ShaderMaterial).get_shader_parameter("wetness");assert(is_equal_approx(wet,.393469340287367))
 await camera_at(w,Vector2(125.3,47.4),w.geometry.v(123.3,42.4,1.76));await capture(w,"rain-instantaneous-courtyard")
 var live_moisture:Dictionary=w.moisture.state()
 var fine:Dictionary=WetReplay.replay(w.simulation_climate.history,1809183600.,w.simulation_climate.seed_value,1.,12)
 var coarse:Dictionary=WetReplay.replay(w.simulation_climate.history,1809183600.,w.simulation_climate.seed_value,60.,12)
 assert(fine.ok and coarse.ok and w.moisture.state()==live_moisture and is_equal_approx(float(fine.receipt.rain_mm_exact_integral),10.3))
 assert(absf(fine.witness.saturation-coarse.witness.saturation)<.005 and absf(fine.witness.ponding-coarse.witness.ponding)<.01)
 w.home.apply_wet(fine.witness,get_viewport().get_camera_3d())
 report["wet_history"]={"fine":fine.receipt,"coarse":coarse.receipt,"source_wetness":wet,"live_moisture_unchanged":w.moisture.state()==live_moisture,"micro":await actual_micro(w,fine.witness.saturation),"actual_pool_count":w.home.puddles.size()}
 assert(w.home.puddles.size()==4 and w.home.puddles.all(func(n):return n.visible) and w.home.reflection.active and w.moisture.state()==live_moisture)
 await capture(w,"rain-historical-courtyard")
 report["final_visual_source"]=source_world(w,"continue-visual")
 assert(report.final_visual_source.collisions.owner_sha256==report.continue_source.collisions.owner_sha256 and report.final_visual_source.terrain==report.continue_source.terrain)
 for k in ["sites_sha256","mask_sha256","height_grid_sha256"]:assert(report.final_visual_source.grass.fixed_receipt[k]==report.continue_source.grass.fixed_receipt[k] and report.new_source.grass.fixed_receipt[k]==report.continue_source.grass.fixed_receipt[k])
 assert(FileAccess.get_sha256(SAVE)==save_sha and not w.simulation_climate.running)
 report["visual_never_saved_or_resumed"]=true
func run()->void:
 out=OS.get_environment("ELY_A151_MOBILE_ESTATE_OUT");assert(not out.is_empty());DirAccess.make_dir_recursive_absolute(out)
 assert(ProjectSettings.get_setting("application/run/main_scene")==MENU and not FileAccess.file_exists(SAVE))
 assert("--a150-grass-only" in OS.get_cmdline_user_args() and not "--a151-grass-r5" in OS.get_cmdline_user_args() and not "--a150-grass-r5" in OS.get_cmdline_user_args())
 assert(FileAccess.get_sha256("res://mobile-terrain-source.json")==REF_SHA)
 src=JSON.parse_string(FileAccess.get_file_as_string("res://mobile-terrain-source.json"))
 assert(FileAccess.get_sha256("res://mobile-sky-accepted.json")=="619780f553e1eb1b9950276f4bdd863947bfab9e238aa67aa8dbfdacb3262410")
 sky_ref=JSON.parse_string(FileAccess.get_file_as_string("res://mobile-sky-accepted.json"))
 report={"scope":"actual native whole-estate Mobile renderer review, no production/physical Android/photoreal claim","renderer":renderer_gate(),"initial_menu_memory":memory(),"new_continue_before_any_visual_staging":true}
 get_tree().node_added.connect(probe_added)
 var menu:=await wait_scene(MENU);assert(is_instance_valid(menu) and menu.continue_game.disabled)
 phase="new";await click(menu.new_game);var w:=await wait_scene(WORLD);assert(is_instance_valid(w) and not GameState.resume_requested)
 await frames(4);await a128_actual_road_gate(w);report["new_source"]=source_world(w,"new");report["new_live"]=canonical_live(w)
 var pos:Vector3=w.player.global_position;assert(w.player.control_enabled)
 await key(KEY_W);var moved:float=w.player.global_position.distance_to(pos);var motion_key:String="W"
 if moved<=.05:
  pos=w.player.global_position;await key(KEY_S);moved=w.player.global_position.distance_to(pos);motion_key="S"
 assert(moved>.05,"actual native player movement not observed")
 report["actual_live_input"]={"distance_m":moved,"key":motion_key,"control_enabled":w.player.control_enabled}
 await capture(w,"new-live-gameplay")
 var pre_save:Dictionary=canonical_live(w);assert(int(pre_save.clock.elapsed_game_ms)>int(report.new_live.clock.elapsed_game_ms))
 await key(KEY_ESCAPE);assert(w.pause_ui.visible)
 var b:Button
 for n in w.pause_ui.find_children("*","Button",true,false):
  if n.text=="Save & Main Menu":b=n;break
 assert(b);await click(b);menu=await wait_scene(MENU);assert(is_instance_valid(menu) and not menu.continue_game.disabled)
 var saved:Dictionary=GameState.read_json(SAVE);assert(saved.version==2 and saved.farm_runtime_s4.version==5 and saved.inventory.version==2)
 save_sha=FileAccess.get_sha256(SAVE);assert(not save_sha.is_empty())
 report["save"]={"sha256":save_sha,"version":saved.version,"farm_version":saved.farm_runtime_s4.version,"inventory_version":saved.inventory.version,"menu_memory":memory(),"visual_clock_never_staged":true};write_proof()
 phase="continue";await click(menu.continue_game);w=await wait_scene(WORLD);assert(is_instance_valid(w) and GameState.resume_requested)
 await frames(4);await a128_actual_road_gate(w);report["continue_source"]=source_world(w,"continue");report["continue_live"]=canonical_live(w)
 assert(mismatch(report.continue_live.state.director.goods,saved.farm_runtime_s4.director.goods,"live goods after Continue").is_empty())
 assert(mismatch(report.continue_live.inventory,saved.inventory,"live inventory after Continue").is_empty())
 assert(report.new_source.terrain.rows==report.continue_source.terrain.rows and report.new_source.sky.texture_receipts==report.continue_source.sky.texture_receipts)
 assert(report.new_source.facade==report.continue_source.facade and report.continue_source.world_id!=report.new_source.world_id and report.continue_source.terrain.tile_node_id!=report.new_source.terrain.tile_node_id)
 report["normal_menu_new_save_continue"]=true;report["canonical_goods_inventory_exact"]=true
 await capture(w,"continue-live-gameplay");write_proof()
 await visuals(w)
 report["ok"]=true;write_proof()
 print("A151_MOBILE_ESTATE_ACTUAL_ROUTE_CAPTURED");get_tree().quit(0)
