extends RefCounted
## Read-only actual native GL world/material inventory. No render, no scene,
## texture, material, owner or light mutation. Caller serializes returned data.
## Tree/plant detailed rule findings first; other categories are inventory only.
const SCHEMA="world_material_rules_v1"
const WORLD="world_light_v1"
const BASE_KEYS=["albedo_color","roughness","metallic","metallic_specular","normal_enabled","normal_scale","roughness_texture_channel","metallic_texture_channel","ao_enabled","ao_texture_channel","ao_light_affect","backlight_enabled","backlight","emission_enabled","emission","emission_energy_multiplier","shading_mode","transparency","alpha_scissor_threshold","alpha_antialiasing_mode","alpha_antialiasing_edge","cull_mode","uv1_scale","uv1_offset","uv1_triplanar","texture_filter","texture_repeat","disable_fog","disable_receive_shadows","disable_ambient_light"]
const TEXTURE_KEYS=["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture","emission_texture","backlight_texture","heightmap_texture"]
const ENV_KEYS=["background_mode","background_energy_multiplier","ambient_light_source","ambient_light_color","ambient_light_energy","ambient_light_sky_contribution","reflected_light_source","tonemap_mode","tonemap_exposure","tonemap_white","adjustment_enabled","adjustment_brightness","adjustment_contrast","adjustment_saturation","fog_enabled","fog_mode","fog_light_color","fog_light_energy","fog_density","fog_height","fog_height_density","fog_sky_affect","volumetric_fog_enabled","volumetric_fog_density","glow_enabled","ssao_enabled","ssil_enabled"]
const LIGHT_KEYS=["light_color","light_energy","light_indirect_energy","light_volumetric_fog_energy","light_specular","light_negative","light_cull_mask","shadow_enabled","shadow_bias","shadow_normal_bias","shadow_reverse_cull_face","light_angular_distance","directional_shadow_max_distance","directional_shadow_mode","omni_range","omni_attenuation","spot_range","spot_attenuation","spot_angle","spot_angle_attenuation"]
const CAMERA_ATTRIBUTES=["exposure_multiplier","auto_exposure_enabled","auto_exposure_scale","auto_exposure_min_sensitivity","auto_exposure_max_sensitivity","exposure_sensitivity","exposure_shutter_speed","exposure_aperture"]
var property_cache:Dictionary={}
var material_rows:Dictionary={}
var texture_rows:Dictionary={}
var asset_hash_rows:Dictionary={}
var source_hash_bytes:int=0
const SOURCE_HASH_BUDGET=67108864
const SOURCE_HASH_FILE_CAP=8388608
var role_nodes:Dictionary={}
var far_materials:Dictionary={}
var fixture_holders:Dictionary={}
var tree_rows:Array=[]
var findings:Array=[]
var categories:Dictionary={}
var owner_rows:Array=[]
var elapsed_start:int=0

func properties(o:Object,keys:Array)->Dictionary:
 var d:Dictionary={}
 if not is_instance_valid(o):return d
 var id:=o.get_instance_id()
 if not property_cache.has(id):
  var n:Dictionary={}
  for p in o.get_property_list():n[str(p.name)]=true
  property_cache[id]=n
 for k in keys:
  if property_cache[id].has(k):d[k]=value(o.get(k))
 return d
func property_value(o:Object,key:String,default:Variant=null)->Variant:
 if not is_instance_valid(o):return default
 var id:=o.get_instance_id()
 if not property_cache.has(id):
  var n:Dictionary={}
  for p in o.get_property_list():n[str(p.name)]=true
  property_cache[id]=n
 return o.get(key) if property_cache[id].has(key) else default
func value(v:Variant)->Variant:
 if v is Resource:return {"runtime_id":str(v.get_instance_id()),"path":v.resource_path,"class":v.get_class()}
 if v is Node:return {"runtime_id":str(v.get_instance_id()),"path":str(v.get_path()),"class":v.get_class()}
 if typeof(v) in [TYPE_NIL,TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_STRING_NAME]:return v if typeof(v)!=TYPE_STRING_NAME else str(v)
 if v is Array:
  var a:Array=[]
  for x in v:a.append(value(x))
  return a
 if v is Dictionary:
  var d:Dictionary={}
  for k in v:d[str(k)]=value(v[k])
  return d
 return str(v)
func bits(v:Variant)->String:
 return PackedFloat32Array([float(v)]).to_byte_array().hex_encode()
func float_bits(o:Object,keys:Array)->Dictionary:
 var d:Dictionary={}
 for k in keys:
  var v:Variant=property_value(o,k)
  if typeof(v)==TYPE_FLOAT:d[k]=bits(v)
 return d
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func node_id(n:Object)->String:return str(n.get_instance_id()) if is_instance_valid(n) else ""
func scene_source(n:Node)->String:
 var p:Node=n
 while is_instance_valid(p):
  if not p.scene_file_path.is_empty():return p.scene_file_path
  p=p.get_parent()
 return ""
func checked_hash(path:String,priority:bool)->Dictionary:
 if asset_hash_rows.has(path):return asset_hash_rows[path]
 var d:Dictionary={"path":path,"raw_sha256":"","status":"NO_RAW_SOURCE_PATH"}
 if path.begins_with("res://") and not "::" in path and FileAccess.file_exists(path):
  var f:=FileAccess.open(path,FileAccess.READ)
  if f:
   var size:=f.get_length();f.close();d["bytes"]=size
   if priority and size<=SOURCE_HASH_FILE_CAP and source_hash_bytes+size<=SOURCE_HASH_BUDGET:
    d["raw_sha256"]=FileAccess.get_sha256(path);source_hash_bytes+=size;d["status"]="RAW_SOURCE_HASHED"
   else:d["status"]="RAW_SOURCE_PRESENT_HASH_NOT_REQUESTED_OR_BUDGET_HELD"
 asset_hash_rows[path]=d
 return d
func import_receipt(path:String)->Dictionary:
 if not path.begins_with("res://") or "::" in path:return {"status":"NO_SEPARATE_SIDECAR"}
 var f:=path+".import"
 if not FileAccess.file_exists(f):return {"status":"NO_SIDECAR"}
 var c:=ConfigFile.new()
 if c.load(f)!=OK:return {"status":"SIDECAR_UNREADABLE"}
 var params:Dictionary={}
 for key in ["compress/mode","compress/normal_map","compress/high_quality","mipmaps/generate","mipmaps/limit","process/fix_alpha_border","process/premult_alpha","process/normal_map_invert_y","roughness/mode","roughness/src_normal","detect_3d/compress_to","compress/hdr_compression"]:
  if c.has_section_key("params",key):params[key]=value(c.get_value("params",key))
 return {"status":"STAGED_IMPORT_SIDECAR_READ","sha256":FileAccess.get_sha256(f),"params":params,"importer":c.get_value("remap","importer",""),"format":c.get_value("remap","type",""),"runtime_GPU_image_format_not_read":true}
