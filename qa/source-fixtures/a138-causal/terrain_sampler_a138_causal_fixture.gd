extends Node3D
const B=preload("res://terrain_sampler_a136.gd")
const B24=preload("res://terrain_sampler_gl24_a137.gd")
const BASE="res://assets/generated/"
var b:=B.new()
var mat:ShaderMaterial
var probe:ReflectionProbe
var out:String
var shots:Array=[]
var controls:Array=[]
var plane:MeshInstance3D
var caps:Dictionary={}
func capture(tag:String)->void:
 for i in range(4):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image();assert(im and not im.is_empty());assert(im.save_png(out.path_join(tag+".png"))==OK);shots.append(tag);print("A138_CAUSAL_CONTROL_CAPTURE ",tag)
func _ready()->void:
 if DisplayServer.get_name()=="headless":push_error("native A136 fixture requires pixels");get_tree().quit(2);return
 mat=ShaderMaterial.new();mat.shader=load(B.SOURCE_PATH)
 var maps={"ground_macro":"world/ground-real.jpg","grass_detail":"pasture-a22/Grass001-color.jpg","grass_normal":"pasture-a22/Grass001-normalgl.jpg","grass_ao":"pasture-a22/Grass001-ambientocclusion.jpg","grass_rough":"pasture-a22/Grass001-roughness.jpg","road_color":"ground-a58/gravel_road/diffuse.jpg","road_normal":"ground-a58/gravel_road/normal.jpg","road_rough":"ground-a58/gravel_road/roughness.jpg","road_ao":"ground-a58/gravel_road/ao.jpg","road_height":"ground-a58/gravel_road/displacement.jpg","earth_detail":"terrain-scans/mud_forest/diffuse.jpg","earth_normal":"terrain-scans/mud_forest/nor_gl.jpg","earth_rough":"terrain-scans/mud_forest/rough.jpg","sparse_detail":"terrain-scans/sparse_grass/diffuse.jpg","sparse_normal":"terrain-scans/sparse_grass/nor_gl.jpg","leafy_detail":"terrain-scans/leafy_grass/diffuse.jpg","shade_map":"world/canopy-shade.png","bed_mask":"world/bed-material-mask.png","cultivated_mask":"ground-a54/cultivated-mask.png","contact_map":"world/ground-contact.png","moss_detail":"courtyard-ground/Ground037/diffuse.jpg","moss_normal":"courtyard-ground/Ground037/nor_gl.jpg","moss_rough":"courtyard-ground/Ground037/rough.jpg","grass_height":"pasture-a22/Grass001-displacement.jpg","earth_height":"terrain-scans/mud_forest/displacement.jpg"}
 for k in maps:
  var t:=load(BASE+maps[k]) as Texture2D;assert(t!=null,"exact source map missing: "+maps[k]);mat.set_shader_parameter(k,t)
 # Synthetic eligibility mask only, not the actual estate selection (native
 # world diagnostic below binds actual canonical masks). Same for every A/B.
 var mask:=Image.create(320,320,false,Image.FORMAT_RG8);mask.fill(Color(1.,.7,0.,1.));mat.set_shader_parameter("lawn_coverage125",ImageTexture.create_from_image(mask))
 var raw:=FileAccess.get_file_as_bytes("res://assets/landscape-a125/lawn_a125_normal_rough_ao.bin")
 assert(raw.size()==3457658 and b.digest(raw)=="4617709e1d09f6cb11ca6b33b13d2d1680004a588cd66d2cd4f5d1bf1c6a9f58","exact A125R2 raw packed PNG payload")
 var pbr:=Image.new();assert(pbr.load_png_from_buffer(raw)==OK and pbr.get_size()==Vector2i(1024,1024) and pbr.get_format()==Image.FORMAT_RGBA8)
 assert(pbr.generate_mipmaps()==OK);mat.set_shader_parameter("lawn_pbr125",ImageTexture.create_from_image(pbr))
 mat.set_shader_parameter("lawn_enabled125",true);mat.set_shader_parameter("lawn_origin125",Vector2(-70.5,-90.));mat.set_shader_parameter("lawn_mask_corner125",Vector2(-110.5,-130.));mat.set_shader_parameter("lawn_mask_size125",Vector2(80.,80.));mat.set_shader_parameter("cultivated_enabled",true);mat.set_shader_parameter("relief_center",Vector2(-73.,-84.));mat.set_shader_parameter("relief_half_size",Vector2(19.,25.));mat.set_shader_parameter("relief_strength",.012);mat.set_shader_parameter("contact_strength",.3)
 plane=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(38.,50.);mesh.subdivide_width=95;mesh.subdivide_depth=125;plane.mesh=mesh;plane.material_override=mat;plane.position=Vector3(-73.,.04,-84.);add_child(plane)
 var env:=WorldEnvironment.new();add_child(env);env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.23,.36,.57);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.37
 var sun:=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-65.,-30.,0.);sun.light_energy=1.2;sun.shadow_enabled=true
 probe=ReflectionProbe.new();probe.size=Vector3(8.2,3.5,4.1);probe.position=Vector3(-73.,1.,-80.);probe.update_mode=ReflectionProbe.UPDATE_ONCE;add_child(probe)
 var cam:=Camera3D.new();add_child(cam);cam.position=Vector3(-74.7,1.7,-77.6);cam.look_at(Vector3(-81.3,.4,-72.));cam.current=true
 out=OS.get_environment("ELY_A138_OUT");if out.is_empty():out="user://a138-causal"
 DirAccess.make_dir_recursive_absolute(out)
 var actual_source:=b.inspect(mat);var source_file:=FileAccess.open(out.path_join("source-receipt.json"),FileAccess.WRITE);source_file.store_string(JSON.stringify(actual_source,"\t"));source_file.close()
 var reference_path:=OS.get_environment("ELY_A138_REFERENCE");var expected:Variant=JSON.parse_string(FileAccess.get_file_as_string(reference_path)) if not reference_path.is_empty() and FileAccess.file_exists(reference_path) else {}
 if expected is Dictionary and expected.has("evidence") and expected.evidence is Array and expected.evidence.size()==1:expected=expected.evidence[0].actual
 var comparison:=compare_source(actual_source,expected);var comparison_file:=FileAccess.open(out.path_join("source-match.json"),FileAccess.WRITE);comparison_file.store_string(JSON.stringify(comparison,"\t"));comparison_file.close()
 if not comparison.ok:push_error("A138 exact R4 baseline source mismatch: "+str(comparison));get_tree().quit(9);return
 print("A138_EXACT_R4_SOURCE_MATCH ",comparison.count)
 # Scene-based receipt only, after normal Node3D/material/camera/probe setup and
 # original exact source comparison. No relaxed fingerprint or synthetic image.
 if OS.get_environment("ELY_A138_RECEIPT_ONLY")=="1":
  var ff:FileAccess=FileAccess.open(out.path_join("actual-r4-texture-receipt.json"),FileAccess.WRITE)
  if not ff:push_error("A138 receipt-only output unavailable");get_tree().quit(1);return
  ff.store_string(JSON.stringify(actual_source,"\t"));ff.close()
  var dev:FileAccess=FileAccess.open(out.path_join("godot-device.json"),FileAccess.WRITE)
  if not dev:push_error("A138 actual device receipt unavailable");get_tree().quit(1);return
  dev.store_string(JSON.stringify({"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"actual_target_measurement":true,"receipt_only_native_scene":true}));dev.close()
  print("A138_R4_ACTUAL_RUNTIME_TEXTURE_PARITY_PASS 27")
  print("A138_ACTUAL_NATIVE_SCENE_RECEIPT_ONLY_PASS")
  get_tree().quit(0);return
 var original_mask:=probe.reflection_mask;var original_shader:=mat.shader;var original:=b.params(mat)
 await capture("a125-original-probe-on");probe.reflection_mask=0;await capture("a125-original-probe-off");probe.reflection_mask=original_mask
 var grass:Texture2D=original.grass_detail
 # Controls deliberately use simple source-independent shader/material variants,
 # not visual replacements. Same physical plane, camera, lights, probe.
 var c0:=shader_mat("shader_type spatial; render_mode cull_back; void fragment(){ALBEDO=vec3(.21,.45,.13);ROUGHNESS=.85;}")
 await pair_control("control0-lit-no-sampler",c0,original_mask)
 var c1:=shader_mat("shader_type spatial;render_mode cull_back;uniform sampler2D a138_diff:source_color,repeat_enable,filter_linear_mipmap_anisotropic;varying vec2 a138_uv;void vertex(){a138_uv=(MODEL_MATRIX*vec4(VERTEX,1.)).xz*.95;}void fragment(){ALBEDO=texture(a138_diff,a138_uv).rgb;ROUGHNESS=.85;}");c1.set_shader_parameter("a138_diff",grass)
 await pair_control("control1-fragment-sampler2d",c1,original_mask)
 var cv:=shader_mat("shader_type spatial;render_mode cull_back;uniform sampler2D a138_diff:source_color,repeat_enable,filter_linear_mipmap_anisotropic;varying vec2 a138_uv;void vertex(){a138_uv=(MODEL_MATRIX*vec4(VERTEX,1.)).xz*.95;VERTEX.y+=textureLod(a138_diff,a138_uv,0.).r*.004;}void fragment(){ALBEDO=texture(a138_diff,a138_uv).rgb;ROUGHNESS=.85;}");cv.set_shader_parameter("a138_diff",grass)
 await pair_control("control1-shared-vertex-fragment-sampler2d",cv,original_mask)
 var std:=StandardMaterial3D.new();std.albedo_texture=grass;std.normal_enabled=true;std.normal_texture=original.grass_normal;std.roughness_texture=original.grass_rough;std.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;std.roughness=.85;std.uv1_scale=Vector3(38.*.95,50.*.95,1.)
 await pair_control("control-standard-pbr",std,original_mask)
 var sample0:Image=grass.get_image();var sample1:Image=(original.earth_detail as Texture2D).get_image()
 if sample0.get_size()==sample1.get_size() and sample0.get_format()==sample1.get_format() and sample0.get_mipmap_count()==sample1.get_mipmap_count():
  var arr:=Texture2DArray.new()
  if arr.create_from_images([sample0,sample1])==OK:
   var ca:=shader_mat("shader_type spatial;render_mode cull_back;uniform sampler2DArray a138_array:source_color,repeat_enable,filter_linear_mipmap_anisotropic;varying vec2 a138_uv;void vertex(){a138_uv=(MODEL_MATRIX*vec4(VERTEX,1.)).xz*.95;}void fragment(){ALBEDO=texture(a138_array,vec3(a138_uv,0.)).rgb;ROUGHNESS=.85;}");ca.set_shader_parameter("a138_array",arr);await pair_control("control1-fragment-array",ca,original_mask)
   var cav:=shader_mat("shader_type spatial;render_mode cull_back;uniform sampler2DArray a138_array:source_color,repeat_enable,filter_linear_mipmap_anisotropic;varying vec2 a138_uv;void vertex(){a138_uv=(MODEL_MATRIX*vec4(VERTEX,1.)).xz*.95;VERTEX.y+=textureLod(a138_array,vec3(a138_uv,0.),0.).r*.004;}void fragment(){ALBEDO=texture(a138_array,vec3(a138_uv,0.)).rgb;ROUGHNESS=.85;}");cav.set_shader_parameter("a138_array",arr);await pair_control("control1-shared-vertex-fragment-array",cav,original_mask)
  else:controls.append({"name":"array controls","ok":false,"reason":"native array create failed"})
 else:controls.append({"name":"array controls","ok":false,"reason":"source array format mismatch"})
 assert(plane.material_override==mat and probe.reflection_mask==original_mask)
 var raw_caps:=OS.get_environment("ELY_A138_CAPS");var cap_data:Variant=JSON.parse_string(FileAccess.get_file_as_string(raw_caps)) if not raw_caps.is_empty() and FileAccess.file_exists(raw_caps) else {}
 var c24:=B24.new();var cap:Dictionary=c24.configure_caps(cap_data if cap_data is Dictionary else {})
 var packed:Dictionary={"ok":false,"reason":"actual capability receipt rejected","cap":cap}
 if cap.ok:
  packed=c24.prepare([mat])
  if packed.ok:
   var proof:=await c24.prove_gpu(self);packed["gpu_texel_proof"]=proof;packed.ok=proof.ok
   if proof.ok:
    c24.set_mode("packed");await capture("a137-exact12-probe-on");probe.reflection_mask=0;await capture("a137-exact12-probe-off");probe.reflection_mask=original_mask;c24.set_mode("original");assert(c24.restored())
 await capture("a125-original-restored")
 assert(probe.reflection_mask==original_mask and plane.material_override==mat and mat.shader==original_shader)
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"fixture_not_world":true,"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"actual_device_caps":cap_data,"cap_check":cap,"controls":controls,"packing12":packed,"shots":shots,"source_material_restored":true,"probe_mask_restored":true},"\t"));f.close()
 print("A138_CAUSAL_DIAGNOSTIC_COMPLETE ",shots," packing12=",packed.ok);get_tree().quit(0 if packed.ok else 7)
func shader_mat(code:String)->ShaderMaterial:
 var s:=Shader.new();s.code=code;var m:=ShaderMaterial.new();m.shader=s;return m
func pair_control(name:String,material:Material,mask_value:int)->void:
 assert(plane.material_override==mat and probe.reflection_mask==mask_value)
 plane.material_override=material;await capture(name+"-probe-on");probe.reflection_mask=0;await capture(name+"-probe-off");probe.reflection_mask=mask_value;plane.material_override=mat
 controls.append({"name":name,"ok":true,"diagnostic_only":true})

func compare_source(actual:Dictionary,reference:Variant)->Dictionary:
 if not reference is Dictionary or int(reference.get("count",0))!=27 or actual.count!=27 or actual.sha256!=reference.get("sha256","") or actual.path!=reference.get("path",""):
  return {"ok":false,"reason":"reference missing or exact shader identity mismatch"}
 var rows:Variant=reference.get("textures",[]);if not rows is Array or rows.size()!=27:return {"ok":false,"reason":"reference 27 texture fingerprints missing"}
 var found:Dictionary={};for r in rows:found[r.name]=r
 for a in actual.textures:
  if not found.has(a.name):return {"ok":false,"reason":"source sampler missing","name":a.name}
  var b:Dictionary=found[a.name]
  if a.qualifiers!=b.qualifiers:return {"ok":false,"reason":"qualifier mismatch","name":a.name}
  for k in ["path","size","sha256"]:
   if str(a.image.get(k))!=str(b.image.get(k)):return {"ok":false,"reason":"texture fingerprint mismatch","name":a.name,"field":k,"actual":a.image.get(k),"expected":b.image.get(k)}
  for k in ["bytes","mips","format"]:
   if int(a.image.get(k,-1))!=int(b.image.get(k,-2)):return {"ok":false,"reason":"texture metadata mismatch","name":a.name,"field":k}
 return {"ok":true,"count":27,"all_original_source_mip_hashes_match":true,"all_actual_qualifiers_match":true}
