extends "res://a136_default_farmlife_qa.gd"
## Actual normal-New vegetation light baseline only. No Save/Menu/Continue,
## no movement, no wet replay or material/quality changes; exact stage source.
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
var live_collision_semantic:=PackedStringArray()
var native_start_ms:int=0
var actual_weather:Dictionary={}
var archived_match:Dictionary={}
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
 else:assert(c.semantic==live_collision_semantic,"canonical collision semantic state changed within same world")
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
 var gl_sun:Dictionary={"directional_shadow_max_distance":sun.directional_shadow_max_distance,"global_transform":str(sun.global_transform),"light_angular_distance":sun.light_angular_distance,"light_color":str(sun.light_color),"light_energy":sun.light_energy,"light_specular":sun.light_specular,"shadow_enabled":sun.shadow_enabled}
 var gl_env:Dictionary={"adjustment_brightness":env.adjustment_brightness,"adjustment_contrast":env.adjustment_contrast,"adjustment_enabled":env.adjustment_enabled,"adjustment_saturation":env.adjustment_saturation,"ambient_light_color":str(env.ambient_light_color),"ambient_light_energy":env.ambient_light_energy,"ambient_light_sky_contribution":env.ambient_light_sky_contribution,"ambient_light_source":env.ambient_light_source,"fog_density":env.fog_density,"fog_enabled":env.fog_enabled,"fog_light_color":str(env.fog_light_color),"reflected_light_source":env.reflected_light_source,"ssao_enabled":env.ssao_enabled,"ssil_enabled":env.ssil_enabled,"tonemap_exposure":env.tonemap_exposure,"tonemap_mode":env.tonemap_mode,"tonemap_white":env.tonemap_white,"volumetric_fog_density":env.volumetric_fog_density,"volumetric_fog_enabled":env.volumetric_fog_enabled}
 return {"archived_source_sun":gl_sun,"archived_source_environment":gl_env,"primary_direction":str(sun.global_basis.z),"primary_energy":sun.light_energy,"primary_shadow_enabled":sun.shadow_enabled,"primary_shadow_distance":sun.directional_shadow_max_distance,"ambient_energy":env.ambient_light_energy,"ambient_color":env.ambient_light_color.to_html(),"fixture_count":w.lights_a55.fixture_count,"source_count":light.size(),"active_shadow_count":shadows,"actual_source_light_rows":light}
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
 assert(w.lookdev_mode and not w.simulation_climate.running and not FileAccess.file_exists(SAVE))
 actual_weather={"stamp":stamp,"seed":int(s.seed),"source_index":int(s.source_index),"cloud_cover_pct":float(s.cloud_cover_pct),"rain_mm_per_hr":float(s.rain_mm_per_hr),"source_sample":s.duplicate(true)}
 return s
# Exact source-native float properties use binary32, same validated sky gate.
# Nonfloat fields are exact; no tolerance or retuning of the archived light.
func compare_gl_native_fields(actual:Dictionary,reference:Dictionary)->Array:
 var faults:Array=[]
 if actual.size()!=reference.size():faults.append("field count")
 for k in reference:
  if not actual.has(k):faults.append("missing/"+str(k));continue
  var a:Variant=actual[k];var b:Variant=reference[k]
  if typeof(a)==TYPE_FLOAT:
   if not typeof(b) in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(a)) or not is_finite(float(b)) or PackedFloat32Array([float(a)]).to_byte_array()!=PackedFloat32Array([float(b)]).to_byte_array():faults.append(str(k))
  elif typeof(a)==TYPE_INT:
   if not typeof(b) in [TYPE_FLOAT,TYPE_INT] or float(a)!=float(b):faults.append(str(k))
  elif typeof(a)!=typeof(b) or a!=b:faults.append(str(k))
 return faults