func texture(t:Texture2D,priority:bool)->String:
 var key:=node_id(t)
 if not texture_rows.has(key):
  texture_rows[key]={"runtime_id":key,"resource_path":t.resource_path,"class":t.get_class(),"size":[t.get_width(),t.get_height()],"source":checked_hash(t.resource_path,priority),"import":import_receipt(t.resource_path),"GPU_mips_and_pixel_bytes_not_read":true}
 return key
func strip_comments(code:String)->String:
 var re:=RegEx.new();re.compile("(?s)/\\*.*?\\*/|//[^\\n]*")
 return re.sub(code,"",true)
func assignments(code:String,token:String)->Array:
 var re:=RegEx.new();re.compile("\\b"+token+"\\s*(?:[+*/-]?=)\\s*([^;]+);")
 var a:Array=[]
 for m in re.search_all(code):a.append(m.get_string(1).strip_edges().substr(0,768))
 return a
func declared_samplers(code:String)->Dictionary:
 var re:=RegEx.new();re.compile("uniform\\s+sampler(?:2D|2DArray|3D|Cube)\\s+(\\w+)\\s*(?::\\s*([^;]+))?;")
 var d:Dictionary={}
 for m in re.search_all(code):d[m.get_string(1)]=m.get_string(2).strip_edges()
 return d
func infer_texture_role(key:String)->Dictionary:
 var k:=key.to_lower()
 if "normal" in k or k=="nrm":return {"role":"normal_data_linear","confidence":"name_or_builtin_slot"}
 if "rough" in k or "metal" in k or "ao"==k or "occlusion" in k or "height" in k or "mask" in k or "opacity" in k or "orm" in k:return {"role":"scalar_data_linear","confidence":"name_or_builtin_slot"}
 if "albedo" in k or "diffuse" in k or "base_color" in k or "canopy" in k or "emiss" in k or "backlight" in k or "color" in k:return {"role":"color_srgb_source","confidence":"name_or_builtin_slot"}
 return {"role":"unknown","confidence":"not_inferred"}
func shader_data(m:ShaderMaterial,priority:bool)->Dictionary:
 if not is_instance_valid(m.shader):return {"shader_missing":true}
 var code:=strip_comments(m.shader.code)
 var re:=RegEx.new();re.compile("render_mode\\s+([^;]+);")
 var modes:Array=[]
 for hit in re.search_all(code):
  for k in hit.get_string(1).split(","):modes.append(k.strip_edges())
 var samplers:=declared_samplers(code);var uniforms:Dictionary={};var bindings:Dictionary={}
 for u in m.shader.get_shader_uniform_list():
  var k:String=u.name;var v:Variant=m.get_shader_parameter(k)
  if v is Texture2D:
   bindings[k]={"texture_key":texture(v,priority),"qualifiers":samplers.get(k,""),"role":infer_texture_role(k),"source_color_declared":"source_color" in str(samplers.get(k,""))}
  else:uniforms[k]=value(v)
 var watched:Dictionary={}
 for k in ["ALBEDO","EMISSION","NORMAL_MAP","NORMAL","ROUGHNESS","METALLIC","SPECULAR","ALPHA","ALPHA_SCISSOR_THRESHOLD","ALPHA_ANTIALIASING_EDGE","BACKLIGHT","TRANSMITTANCE_COLOR","SSS_STRENGTH"]:
  var a:=assignments(code,k)
  if not a.is_empty():watched[k]=a
 var custom_light:=RegEx.new();custom_light.compile("\\bvoid\\s+light\\s*\\(")
 return {"shader_path":m.shader.resource_path,"shader_sha256":m.shader.code.sha256_text(),"render_modes":modes,"uniforms":uniforms,"texture_bindings":bindings,"assignments":watched,"custom_light_function":custom_light.search(code)!=null,"uses_OUTPUT_IS_SRGB":"OUTPUT_IS_SRGB" in code,"manual_gamma_pow_expression":"pow(" in code,"legacy_climate_inputs":climate_inputs(code)}
func climate_inputs(code:String)->Array:
 var a:Array=[]
 for k in ["baked_day_weight","weather_radiance_ratio","legacy_day_light","climate_light","daylight","humidity","surface_wetness","wetness","wind_strength","rain_amount"]:
  if k in code:a.append(k)
 return a
func describe_material(m:Material,priority:bool)->Dictionary:
 var key:=node_id(m)
 if material_rows.has(key):return material_rows[key]
 var d:Dictionary={"runtime_id":key,"class":m.get_class(),"resource_path":m.resource_path,"resource_name":m.resource_name,"owners":0,"visible_owner_slots":0,"semantic_classes":{},"categories":{},"roles":{},"intentional_fixture_owned_slots":0,"nonfixture_slots":0,"source":checked_hash(m.resource_path,priority),"logical_source_asset":checked_hash(m.resource_path.get_slice("::",0),priority)}
 if m.has_meta("world_light_policy"):
  var meta:Variant=m.get_meta("world_light_policy")
  d["world_light_policy_metadata"]=value(meta)
  d["policy_metadata_present_not_runtime_acceptance"]=true
 else:d["policy_metadata_present_not_runtime_acceptance"]=false
 if m is BaseMaterial3D:
  d["properties"]=properties(m,BASE_KEYS)
  d["float32_native_properties"]=float_bits(m,BASE_KEYS)
  var tx:Dictionary={}
  for k in TEXTURE_KEYS:
   var v:Variant=property_value(m,k)
   if v is Texture2D:tx[k]={"texture_key":texture(v,priority),"role":infer_texture_role(k),"engine_builtin_slot_semantics":true}
  d["texture_bindings"]=tx
 elif m is ShaderMaterial:d["shader"]=shader_data(m,priority)
 material_rows[key]=d
 return d
func register_tree_roots(w:Node)->void:
 var home:Variant=property_value(w,"home")
 var trees:Variant=property_value(home,"dynamic_trees",[]) if is_instance_valid(home) else []
 if not trees is Array:return
 for i in range(trees.size()):
  var root:=trees[i] as Node3D
  if not is_instance_valid(root):continue
  var record:Dictionary={"logical_index":i,"root_id":node_id(root),"root_path":str(root.get_path()),"root_transform":str(root.global_transform),"root_scale":vec(root.global_transform.basis.get_scale()),"species":str(property_value(root,"species","unknown")),"height_m":value(property_value(root,"height")),"high":value(property_value(root,"high")),"roles":{},"collision_shape_count":root.find_children("*","CollisionShape3D",true,false).size(),"visible_main_count":0}
  for pair in [["near","near_model"],["mid","mid_model"],["far","far_model"],["shadow_proxy","shade_model"]]:
   var child:Variant=property_value(root,pair[1])
   if not is_instance_valid(child) or not child is Node3D:continue
   var role:String=pair[0];var visible:bool=child.is_visible_in_tree()
   record.roles[role]={"root_id":node_id(child),"path":str(child.get_path()),"scene_file":child.scene_file_path,"visible_in_tree":visible,"transform":str(child.global_transform),"scale":vec(child.global_transform.basis.get_scale())}
   role_nodes[node_id(child)]={"family":"courtyard_dynamic_tree","species":record.species,"logical_index":i,"lod_role":role,"logical_root_id":record.root_id,"height_m":record.height_m,"source_scene":child.scene_file_path}
   if role!="shadow_proxy" and visible:record.visible_main_count+=1
  tree_rows.append(record)
