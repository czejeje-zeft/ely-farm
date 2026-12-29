extends Node3D
const B=preload("res://terrain_sampler_a136.gd")
const BASE="res://assets/generated/"
var b:=B.new()
var mat:ShaderMaterial
var probe:ReflectionProbe
var out:String
var shots:Array=[]
func capture(tag:String)->void:
 for i in range(4):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image();assert(im and not im.is_empty());assert(im.save_png(out.path_join(tag+".png"))==OK);shots.append(tag)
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
 var plane:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(38.,50.);mesh.subdivide_width=95;mesh.subdivide_depth=125;plane.mesh=mesh;plane.material_override=mat;plane.position=Vector3(-73.,.04,-84.);add_child(plane)
 var env:=WorldEnvironment.new();add_child(env);env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.23,.36,.57);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.37
 var sun:=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-65.,-30.,0.);sun.light_energy=1.2;sun.shadow_enabled=true
 probe=ReflectionProbe.new();probe.size=Vector3(8.2,3.5,4.1);probe.position=Vector3(-73.,1.,-80.);probe.update_mode=ReflectionProbe.UPDATE_ONCE;add_child(probe)
 var cam:=Camera3D.new();add_child(cam);cam.position=Vector3(-74.7,1.7,-77.6);cam.look_at(Vector3(-81.3,.4,-72.));cam.current=true
 out=OS.get_environment("ELY_A136_OUT");if out.is_empty():out="user://a136-sampler-fixture"
 DirAccess.make_dir_recursive_absolute(out)
 await capture("a125-original-probe-on")
 var original_mask:=probe.reflection_mask;probe.reflection_mask=0;await capture("a125-original-probe-mask-zero");probe.reflection_mask=original_mask
 var original_shader:=mat.shader;var original:=b.params(mat)
 mat.shader=load(B.A74_PATH)
 for u in mat.shader.get_shader_uniform_list():
  if original.has(u.name) and original[u.name]!=null:mat.set_shader_parameter(u.name,original[u.name])
 await capture("a74-original-probe-on")
 mat.shader=original_shader
 for u in mat.shader.get_shader_uniform_list():
  if original.has(u.name) and original[u.name]!=null:mat.set_shader_parameter(u.name,original[u.name])
 var proof:=b.prepare([mat])
 var receipt:=FileAccess.open(out.path_join("packing-source-receipt.json"),FileAccess.WRITE)
 receipt.store_string(JSON.stringify(proof,"\t"));receipt.close()
 if proof.ok:
  var gpu:=await b.prove_gpu(self);proof["gpu_texel_proof"]=gpu;proof.ok=gpu.ok
  if gpu.ok:
   b.set_mode("packed");await capture("a136-packed-probe-on")
   probe.reflection_mask=0;await capture("a136-packed-probe-mask-zero");probe.reflection_mask=original_mask
   b.set_mode("original");assert(b.restored())
 await capture("a125-original-restored")
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"fixture_not_world":true,"actual_gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"source_count":b.inspect(mat).count,"packing":proof,"shots":shots,"probe_mask_restored":probe.reflection_mask==original_mask},"\t"));f.close()
 print("A136_NATIVE_FIXTURE_CAPTURED ",shots," packing=",proof.ok);get_tree().quit(0 if proof.ok else 7)