func archived_state_match(row:Dictionary)->Dictionary:
 if not archived_match.views.has(row.id):return {"matched_reference":false,"not_comparator":true}
 var ref:Dictionary=archived_match.views[row.id]
 var faults:Array=[]
 for k in ["camera","size","fov","msaa"]:
  if not mismatch(row[k],ref[k],str(k)).is_empty():faults.append(str(k))
 if row.viewport_scale!=float(ref.scale):faults.append("scale")
 if not mismatch(row.clock,ref.clock,"clock").is_empty():faults.append("clock")
 var s:Dictionary=row.actual_weather.source_sample
 for k in ref.weather:
  if not s.has(k) or not mismatch(s[k],ref.weather[k],"weather/"+str(k)).is_empty():faults.append("weather/"+str(k))
 var sun_faults:=compare_gl_native_fields(row.actual_lighting.archived_source_sun,ref.sun)
 var environment_faults:=compare_gl_native_fields(row.actual_lighting.archived_source_environment,ref.environment)
 faults.append_array(sun_faults);faults.append_array(environment_faults)
 return {"matched_reference":faults.is_empty(),"faults":faults,"gl_png_sha256":ref.png_sha256,"gl_id":ref.gl_id,"source_camera_time_light_only":true,"prior_gl_terrain_active":true,"current_mobile_original_terrain":true,"pure_renderer_attribution_claimed":false}
# Read-only actual source identity witness. No owner masks, texture GPU
# readbacks, source material changes, or extra frames.
func vegetation_material_signature(m:Material,expected:Dictionary)->Dictionary:
 var d:Dictionary={}
 if not is_instance_valid(m):return d
 for k in expected:
  if k=="class":d[k]=m.get_class()
  elif k=="resource":d[k]=m.resource_path
  elif k.ends_with("_texture"):
   var t:Variant=m.get(k);d[k]=t.resource_path if t is Texture2D else ""
  else:
   var v:Variant=m.get(k)
   d[k]=v if typeof(v) in [TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_NIL] else str(v)
 return d
func vegetation_far_signature(m:Material)->Dictionary:
 if not is_instance_valid(m):return {}
 var d:Dictionary={"class":m.get_class(),"resource":m.resource_path,"shader":"","code_sha256":"","textures":{}}
 if m is ShaderMaterial and m.shader:
  d.shader=m.shader.resource_path;d.code_sha256=m.shader.code.sha256_text()
  for u in m.shader.get_shader_uniform_list():
   var t:Variant=m.get_shader_parameter(u.name)
   if t is Texture2D:d.textures[u.name]=t.resource_path
 elif m is StandardMaterial3D:
  for k in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture"]:
   var t:Variant=m.get(k)
   if t is Texture2D:d.textures[k]=t.resource_path
 return d