func register_far(w:Node)->Array:
 var rows:Array=[];var rig:Variant=property_value(w,"tree_light_a122")
 if not is_instance_valid(rig):return rows
 for group in ["shaders","standard"]:
  var entries:Variant=property_value(rig,group,[])
  if not entries is Array:continue
  for e in entries:
   if not e is Dictionary:continue
   var m:Variant=e.get("material")
   if not is_instance_valid(m) or not m is Material:continue
   var key:=node_id(m);var family:=str(e.get("family","unclassified"))
   var n:Variant=e.get("node")
   var row:Dictionary={"registry":group,"family":family,"material_key":key,"node_path":str(n.get_path()) if is_instance_valid(n) and n is Node else "not_exposed","material_class":m.get_class(),"resource_path":m.resource_path}
   far_materials[key]=row;rows.append(row)
   describe_material(m,true)
 return rows
func register_fixture_holders(w:Node)->Array:
 var result:Array=[];var rig:Variant=property_value(w,"lights_a55")
 if not is_instance_valid(rig):return result
 var entries:Variant=property_value(rig,"entries",[])
 if not entries is Array:return result
 for e in entries:
  if not e is Dictionary:continue
  var l:Variant=e.get("light")
  if not is_instance_valid(l) or not l is Light3D:continue
  var parent:Node=l.get_parent()
  var holder:Variant=e.get("holder",parent)
  if not is_instance_valid(holder) or not holder is Node:holder=parent
  var row:Dictionary={"group":str(e.get("group","")),"light_id":node_id(l),"light_path":str(l.get_path()),"holder_path":str(holder.get_path()),"holder_id":node_id(holder),"actual_visible":l.is_visible_in_tree(),"energy":l.light_energy,"shadow_enabled":l.shadow_enabled}
  fixture_holders[node_id(holder)]=row;result.append(row)
 return result
func ancestor_role(n:Node,lookup:Dictionary)->Dictionary:
 var p:Node=n
 while is_instance_valid(p):
  var k:=node_id(p)
  if lookup.has(k):return lookup[k]
  p=p.get_parent()
 return {}
func mesh_of(n:GeometryInstance3D)->Mesh:
 if n is MeshInstance3D:return n.mesh
 if n is MultiMeshInstance3D and is_instance_valid(n.multimesh):return n.multimesh.mesh
 return null
func active_material(n:GeometryInstance3D,mesh:Mesh,surface:int)->Material:
 if n.material_override:return n.material_override
 if n is MeshInstance3D:return n.get_active_material(surface)
 return mesh.surface_get_material(surface)
func classify_owner(n:GeometryInstance3D,source:String,role:Dictionary)->Dictionary:
 var s:=(str(n.get_path())+" "+source).to_lower()
 if not role.is_empty():return {"category":"vegetation_tree","reason":"actual dynamic-tree logical role","confidence":"actual_owner"}
 if "a112r2physicalcourtyardplants" in s:return {"category":"vegetation_plant","reason":"actual canonical A113 garden owner path","confidence":"source_hierarchy"}
 if "tree-" in s or "tree_" in s or "forest" in s or "island_tree" in s or "treecard" in s:return {"category":"vegetation_tree","reason":"source/owner path vegetation tree","confidence":"source_path_inferred"}
 if "forage" in s:return {"category":"vegetation_forage","reason":"source/owner path forage","confidence":"source_path_inferred"}
 if "crop" in s:return {"category":"vegetation_crop","reason":"source/owner path crop","confidence":"source_path_inferred"}
 if "grass" in s or "lawn" in s or "pasture" in s:return {"category":"vegetation_grass","reason":"source/owner path grass/lawn","confidence":"source_path_inferred"}
 if "plant" in s or "fern" in s or "calathea" in s or "foliage" in s or "leaf" in s or "flower" in s:return {"category":"vegetation_plant","reason":"source/owner path plant/crop","confidence":"source_path_inferred"}
 if "water" in s or "river" in s or "pond" in s or "puddle" in s:return {"category":"water","reason":"source/owner path water","confidence":"source_path_inferred"}
 if "terrain" in s or "ground" in s or "soil" in s or "road" in s or "paver" in s:return {"category":"terrain_road","reason":"source/owner path ground/road","confidence":"source_path_inferred"}
 if not ancestor_role(n,fixture_holders).is_empty():return {"category":"fixture","reason":"actual registered light-holder ancestry","confidence":"actual_owner"}
 if "avatar" in s or "player" in s or "human" in s:return {"category":"avatar_tool","reason":"source/owner path player","confidence":"source_path_inferred"}
 if "animal" in s or "livestock" in s or "cow" in s or "sheep" in s or "duck" in s or "hen" in s or "goose" in s or "turkey" in s:return {"category":"animal","reason":"source/owner path animal","confidence":"source_path_inferred"}
 if "vehicle" in s or "tractor" in s or "machinery" in s or "combine" in s or "motorcycle" in s or "sedan" in s:return {"category":"vehicle_machinery","reason":"source/owner path vehicle","confidence":"source_path_inferred"}
 if "greenhouse" in s:return {"category":"greenhouse_structure","reason":"source/owner path greenhouse","confidence":"source_path_inferred"}
 if "house" in s or "residence" in s or "estate_home" in s or "roof" in s or "courtyard" in s:return {"category":"residence_architecture","reason":"source/owner path residence","confidence":"source_path_inferred"}
 if "workshop" in s or "storage" in s or "bank" in s or "barn" in s or "warehouse" in s:return {"category":"farm_buildings_storage","reason":"source/owner path farm operation","confidence":"source_path_inferred"}
 return {"category":"unknown","reason":"source/owner category unresolved","confidence":"unknown"}