func vegetation_identity(w:Node)->Dictionary:
 var expected:Dictionary=archived_match.vegetation_identity_reference
 var cal:Array=[];var cal_faults:Array=[];var tree:Array=[];var tree_faults:Array=[];var far:Array=[]
 var garden:Variant=w.garden113r2
 var cal_selection:String=""
 if is_instance_valid(garden):
  cal_selection=str(garden.verified_proof.get("source_selection_sha256",""))
  var holder:Variant=garden.source_placement
  if is_instance_valid(holder):
   for b in expected.calathea_batches:
    var n:=holder.get_node_or_null(b.name) as MultiMeshInstance3D
    if not n or not n.multimesh or not n.multimesh.mesh:
     cal_faults.append("missing/"+str(b.name));continue
    if n.multimesh.mesh.get_surface_count()!=1:cal_faults.append(str(b.name)+"/surface count")
    var mat:Material=n.material_override if n.material_override else n.multimesh.mesh.surface_get_material(0)
    var actual:Dictionary={"name":str(n.name),"count":n.multimesh.instance_count,"buffer_sha256":n.multimesh.buffer.to_byte_array().hex_encode().sha256_text(),"cast_shadow":n.cast_shadow,"layers":n.layers,"transform":str(n.global_transform),"visible":n.is_visible_in_tree(),"material":vegetation_material_signature(mat,b.material)}
    cal.append(actual)
    for k in ["name","count","buffer_sha256","cast_shadow","layers","transform","visible"]:
     if not mismatch(actual[k],b[k],str(k)).is_empty():cal_faults.append(str(b.name)+"/"+str(k))
    for fault in compare_gl_native_fields(actual.material,b.material):cal_faults.append(str(b.name)+"/"+str(fault))
 if cal_selection!=expected.calathea_selection_sha256:cal_faults.append("selection_sha256")
 if cal.size()!=2:cal_faults.append("batch count")
 # Exact logical owner #6, not the imported child's authored mesh offset.
 # The prior pinned source root and yaw gate are distinct from the archived
 # child global transform (which must itself match exactly).
 var pin:Dictionary=expected.island02_6m_logical_owner
 var root_expected:=Vector3(float(pin.root[0]),float(pin.root[1]),float(pin.root[2]))
 var root_count:=0;var tree_scene:String="";var tree_mode:String="";var logical:Dictionary={}
 if w.home.dynamic_trees.size()<=int(pin.index):
  tree_faults.append("missing logical owner index6")
 else:
  var t:Node3D=w.home.dynamic_trees[int(pin.index)] as Node3D
  if not is_instance_valid(t):
   tree_faults.append("invalid logical owner index6")
  else:
   root_count=1
   var yaw_delta:=absf(wrapf(t.rotation.y-float(pin.yaw),-PI,PI))
   logical={"index":int(pin.index),"root":[t.global_position.x,t.global_position.y,t.global_position.z],"root_string":str(t.global_position),"species":str(t.get("species")),"height":float(t.get("height")),"yaw":t.rotation.y,"wrapped_yaw_delta":yaw_delta,"high":bool(t.get("high"))}
   if t.global_position!=root_expected:tree_faults.append("logical root exact Vector3")
   if logical.species!=pin.species or logical.height!=float(pin.height) or logical.high!=pin.high:tree_faults.append("logical source species/height/quality")
   if yaw_delta>=.0001:tree_faults.append("logical source yaw (prior exact owner gate)")
   var active:Array=[]
   for model in [t.get("near_model"),t.get("mid_model"),t.get("far_model")]:
    if is_instance_valid(model) and model.is_visible_in_tree():active.append(model)
   if active.size()!=1:
    tree_faults.append("active_lod_count")
   else:
    var model:Node3D=active[0]
    tree_scene=model.scene_file_path
    tree_mode="near" if model==t.get("near_model") else ("mid" if model==t.get("mid_model") else "far")
    if tree_scene!=expected.island02_6m_source_scene or tree_mode!="near":tree_faults.append("actual source scene/LOD")
    for mesh_node in model.find_children("*","MeshInstance3D",true,false):
     var n:=mesh_node as MeshInstance3D
     if not n.is_visible_in_tree() or not n.mesh or n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
     for i in range(n.mesh.get_surface_count()):
      if i>=expected.island02_6m_slots.size():tree_faults.append("unexpected surface");continue
      var b:Dictionary=expected.island02_6m_slots[i]
      var actual:Dictionary={"scene":tree_scene,"surface":i,"transform":str(n.global_transform),"child_mesh_origin":str(n.global_position),"cast_shadow":n.cast_shadow,"layers":n.layers,"visible":n.is_visible_in_tree(),"material":vegetation_material_signature(n.get_active_material(i),b.material)}
      tree.append(actual)
      if actual.child_mesh_origin!=expected.island02_6m_child_mesh_origin_string:tree_faults.append(str(i)+"/archived child mesh origin")
      for k in ["scene","surface","transform","cast_shadow","layers","visible"]:
       if not mismatch(actual[k],b[k],str(k)).is_empty():tree_faults.append(str(i)+"/"+str(k))
      for fault in compare_gl_native_fields(actual.material,b.material):tree_faults.append(str(i)+"/"+str(fault))
 if root_count!=1 or tree.size()!=3:tree_faults.append("root/slot count")
 for e in w.tree_light_a122.shaders:far.append(vegetation_far_signature(e.material))
 for e in w.tree_light_a122.standard:far.append(vegetation_far_signature(e.material))
 var far_actual:=PackedStringArray();var far_expected:=PackedStringArray()
 for x in far:far_actual.append(JSON.stringify(x))
 for x in expected.far_registry:far_expected.append(JSON.stringify(x))
 far_actual.sort();far_expected.sort()
 return {"calathea":{"selection_sha256":cal_selection,"batches":cal,"faults":cal_faults,"static_source_identity_match":cal_faults.is_empty()},"island02_6m":{"logical_owner":logical,"active_scene":tree_scene,"active_lod":tree_mode,"root_count":root_count,"slots":tree,"faults":tree_faults,"static_source_identity_match":tree_faults.is_empty()},"far_registry":{"source_count":far.size(),"materials":far,"static_source_identity_match":far_actual==far_expected,"actual_screen_pixel_owner_mask":false},"static_source_paths_not_GPU_texture_readbacks":true,"pure_renderer_attribution_claimed":false}