func semantic(m:Material,category:String,role:Dictionary,fixture:Dictionary)->Dictionary:
 if m.has_meta("world_light_policy"):
  var policy:Variant=m.get_meta("world_light_policy")
  if policy is Dictionary and policy.get("schema","")==WORLD and policy.get("class","") in ["foliage_v1","bark_v1"]:
   return {"id":policy["class"],"reason":"explicit common vegetation source policy metadata; actual runtime material separately inventoried","confidence":"policy_descriptor_not_acceptance"}
 var emitter:bool=false
 if m is BaseMaterial3D:
  emitter=bool(property_value(m,"emission_enabled",false)) and float(property_value(m,"emission_energy_multiplier",0.))>0. and (property_value(m,"emission",Color.BLACK)!=Color.BLACK or is_instance_valid(property_value(m,"emission_texture")))
 elif m is ShaderMaterial and is_instance_valid(m.shader):
  emitter=not assignments(strip_comments(m.shader.code),"EMISSION").is_empty()
 if not fixture.is_empty() and emitter:return {"id":"intentional_emitter_v1","reason":"actual fixture holder ancestry plus explicit emissive material; emitted energy/radiance still reviewable","confidence":"owner_relation_and_material"}
 var s:=(m.resource_name+" "+m.resource_path).to_lower()
 if category=="vegetation_tree":
  if not role.is_empty() and role.get("lod_role")=="shadow_proxy":return {"id":"foliage_v1","reason":"shadow proxy, not visible surface","confidence":"actual_role"}
  if "bark" in s or "branch" in s or "trunk" in s or (not role.get("species","").is_empty() and m.resource_name.to_lower()==str(role.species).to_lower()):return {"id":"bark_v1","reason":"tree surface resource role name","confidence":"source_path_inferred"}
  if "leaf" in s or "leaves" in s or "canopy" in s or far_materials.has(node_id(m)):return {"id":"foliage_v1","reason":"leaf/canopy or actual A122 registry","confidence":"actual_or_source_role"}
  return {"id":"unknown_v1","reason":"tree material role not explicit; do not infer bark from RGB","confidence":"unknown"}
 if category.begins_with("vegetation"):return {"id":"foliage_v1","reason":"actual plant/grass category","confidence":"source_path_inferred"}
 if category=="water":
  var shader_path:String=m.shader.resource_path.to_lower() if m is ShaderMaterial and is_instance_valid(m.shader) else ""
  if "water" in s or "river" in s or "puddle" in s or "water" in shader_path or "puddle" in shader_path:
   return {"id":"water_v1","reason":"water owner and actual material/shader source name; optical transport not audited yet","confidence":"source_path_inferred"}
 if category=="animal":return {"id":"animal_v1","reason":"animal owner category","confidence":"source_path_inferred"}
 for pair in [["glass","glass_v1"],["window","glass_v1"],["stone","stone_v1"],["rock","stone_v1"],["concrete","stone_v1"],["wood","wood_v1"],["timber","wood_v1"],["metal","metal_v1"]]:
  if pair[0] in s:return {"id":pair[1],"reason":"material source path/name","confidence":"source_path_inferred"}
 if category=="terrain_road":return {"id":"ground_v1","reason":"ground/road owner path","confidence":"source_path_inferred"}
 return {"id":"unknown_v1","reason":"semantic material not independently classified","confidence":"unknown"}
func bump(d:Dictionary,k:String)->void:d[k]=int(d.get(k,0))+1
func mesh_bounds(n:GeometryInstance3D,cam:Camera3D)->Dictionary:
 var box:=n.get_aabb()
 var world_box:=n.global_transform*box
 var intersects:=false
 if is_instance_valid(cam):
  intersects=cam.is_position_in_frustum(world_box.get_center())
  for i in range(8):
   if cam.is_position_in_frustum(world_box.get_endpoint(i)):intersects=true
 return {"local_size_m":vec(box.size),"world_aabb_size_m":vec(world_box.size),"world_aabb_position":vec(world_box.position),"frustum_corner_or_center_witness":intersects,"not_pixel_visibility":true}
func owner_slot(n:GeometryInstance3D,m:Material,surface:int,c:Dictionary,role:Dictionary,fixture:Dictionary)->Dictionary:
 var cat:String=c.category
 var far:Dictionary=far_materials.get(node_id(m),{})
 if not far.is_empty() and not cat.begins_with("vegetation"):cat="vegetation_tree"
 var sem:=semantic(m,cat,role,fixture)
 var d:=describe_material(m,cat.begins_with("vegetation"))
 d.owners+=1
 if n.is_visible_in_tree():d.visible_owner_slots+=1
 bump(d.semantic_classes,sem.id);bump(d.categories,cat)
 var role_name:=str(role.get("lod_role",("far_registry_"+str(far.get("family","")) if not far.is_empty() else "unassigned")))
 bump(d.roles,role_name)
 if not fixture.is_empty():d.intentional_fixture_owned_slots+=1
 else:d.nonfixture_slots+=1
 return {"surface":surface,"material_key":d.runtime_id,"semantic":sem,"category":cat,"lod_role":role_name,"far_registry":far,"fixture_owner":fixture}
func scan_owners(w:Node,cam:Camera3D)->void:
 var ordered:Array=[]
 for v in w.find_children("*","GeometryInstance3D",true,false):
  var n:=v as GeometryInstance3D
  if not is_instance_valid(n):continue
  var source:=scene_source(n);var role:=ancestor_role(n,role_nodes);var c:=classify_owner(n,source,role)
  var mesh:=mesh_of(n)
  if mesh:
   for i in range(mesh.get_surface_count()):
    var mm:=active_material(n,mesh,i)
    if is_instance_valid(mm) and far_materials.has(node_id(mm)):
     c={"category":"vegetation_tree","reason":"actual A122 registry material","confidence":"actual_owner"};break
    if mm is ShaderMaterial and is_instance_valid(mm.shader):
     var path:String=mm.shader.resource_path.to_lower()
     if "/crop_" in path:c={"category":"vegetation_crop","reason":"actual active crop shader source path","confidence":"actual_material_source"};break
     if "/forage_" in path:c={"category":"vegetation_forage","reason":"actual active forage shader source path","confidence":"actual_material_source"};break
  if role.is_empty() and str(c.category).begins_with("vegetation"):
   var source_lower:=source.to_lower()
   var inferred:String=""
   for pair in [["-eco.glb","near_eco_source"],["-mid.glb","mid_source"],["-mid_","mid_source"],["-shadow.glb","shadow_proxy_source"],["-far.glb","far_source"],["-low.glb","low_source"],["-high.glb","high_source"]]:
    if pair[0] in source_lower:inferred=pair[1];break
   if not inferred.is_empty():role={"family":"source_lod_representation","lod_role":inferred,"source_scene":source,"confidence":"source_path_inferred_not_logical_owner"}
  ordered.append({"n":n,"source":source,"role":role,"class":c})
 ordered.sort_custom(func(a,b):return str(a["class"].category).begins_with("vegetation") and not str(b["class"].category).begins_with("vegetation"))
 for e in ordered:
  var n:GeometryInstance3D=e.n
  var c:Dictionary=e["class"];var cat:String=c.category;var visible:=n.is_visible_in_tree();var role:Dictionary=e.role
  if not categories.has(cat):categories[cat]={"owner_count":0,"visible_in_tree_count":0,"hidden_owner_count":0,"surface_slots":0,"unresolved_material_slots":0,"no_mesh_count":0,"material_keys":{}}
  var cs:Dictionary=categories[cat];cs.owner_count+=1
  if visible:cs.visible_in_tree_count+=1
  else:cs.hidden_owner_count+=1
  var mesh:=mesh_of(n);var fixture:=ancestor_role(n,fixture_holders);var slots:Array=[]
  if mesh:
   for i in range(mesh.get_surface_count()):
    var m:=active_material(n,mesh,i);cs.surface_slots+=1
    if not is_instance_valid(m):cs.unresolved_material_slots+=1;slots.append({"surface":i,"material_missing":true});continue
    var row:=owner_slot(n,m,i,c,role,fixture);slots.append(row);cs.material_keys[row.material_key]=true
  else:cs.no_mesh_count+=1
  if is_instance_valid(n.material_overlay):
   var row:=owner_slot(n,n.material_overlay,-1,c,role,fixture);row["material_overlay"]=true;slots.append(row);cs.material_keys[row.material_key]=true
  var row:Dictionary={"node_id":node_id(n),"path":str(n.get_path()),"class":n.get_class(),"scene_source":e.source,"source_asset":checked_hash(e.source,cat.begins_with("vegetation")),"classification":c,"visible_in_tree":visible,"global_transform":str(n.global_transform),"global_scale":vec(n.global_transform.basis.get_scale()),"cast_shadow":n.cast_shadow,"layers":n.layers,"visibility_range_begin":n.visibility_range_begin,"visibility_range_end":n.visibility_range_end,"lod_role":role,"surface_count":mesh.get_surface_count() if mesh else 0,"mesh_path":mesh.resource_path if mesh else "unsupported_geometry_type","mesh_id":node_id(mesh),"slots":slots,"fixture_owner":fixture}
  if n is MultiMeshInstance3D and n.multimesh:
   row["multimesh"]={"instance_count":n.multimesh.instance_count,"visible_instance_count":n.multimesh.visible_instance_count,"transform_format":n.multimesh.transform_format,"per_instance_physical_scale_not_fully_audited":true}
  if cat.begins_with("vegetation"):
   row["physical_bounds"]=mesh_bounds(n,cam)
  owner_rows.append(row)
func script_provenance(o:Variant,role:String)->Dictionary:
 if not is_instance_valid(o) or not o is Object:return {"role":role,"present":false}
 var script:Script=o.get_script() as Script;var chain:Array=[];var seen:Dictionary={}
 while is_instance_valid(script) and chain.size()<32 and not seen.has(node_id(script)):
  seen[node_id(script)]=true
  chain.append({"path":script.resource_path,"source_sha256":script.source_code.sha256_text() if script is GDScript else "","runtime_id":node_id(script)})
  script=script.get_base_script()
 return {"role":role,"present":true,"runtime_id":node_id(o),"class":o.get_class(),"path":str(o.get_path()) if o is Node else "not_node","active_script_inheritance_chain":chain,"writer_invocation_trace_not_claimed":true}
func world_snapshot(w:Node,vp:Viewport,cam:Camera3D,fixture_rows:Array)->Dictionary:
 var geometry:Variant=property_value(w,"geometry")
 var climate:Variant=property_value(w,"climate_director")
 var simulation:Variant=property_value(w,"simulation_climate")
 var moisture:Variant=property_value(w,"moisture")
 var binding:Variant=property_value(climate,"celestial_binding110") if is_instance_valid(climate) else null
 var declared:Variant=property_value(geometry,"world_environment") if is_instance_valid(geometry) else null
 var wd:=vp.find_world_3d()
 var env:Environment=wd.environment if wd else null
 var env_actual:Environment=cam.environment if is_instance_valid(cam) and is_instance_valid(cam.environment) else env
 var clock:Variant=property_value(simulation,"clock") if is_instance_valid(simulation) else null
 var sample:Variant=simulation.sample() if is_instance_valid(simulation) and simulation.has_method("sample") else {}
 var sky:Dictionary={}
 if is_instance_valid(env_actual) and is_instance_valid(env_actual.sky):
  var sky_mat:Material=env_actual.sky.sky_material
  sky={"sky_id":node_id(env_actual.sky),"material_key":node_id(sky_mat),"material_class":sky_mat.get_class() if is_instance_valid(sky_mat) else "missing","resource_path":sky_mat.resource_path if is_instance_valid(sky_mat) else "","radiance_size":env_actual.sky.radiance_size,"process_mode":env_actual.sky.process_mode,"semantic_class":"intentional_emitter_v1","exception_reason":"actual world background and IBL sky; not a vegetation surface"}
  if sky_mat is ShaderMaterial:sky["shader"]=shader_data(sky_mat,false)
  if is_instance_valid(climate):sky["same_climate_sky_material"]=property_value(climate,"sky_shader")==sky_mat
 var lights:Array=[];var sun:Variant=property_value(geometry,"sun") if is_instance_valid(geometry) else null
 for x in w.find_children("*","Light3D",true,false):
  var l:=x as Light3D
  if not is_instance_valid(l):continue
  lights.append({"owner_id":node_id(l),"path":str(l.get_path()),"class":l.get_class(),"transform":str(l.global_transform),"visible_in_tree":l.is_visible_in_tree(),"active_positive_energy":l.is_visible_in_tree() and l.light_energy>0.,"properties":properties(l,LIGHT_KEYS),"float32_native_fields":float_bits(l,LIGHT_KEYS),"declared_primary_owner":l==sun})
 var primary:Dictionary={}
 if is_instance_valid(sun) and sun is Light3D:
  primary={"id":node_id(sun),"path":str(sun.get_path()),"class":sun.get_class(),"direction":vec(sun.global_basis.z),"actual_transform":str(sun.global_transform),"properties":properties(sun,LIGHT_KEYS),"float32_native_fields":float_bits(sun,LIGHT_KEYS),"note":"single actual primary directional owner is bound by historical solar/lunar source; classify by actual source not node name"}
 var camera_attrs:Variant=cam.attributes if is_instance_valid(cam) else null
 var world_attrs:Variant=wd.camera_attributes if wd else null
 var actual_attrs:Variant=camera_attrs if is_instance_valid(camera_attrs) else world_attrs
 var source_writers:Array=[]
 for e in [[w,"active_world"],[simulation,"S0/S1_clock_historical_weather"],[climate,"climate_sky_primary"],[geometry,"geometry_weather_appearance"],[binding,"celestial_binding"],[property_value(w,"lights_a55"),"A55_fixture_primary_ambient"],[property_value(w,"tree_light_a122"),"A122_legacy_vegetation_sync"]]:
  source_writers.append(script_provenance(e[0],e[1]))
 var env_expected:bool=is_instance_valid(env_actual) and env_actual==declared and env_actual==env
 var result:Dictionary={"schema":WORLD,"active_environment_id":node_id(env_actual),"declared_geometry_environment_id":node_id(declared),"world_environment_id":node_id(env),"camera_environment_id":node_id(cam.environment) if is_instance_valid(cam) else "","same_declared_world_environment":env_expected,"actual_environment":properties(env_actual,ENV_KEYS),"float32_native_environment":float_bits(env_actual,ENV_KEYS),"actual_sky":sky,"camera_attributes":{"camera_override_id":node_id(camera_attrs),"world_id":node_id(world_attrs),"active_id":node_id(actual_attrs),"active_values":properties(actual_attrs,CAMERA_ATTRIBUTES),"float32_native_values":float_bits(actual_attrs,CAMERA_ATTRIBUTES)},"actual_primary":primary,"actual_lights":lights,"fixture_owner_receipt":fixture_rows,"world_environment_nodes":w.find_children("*","WorldEnvironment",true,false).size(),"clock":value(clock.state()) if is_instance_valid(clock) and clock.has_method("state") else {},"actual_historical_sample":value(sample),"actual_surface_moisture":value(moisture.state()) if is_instance_valid(moisture) and moisture.has_method("state") else {},"celestial_binding":{"runtime_id":node_id(binding),"properties":properties(binding,["photo_enabled","sun_elevation_deg","moon_elevation_deg","moon_primary","moon_energy","latest","last","solar","lunar","sky_mat"])},"writer_provenance":source_writers,"writer_final_state_only_not_invocation_trace":true,"renderer":{"method":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name(),"display":DisplayServer.get_name()},"camera":{"owner_id":node_id(cam),"path":str(cam.get_path()) if is_instance_valid(cam) else "","transform":str(cam.global_transform) if is_instance_valid(cam) else "","fov":cam.fov if is_instance_valid(cam) else 0.,"near":cam.near if is_instance_valid(cam) else 0.,"far":cam.far if is_instance_valid(cam) else 0.,"viewport_scale":vp.scaling_3d_scale,"msaa":vp.msaa_3d,"visible_rect":str(vp.get_visible_rect())}}
 return result