func capture_vegetation(w:Node,tag:String,settle:int,preview:bool=false)->void:
 var vp:=w.get_viewport() as Viewport
 var cam:=vp.get_camera_3d()
 assert(cam and cam.fov==72. and vp.scaling_3d_scale==1. and vp.msaa_3d==Viewport.MSAA_DISABLED and not FileAccess.file_exists(SAVE))
 assert((preview and settle==1) or (not preview and settle==16))
 var pose:=cam.global_transform
 var wall:Array=[];var begin:=Time.get_ticks_msec();var last:=Time.get_ticks_usec()
 for i in range(settle):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec()
  wall.append(float(now-last)/1000.);last=now
 var im:=vp.get_texture().get_image();assert(im and im.get_size()==Vector2i(1280,700))
 assert(im.save_png(out.path_join(tag+".png"))==OK)
 assert(cam.global_transform==pose,"camera changed across native matched capture; raw PNG retained")
 var elapsed:=Time.get_ticks_msec()-begin
 rows.append({"id":tag,"png_sha256":FileAccess.get_sha256(out.path_join(tag+".png")),"size":[im.get_width(),im.get_height()],"camera":str(cam.global_transform),"camera_origin":[cam.global_position.x,cam.global_position.y,cam.global_position.z],"fov":cam.fov,"viewport_scale":vp.scaling_3d_scale,"msaa":vp.msaa_3d,"settle_frames":settle,"first_postdraw_not_stable_comparator":preview,"wall_frame_samples_ms":wall,"capture_wall_ms":elapsed,"native_elapsed_wall_ms":Time.get_ticks_msec()-native_start_ms,"timing_software_not_gpu_ms":true,"clock":w.simulation_climate.clock.state(),"historical_visual_only":true,"actual_weather":actual_weather.duplicate(true),"tree_light":w.tree_light_a122.proof(),"source_sky_shader":SKY_SHA,"actual_lighting":light_state(w)})
 rows[-1]["archived_match"]=archived_state_match(rows[-1])
 print("A151_VEG_NATIVE_VIEW ",tag," ms=",elapsed);write_proof()
 if tag in ["clear-grass-6m","overcast-grass-6m"]:
  rows[-1]["vegetation_identity"]=vegetation_identity(w);write_proof()
func exact_grass_pose(w:Node,distance:int)->void:
 var target:=Vector3(-75.25,.116868,-77.75)
 var cam:=get_viewport().get_camera_3d()
 cam.global_position=target+Vector3(sqrt(float(distance*distance)-2.25),1.5,0.)
 cam.look_at(target,Vector3.UP);refresh(w);await get_tree().physics_frame
 assert(cam.fov==72. and cam.global_position.distance_to(target+Vector3(sqrt(float(distance*distance)-2.25),1.5,0.))<.00001)
func vegetation_views(w:Node)->bool:
 phase="visual";w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.set_physics_process(false)
 w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 w.player.set_pov(false);w.player.set_control(false);get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(1280,700)
 get_viewport().scaling_3d_scale=1.
 var s:=history_sample(w,1811244600,29771,13.5);assert(float(s.rain_mm_per_hr)==0.)
 # Exact prior A150 source directly sets first-person camera, no player move.
 await exact_grass_pose(w,6)
 await capture_vegetation(w,"clear-grass-6m-first-postdraw",1,true)
 await capture_vegetation(w,"clear-grass-6m",16)
 var pose:=get_viewport().get_camera_3d().global_transform
 s=history_sample(w,1809183600,29199,94.);assert(float(s.rain_mm_per_hr)==1.5)
 refresh(w);await get_tree().physics_frame
 assert(get_viewport().get_camera_3d().global_transform==pose)
 await capture_vegetation(w,"overcast-grass-6m",16)
 assert(rows[1].camera==rows[2].camera)
 report["matched_priority_pair_captured"]=true;write_proof()
 # Only gate after both priority raw files and source receipts are on disk.
 # This makes a failed identity comparison explicit without another long watchdog.
 var compare_ok:bool=rows[1].archived_match.matched_reference and rows[2].archived_match.matched_reference
 for i in [1,2]:
  for k in ["calathea","island02_6m","far_registry"]:
   if not rows[i].vegetation_identity[k].static_source_identity_match:compare_ok=false
 report["vegetation_pair_comparable_static_source_only"]=compare_ok;write_proof()
 if not compare_ok:
  report["hold_reason"]="actual archived matched camera/time/light or static vegetation identity differs; both raw priority frames retained; no renderer attribution"
  write_proof();push_error(report.hold_reason);return false
 # Same historical clear source again, no weather replay/tuning, then the
 # remaining small vegetation references. These do not replace the first pair.
 s=history_sample(w,1811244600,29771,13.5);assert(float(s.rain_mm_per_hr)==0.)
 await exact_grass_pose(w,2)
 await capture_vegetation(w,"clear-grass-2m",16)
 if not rows[-1].archived_match.matched_reference:
  report["hold_reason"]="archived 2m camera/time/light differs; raw retained";write_proof();push_error(report.hold_reason);return false
 await camera_at(w,Vector2(125.3,47.4),w.geometry.v(123.3,42.4,1.76))
 await capture_vegetation(w,"clear-courtyard",16)
 report["final_visual_source"]=source_world(w,"same-world-visual")
 assert(report.final_visual_source.world_id==report.new_source.world_id and report.final_visual_source.terrain==report.new_source.terrain and report.final_visual_source.collisions.owner_sha256==report.new_source.collisions.owner_sha256)
 assert(report.final_visual_source.facade==report.new_source.facade and report.final_visual_source.sky.texture_receipts==report.new_source.sky.texture_receipts and report.final_visual_source.sky.environment_binary32_le==report.new_source.sky.environment_binary32_le)
 for k in ["sites_sha256","mask_sha256","height_grid_sha256"]:assert(report.final_visual_source.grass.fixed_receipt[k]==report.new_source.grass.fixed_receipt[k])
 assert(not FileAccess.file_exists(SAVE) and not w.simulation_climate.running)
 report["no_save_continue_or_weather_replay"]=true;return true
func run()->void:
 native_start_ms=Time.get_ticks_msec()
 out=OS.get_environment("ELY_A151_MOBILE_ESTATE_OUT");assert(not out.is_empty());DirAccess.make_dir_recursive_absolute(out)
 assert(ProjectSettings.get_setting("application/run/main_scene")==MENU and not FileAccess.file_exists(SAVE))
 assert("--a150-grass-only" in OS.get_cmdline_user_args() and not "--a151-grass-r5" in OS.get_cmdline_user_args() and not "--a150-grass-r5" in OS.get_cmdline_user_args())
 assert(FileAccess.get_sha256("res://mobile-terrain-source.json")==REF_SHA)
 src=JSON.parse_string(FileAccess.get_file_as_string("res://mobile-terrain-source.json"))
 assert(FileAccess.get_sha256("res://mobile-sky-accepted.json")=="619780f553e1eb1b9950276f4bdd863947bfab9e238aa67aa8dbfdacb3262410")
 sky_ref=JSON.parse_string(FileAccess.get_file_as_string("res://mobile-sky-accepted.json"))
 assert(FileAccess.get_sha256("res://vegetation-gl-reference.json")=="9a436e5f8c1b6bde7bd0a148ac2d0319aa74dae77944f3397fe647771168e491")
 archived_match=JSON.parse_string(FileAccess.get_file_as_string("res://vegetation-gl-reference.json"))
 report={"scope":"actual normal-New same-world vegetation native visual baseline; no save/continue/gameplay/physical Android/photoreal claim","renderer":renderer_gate(),"initial_menu_memory":memory(),"normal_new_confirmed":false,"matched_priority_pair_captured":false,"hardware_fps_claimed":false,"source_changed":false,"archived_gl_reference_sha256":FileAccess.get_sha256("res://vegetation-gl-reference.json")}
 get_tree().node_added.connect(probe_added)
 var menu:=await wait_scene(MENU);assert(is_instance_valid(menu) and menu.continue_game.disabled)
 phase="new";await click(menu.new_game);var w:=await wait_scene(WORLD);assert(is_instance_valid(w) and not GameState.resume_requested)
 await frames(4);await a128_actual_road_gate(w);report["new_source"]=source_world(w,"new")
 var live:Dictionary=canonical_live(w);assert(not live.clock.paused and w.player.control_enabled and not FileAccess.file_exists(SAVE))
 report["normal_new_confirmed"]=true;report["new_live_clock"]=live.clock;report["new_source_wall_ms"]=Time.get_ticks_msec()-native_start_ms;write_proof()
 var visual_ok:bool=await vegetation_views(w)
 if not visual_ok:get_tree().quit(2);return
 report["native_total_wall_ms"]=Time.get_ticks_msec()-native_start_ms;report["ok"]=true;write_proof()
 print("A151_VEG_ACTUAL_NATIVE_BASELINE_CAPTURED");get_tree().quit(0)