func finding(rule:String,severity:String,material_key:String,detail:String,evidence:Variant)->void:
 var mapped:Dictionary={"R01":["VEG_SOURCE_MATERIAL_01"],"R02":["VEG_SOURCE_MATERIAL_01","VEG_LOD_PHYSICAL_TRANSPORT_01"],"R03":["VEG_LOD_PHYSICAL_TRANSPORT_01"],"R04":["VEG_LOD_PHYSICAL_TRANSPORT_01"],"R05":["VEG_LOD_PHYSICAL_TRANSPORT_01","VEG_LOD_ALPHA_GEOMETRY_LOCK_01"],"R06":["VEG_LOD_ALPHA_GEOMETRY_LOCK_01","VEG_LOD_PHYSICAL_TRANSPORT_01"],"R07":["VEG_LOD_PHYSICAL_TRANSPORT_01"]}
 findings.append({"rule_id":rule,"policy_rule_ids":mapped.get(rule,[]),"severity":severity,"material_key":material_key,"detail":detail,"evidence":evidence})
func is_vegetation(d:Dictionary)->bool:
 for k in d.categories:
  if str(k).begins_with("vegetation"):return true
 return far_materials.has(d.runtime_id)
func material_rule_findings()->void:
 for key in material_rows:
  var d:Dictionary=material_rows[key]
  var veg:=is_vegetation(d)
  if not veg:
   if d.semantic_classes.has("intentional_emitter_v1") and d.nonfixture_slots>0:
    finding("R02","REVIEW",key,"Material shared by verified fixture and nonfixture slots; emitter exception must not leak to nonfixtures",{"owners":d.owners,"fixture_owned":d.intentional_fixture_owned_slots,"nonfixture":d.nonfixture_slots})
   continue
  if d.semantic_classes.has("unknown_v1"):
   finding("R02","REVIEW",key,"Vegetation semantic source role unresolved; do not assign F0 or tint by RGB",d.semantic_classes)
  if d.has("properties"):
   var p:Dictionary=d.properties
   if int(p.get("shading_mode",-1))==0:
    finding("R03","VIOLATION",key,"Vegetation uses native unshaded material and bypasses common physical light",p)
   if bool(p.get("disable_ambient_light",false)):
    finding("R03","VIOLATION",key,"Vegetation explicitly disables shared ambient/IBL",{"disable_ambient_light":true})
   if bool(p.get("disable_fog",false)):
    finding("R04","VIOLATION",key,"Vegetation disables shared world fog",{"disable_fog":true})
   if bool(p.get("disable_receive_shadows",false)):
    finding("R06","VIOLATION",key,"Vegetation material explicitly disables reception of shared shadows",{"disable_receive_shadows":true})
   if bool(p.get("emission_enabled",false)):
    var nonzero:bool=float(p.get("emission_energy_multiplier",0.))>0. and (str(p.get("emission",""))!=str(Color.BLACK) or d.texture_bindings.has("emission_texture"))
    finding("R02","VIOLATION" if nonzero else "REVIEW",key,"Non-emitter vegetation has emission enabled; no verified luminaire exception",{"emission":p.get("emission"),"energy":p.get("emission_energy_multiplier"),"texture":d.texture_bindings.get("emission_texture")})
   if p.has("metallic_specular"):
    var scalar:=float(p.metallic_specular);d["nonmetal_F0_engine_value"]=.16*scalar*scalar
    d["physical_source_F0_verified"]=false
    var meta:Variant=d.get("world_light_policy_metadata",{})
    if meta is Dictionary and meta.get("schema","")==WORLD and meta.has("effective_specular"):
     var equal:bool=bits(scalar)==bits(meta.effective_specular)
     d["actual_specular_matches_policy_effective_binary32"]=equal
     d["policy_source_F0"]=meta.get("source_f0")
     d["policy_effective_F0"]=meta.get("effective_f0")
     if not equal:finding("R02","VIOLATION",key,"Runtime specular differs from declared common-policy effective source descriptor",{"actual":scalar,"policy":meta.effective_specular})
    if scalar==0.:
     finding("R02","REVIEW",key,"Zero specular is diagnostic or source-dependent; do not accept as physical merely because washout decreases",{"engine_F0":0.,"metallic_specular":scalar})
   if float(p.get("metallic",0.))>0.:
    finding("R02","REVIEW",key,"Vegetation metallic scalar nonzero; requires source metadata, not RGB judgment",p.get("metallic"))
   if d.semantic_classes.has("foliage_v1") and int(p.get("transparency",0))==0:
    finding("R05","REVIEW",key,"Foliage has opaque surface semantics; distinguish physical opaque mesh from alpha-card source",{"transparency":p.get("transparency"),"alpha_scissor":p.get("alpha_scissor_threshold")})
  elif d.has("shader"):
   var s:Dictionary=d.shader
   if s.get("shader_missing",false):
    finding("R03","REVIEW",key,"Missing active shader source",d.resource_path);continue
   var modes:Array=s.render_modes
   var a:Dictionary=s.assignments;var em:Array=a.get("EMISSION",[])
   var legacy:Array=[]
   for k in ["baked_day_weight","weather_radiance_ratio","legacy_day_light","climate_light"]:
    if k in s.legacy_climate_inputs:legacy.append(k)
   var gain_writes:Array=[]
   var baseline_emission:bool=false
   for field in ["ALBEDO","EMISSION"]:
    for expr in a.get(field,[]):
     for k in legacy:
      if k in str(expr):gain_writes.append({"field":field,"expression":expr,"legacy_input":k})
   for expr in em:
    var clean:=str(expr).replace(" ","").replace("\t","").replace("\n","")
    if not clean in ["vec3(0)","vec3(0.)","vec3(0.0)","vec3(0.,0.,0.)","vec3(0.0,0.0,0.0)","0.0","0."]:baseline_emission=true
   if "unshaded" in modes or "ambient_light_disabled" in modes:
    finding("R03","VIOLATION",key,"Actual vegetation shader bypasses common scene direct/ambient lighting",{"shader":s.shader_path,"render_modes":modes})
   if "fog_disabled" in modes:
    finding("R04","VIOLATION",key,"Actual vegetation shader disables shared world fog; custom extinction remains a policy deviation",{"shader":s.shader_path,"render_modes":modes})
   if "shadows_disabled" in modes or "shadow_to_opacity" in modes:
    finding("R06","VIOLATION",key,"Vegetation shader bypasses ordinary shared shadow response",{"shader":s.shader_path,"render_modes":modes})
   if baseline_emission:
    var baked:bool=not gain_writes.is_empty() or far_materials.has(key)
    var source_crop_emission:bool=str(s.shader_path).ends_with("/crop_a54_leaf.gdshader")
    finding("R02","VIOLATION" if baked or source_crop_emission else "REVIEW",key,"Actual non-emitter vegetation shader writes EMISSION; baked/climate lighting is not a physical emitter exception",{"shader":s.shader_path,"emission_expressions":em,"legacy_gain_writes":gain_writes,"actual_uniforms":s.uniforms,"current_emitted_radiance_not_measured":true,"source_transport_violation_even_if_current_night_weight_zero":baked})
   if not gain_writes.is_empty():
    finding("R03","VIOLATION",key,"Per-material legacy world-light gain modifies ALBEDO/EMISSION, separate from actual shared sun/ambient/IBL",{"shader":s.shader_path,"expressions":gain_writes,"actual_uniforms":s.uniforms})
   if far_materials.has(key) and (baseline_emission or "unshaded" in modes or not gain_writes.is_empty()):
    finding("R05","VIOLATION",key,"Far LOD has separate baked-light transport instead of shared physical source material semantics",{"registry":far_materials[key],"shader":s.shader_path,"far_alpha_and_geometry_not_a_permitted_lighting_exception":true})
   if s.custom_light_function:
    finding("R03","REVIEW",key,"Custom light() shader requires physical direct/IBL equation review; name alone is not compliance",s.shader_path)
   for u in s.texture_bindings:
    var b:Dictionary=s.texture_bindings[u]
    var role:String=b.role.role
    if role.ends_with("data_linear") and b.source_color_declared:
     finding("R01","REVIEW",key,"Sampler inferred normal/scalar data but declares source_color; confirm source channel metadata",{"uniform":u,"binding":b})
    elif role=="color_srgb_source" and not b.source_color_declared:
     finding("R01","REVIEW",key,"Sampler inferred color but lacks source_color; source encoding/decode needs validation",{"uniform":u,"binding":b})
   if s.uses_OUTPUT_IS_SRGB and not legacy.is_empty():
    finding("R07","REVIEW",key,"Legacy backend-dependent color gain in vegetation; verify physical source transfer rather than global tint",{"shader":s.shader_path,"legacy_inputs":legacy})
  else:finding("R02","REVIEW",key,"Unsupported material class; no physical compliance claim",d["class"])
func owner_rule_findings()->void:
 for t in tree_rows:
  if t.visible_main_count!=1:
   finding("R05","REVIEW","","Logical tree has zero or multiple visible-in-tree main LODs at sample; verify culling/transition semantics",t)
 for r in owner_rows:
  var cat:String=r.classification.category
  if not cat.begins_with("vegetation"):continue
  if r.visible_in_tree and r.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
   var role:Dictionary=r.lod_role
   if role.has("logical_index") and role.lod_role in ["near","mid"]:
    var proxy:Dictionary={}
    for t in tree_rows:
     if t.logical_index==role.logical_index:proxy=t.roles.get("shadow_proxy",{});break
    if proxy.is_empty() or not proxy.get("visible_in_tree",false):
     finding("R06","REVIEW","","Near/mid vegetation casts no actual mesh shadow and no visible logical shadow proxy was witnessed",{"path":r.path,"role":role,"proxy":proxy})
  if r.slots.is_empty() and r.visible_in_tree:
   finding("R05","REVIEW","","Visible vegetation geometry source/material slots unresolved",{"path":r.path,"class":r["class"],"mesh":r.mesh_path})
func legacy_belt_writer_targets(w:Node,sample:Variant)->Array:
 var a:Array=[]
 var forest:Variant=property_value(w,"forest_a54")
 if not is_instance_valid(forest) or not forest is Node:return a
 var daylight:float=float(sample.get("daylight",-1.)) if sample is Dictionary else -1.
 var expected:=Color(.12+.88*daylight,.12+.88*daylight,.12+.88*daylight,1.)
 for x in forest.find_children("*","MultiMeshInstance3D",true,false):
  var n:=x as MultiMeshInstance3D
  if not n.multimesh or not n.multimesh.mesh or n.multimesh.mesh.get_surface_count()==0:continue
  var base:=n.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
  if not base:continue
  var active:=active_material(n,n.multimesh.mesh,0)
  var row:Dictionary={"owner_path":str(n.get_path()),"owner_visible_in_tree":n.is_visible_in_tree(),"underlying_source_material_id":node_id(base),"actual_active_material_id":node_id(active),"underlying_is_active":base==active,"underlying_albedo_color":str(base.albedo_color),"source_daylight":daylight,"A55_expected_belt_sky_dim":str(expected),"exact_final_color_matches_formula":daylight>=0. and base.albedo_color==expected,"source_writer":"res://estate_a55_lighting_visual.gd apply_a55_sample lines23-26","writer_invocation_trace_not_claimed":true}
  a.append(row)
  if row.underlying_is_active and row.exact_final_color_matches_formula:
   finding("R03","VIOLATION",node_id(active),"Actual active A55 legacy forest material final albedo equals separate day-light gain formula; not common source reflectance. Exact source writer path, invocation order not traced.",row)
  elif row.underlying_is_active:
   finding("R03","REVIEW",node_id(active),"A55 legacy writer targets an active base forest material, but final color differs from its source formula; determine competing writers.",row)
 return a
func world_rule_findings(s:Dictionary)->void:
 if not s.same_declared_world_environment:finding("R03","VIOLATION","","Active camera/world Environment is not the declared geometry world Environment",{"active":s.active_environment_id,"declared":s.declared_geometry_environment_id,"camera_override":s.camera_environment_id})
 if s.actual_sky.is_empty() or not s.actual_sky.get("same_climate_sky_material",false):
  finding("R03","REVIEW","","Actual sky material binding to climate source absent/unverified",s.actual_sky)
 if s.actual_historical_sample.is_empty() or s.clock.is_empty():finding("R03","REVIEW","","Historical climate/clock source unavailable",{})
 if s.actual_primary.is_empty():finding("R03","REVIEW","","Actual primary directional owner missing",{})
 if not str(s.camera_attributes.camera_override_id).is_empty():
  finding("R03","REVIEW","","Camera-local exposure attributes present; verify same common exposure policy",s.camera_attributes)
 finding("R03","REVIEW","","Multiple world writers remain in source chain (climate, geometry/weather, A55, A122); this is actual final state plus script provenance, not traced invocation order.",s.writer_provenance)
 if s.renderer.method=="gl_compatibility":
  finding("R07","REVIEW","","Current GL Compatibility backend; prior documented nonlinear additive transfer is a renderer limitation, not permission for per-asset tint or source-spec-off acceptance.",{"renderer":s.renderer,"no_cross_backend_pixel_inference":true})
func reset()->void:
 property_cache.clear();material_rows.clear();texture_rows.clear();asset_hash_rows.clear();source_hash_bytes=0
 role_nodes.clear();far_materials.clear();fixture_holders.clear();tree_rows.clear();findings.clear();categories.clear();owner_rows.clear()
func capture(w:Node,tag:String,variant:String="baseline")->Dictionary:
 reset();elapsed_start=Time.get_ticks_msec()
 var vp:=w.get_viewport();var cam:=vp.get_camera_3d()
 register_tree_roots(w)
 var far:=register_far(w)
 var fixtures:=register_fixture_holders(w)
 var light:=world_snapshot(w,vp,cam,fixtures)
 scan_owners(w,cam)
 material_rule_findings();owner_rule_findings();world_rule_findings(light)
 var legacy_targets:=legacy_belt_writer_targets(w,light.actual_historical_sample)
 var counts:Dictionary={"VIOLATION":0,"REVIEW":0,"INFO":0}
 var violating_materials:Dictionary={};var affected_owner_slots:int=0;var affected_visible_slots:int=0;var veg_material_count:int=0
 var by_category:Dictionary={}
 for m in material_rows:
  if is_vegetation(material_rows[m]):veg_material_count+=1
 for f in findings:
  bump(counts,str(f.severity))
  if f.severity=="VIOLATION" and material_rows.has(str(f.material_key)):violating_materials[f.material_key]=true
 for m in violating_materials:
  var d:Dictionary=material_rows[m];affected_owner_slots+=int(d.owners);affected_visible_slots+=int(d.visible_owner_slots)
  for cat in d.categories:
   by_category[cat]=int(by_category.get(cat,0))+int(d.categories[cat])
 var far_families:Dictionary={};var far_violation_families:Dictionary={}
 for e in far:
  bump(far_families,str(e.family))
  if violating_materials.has(e.material_key):bump(far_violation_families,str(e.family))
 var summary:Dictionary={}
 for k in categories:
  var x:Dictionary=categories[k].duplicate(true);x["distinct_material_count"]=x.material_keys.size();x.erase("material_keys");summary[k]=x
 return {"schema":SCHEMA,"tag":tag,"variant":variant,"variant_physical_acceptance_claimed":false,"actual_native_scope":DisplayServer.get_name()!="headless","read_only":true,"no_new_render":true,"world_light_v1":light,"world_light_v1_same_world_pose_sha256":JSON.stringify(light,"",true,true).sha256_text(),"world_digest_scope":"same actual world instance and exact camera/climate/light snapshot; runtime IDs prevent cross-run/backend identity claims","A55_legacy_belt_writer_targets":legacy_targets,"logical_courtyard_trees":tree_rows.duplicate(true),"far_a122_registry":far,"geometry_owner_inventory":owner_rows.duplicate(true),"material_inventory":material_rows.duplicate(true),"texture_inventory":texture_rows.duplicate(true),"raw_source_hash_inventory":asset_hash_rows.duplicate(true),"source_hash_budget":{"read_bytes":source_hash_bytes,"max_bytes":SOURCE_HASH_BUDGET,"max_file_bytes":SOURCE_HASH_FILE_CAP},"category_inventory":summary,"findings":findings.duplicate(true),"coverage":{"total_geometry_nodes":owner_rows.size(),"visible_in_tree_nodes":owner_rows.filter(func(r):return r.visible_in_tree).size(),"total_material_resources":material_rows.size(),"detailed_vegetation_material_resources":veg_material_count,"far_registered_material_slots":far.size(),"far_registry_families":far_families,"far_registry_violations_by_family":far_violation_families,"unknown_category_count":summary.get("unknown",{}).get("owner_count",0),"findings_by_severity":counts,"distinct_violating_materials":violating_materials.size(),"affected_owner_slots_including_hidden":affected_owner_slots,"affected_visible_in_tree_slots":affected_visible_slots,"affected_owner_slots_by_category":by_category,"nonvegetation_inventory_only":true,"no_actual_pixel_mask_or_occlusion_proof":true,"no_GPU_texture_image_or_mip_readbacks":true},"capture_wall_ms":Time.get_ticks_msec()-elapsed_start,"actual_last_frame_resource_snapshot":{"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"objects":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),"video_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),"not_per_material_or_GPU_time":true},"compliance_status":"SOURCE_RULE_VIOLATIONS_FOUND" if counts.VIOLATION>0 else "REVIEW_REQUIRED_NO_COMPLIANCE_CERTIFICATE","physical_android_or_photoreal_claimed":false}
## Compact same-world authoritative lighting receipt for existing A/B variants.
## Uses identical world_snapshot/digest implementation, no geometry/material
## inventory and no repeated raw-source hashing. Not a substitute for full coverage.
func capture_world(w:Node,tag:String,variant:String="baseline")->Dictionary:
 reset();var begin:=Time.get_ticks_msec()
 var vp:=w.get_viewport();var cam:=vp.get_camera_3d()
 var fixtures:=register_fixture_holders(w)
 var light:=world_snapshot(w,vp,cam,fixtures)
 return {"schema":SCHEMA,"tag":tag,"variant":variant,"read_only":true,"no_new_render":true,"compact_world_only":true,"actual_native_scope":DisplayServer.get_name()!="headless","world_light_v1":light,"world_light_v1_same_world_pose_sha256":JSON.stringify(light,"",true,true).sha256_text(),"world_digest_scope":"same actual world instance and exact camera/climate/light snapshot; runtime IDs prevent cross-run/backend identity claims","capture_wall_ms":Time.get_ticks_msec()-begin,"owner_material_coverage_not_repeated":true,"variant_physical_acceptance_claimed":false}
