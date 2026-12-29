extends Node3D
const B=preload("res://terrain_sampler_a136.gd")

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
 for i in range(12):await RenderingServer.frame_post_draw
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
 out=OS.get_environment("ELY_A139R2_OUT");if out.is_empty():out="user://a139r2-terrain3d"
 DirAccess.make_dir_recursive_absolute(out)
 var actual_source:=b.inspect(mat);var source_file:=FileAccess.open(out.path_join("source-receipt.json"),FileAccess.WRITE);source_file.store_string(JSON.stringify(actual_source,"\t"));source_file.close()
 var reference_path:=OS.get_environment("ELY_A138_REFERENCE");var expected:Variant=JSON.parse_string(FileAccess.get_file_as_string(reference_path)) if not reference_path.is_empty() and FileAccess.file_exists(reference_path) else {}
 if expected is Dictionary and expected.has("evidence") and expected.evidence is Array and expected.evidence.size()==1:expected=expected.evidence[0].actual
 var comparison:=compare_source(actual_source,expected);var comparison_file:=FileAccess.open(out.path_join("source-match.json"),FileAccess.WRITE);comparison_file.store_string(JSON.stringify(comparison,"\t"));comparison_file.close()
 if not comparison.ok:push_error("A138 exact R4 baseline source mismatch: "+str(comparison));get_tree().quit(9);return
 print("A138_EXACT_R4_SOURCE_MATCH ",comparison.count)
 var receipt:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://a139-pilot/receipt.json"))
 if not receipt is Dictionary or not receipt.get("candidate_not_equivalent",false):push_error("A139 candidate receipt missing");get_tree().quit(10);return
 for path in receipt.source_raw_sha256:
  if FileAccess.get_sha256("res://"+str(path))!=receipt.source_raw_sha256[path]:push_error("A139 input mismatch "+str(path));get_tree().quit(11);return
 for path in receipt.outputs:
  if FileAccess.get_sha256("res://a139-pilot/"+str(path))!=receipt.outputs[path]:push_error("A139 packed output mismatch "+str(path));get_tree().quit(12);return
 # Exact canonical hydro-mode base collider containing this tile (not A57 full-world relief overlay).
 var base_body:=StaticBody3D.new();base_body.position=Vector3(0.,-.09,-63.5);add_child(base_body)
 var base_shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(394.,.26,117.);base_shape.shape=box;base_body.add_child(base_shape)
 await get_tree().physics_frame;await get_tree().physics_frame
 var collider_before:=collision_receipt(base_body)
 assert(collider_before.ok)
 var original_mask:=probe.reflection_mask
 # Both branches use the same probe, camera and lights; refresh after geometry switch.
 probe.update_mode=ReflectionProbe.UPDATE_ALWAYS
 await capture("original-probe-on");probe.reflection_mask=0;await capture("original-probe-off");probe.reflection_mask=original_mask
 var t:=Terrain3D.new()
 t.free_editor_textures=false;add_child(t);t.set_camera(cam);t.region_size=128;t.vertex_spacing=.5;t.collision_mode=0
 t.material.world_background=0;t.material.auto_shader_enabled=false;t.material.show_checkered=false
 var textures:Array[Terrain3DTextureAsset]=[]
 var specs=[["grass",.7142857],["earth",1./2.3],["road",.5]]
 for i in range(specs.size()):
  var a:=Terrain3DTextureAsset.new();a.id=i;a.name=str(specs[i][0]);a.uv_scale=specs[i][1]
  a.detiling_rotation=0.;a.detiling_shift=0.;a.normal_depth=.9
  var al:=Image.load_from_file("res://a139-pilot/"+a.name+"-albedo-height.png");var nr:=Image.load_from_file("res://a139-pilot/"+a.name+"-normal-roughness.png")
  assert(al.get_size()==Vector2i(2048,2048) and nr.get_size()==al.get_size())
  al.convert(Image.FORMAT_RGBA8);nr.convert(Image.FORMAT_RGBA8);assert(al.generate_mipmaps()==OK and nr.generate_mipmaps()==OK)
  a.albedo_texture=ImageTexture.create_from_image(al);a.normal_texture=ImageTexture.create_from_image(nr);textures.append(a)
 t.assets.set_texture_list(textures)
 var height:=Image.create_from_data(256,256,false,Image.FORMAT_RF,FileAccess.get_file_as_bytes("res://a139-pilot/height.rf"))
 var control:=Image.create_from_data(256,256,false,Image.FORMAT_RF,FileAccess.get_file_as_bytes("res://a139-pilot/control.rf"))
 var maps139:Array[Image]=[height,control,null];t.data.import_images(maps139,Vector3(-128,0,-128))
 await get_tree().process_frame
 var min_h:=1.;var max_h:=0.
 for ix in range(-91,-54):
  for iz in range(-108,-59):
   var h:float=t.data.get_height(Vector3(ix,0,iz))
   if not is_finite(h):push_error("A139 nonfinite source inner height");get_tree().quit(13);return
   min_h=minf(min_h,h);max_h=maxf(max_h,h)
 assert(t.data.get_regions_active().size()==4 and t.assets.get_texture_count()==3 and t.collision_mode==0 and min_h>=.03999 and max_h<=.05201)
 await get_tree().physics_frame
 var collider_after:=collision_receipt(base_body)
 assert(collider_after.ok and collider_after.points==collider_before.points)
 plane.hide()
 await capture("terrain3d-probe-on");probe.reflection_mask=0;await capture("terrain3d-probe-off");probe.reflection_mask=original_mask
 var r2:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://a139-pilot-r2/receipt.json"))
 assert(r2 is Dictionary and r2.r1_receipt_sha256==FileAccess.get_sha256("res://a139-pilot/receipt.json"))
 assert(r2.r1_height_sha256==FileAccess.get_sha256("res://a139-pilot/height.rf") and r2.r1_control_sha256==FileAccess.get_sha256("res://a139-pilot/control.rf"))
 for path in r2.source_raw_sha256:
  assert(FileAccess.get_sha256("res://"+str(path))==r2.source_raw_sha256[path])
 for path in r2.outputs:
  assert(FileAccess.get_sha256("res://a139-pilot-r2/"+str(path))==r2.outputs[path])
 # Exact source normal/roughness/UV, only blend alpha and grass chroma changed.
 for i in range(textures.size()):
  var r2_al:=Image.load_from_file("res://a139-pilot-r2/"+textures[i].name+"-albedo-height.png");r2_al.convert(Image.FORMAT_RGBA8)
  assert(r2_al.get_size()==Vector2i(2048,2048) and r2_al.generate_mipmaps()==OK)
  textures[i].albedo_texture=ImageTexture.create_from_image(r2_al)
 t.material.set_shader_param("blend_sharpness",.12);t.material.macro_variation_enabled=false
 assert(is_equal_approx(float(t.material.get_shader_param("blend_sharpness")),.12) and not t.material.macro_variation_enabled)
 var neutral:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://a139-pilot-r2/color-neutral.rgba"))
 maps139[2]=neutral;t.data.import_images(maps139,Vector3(-128,0,-128))
 await get_tree().process_frame;await capture("terrain3d-r2-neutral-probe-on")
 var dry:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://a139-pilot-r2/color-dry.rgba"))
 maps139[2]=dry;t.data.import_images(maps139,Vector3(-128,0,-128))
 await get_tree().process_frame;await capture("terrain3d-r2-dry-probe-on");probe.reflection_mask=0;await capture("terrain3d-r2-dry-probe-off");probe.reflection_mask=original_mask
 var wet:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes("res://a139-pilot-r2/color-wet.rgba"))
 maps139[2]=wet;t.data.import_images(maps139,Vector3(-128,0,-128))
 await get_tree().process_frame;await capture("terrain3d-r2-wet-probe-on")
 maps139[2]=dry;t.data.import_images(maps139,Vector3(-128,0,-128))
 await get_tree().process_frame;await capture("terrain3d-r2-dry-restored")
 var r2_collision:=collision_receipt(base_body);assert(r2_collision.ok and r2_collision.points==collider_before.points)
 var min_r2:=1.;var max_r2:=0.
 for ix in range(-91,-54):
  for iz in range(-108,-59):
   var h:float=t.data.get_height(Vector3(ix,0,iz));assert(is_finite(h));min_r2=minf(min_r2,h);max_r2=maxf(max_r2,h)
 assert(is_equal_approx(min_h,min_r2) and is_equal_approx(max_h,max_r2) and t.data.get_regions_active().size()==4)
 t.queue_free();await get_tree().process_frame;plane.show();await capture("original-restored")
 var f:=FileAccess.open(out.path_join("a139r2-proof.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"actual_native":true,"fixture_not_world":true,"candidate_non_equivalent":true,"region_count":4,"min_h":min_h,"max_h":max_h,"collision_disabled":true,"r2_geometry_same":true,"r2_collision":r2_collision,"r2_height_min":min_r2,"r2_height_max":max_r2,"r2_source":r2,"canonical_base_collision_before":collider_before,"canonical_base_collision_after":collider_after,"full_world_a57_collision_not_in_fixture":true,"source_material_restored":plane.material_override==mat,"probe_mask_restored":probe.reflection_mask==original_mask,"shots":shots,"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"source_match":comparison},"\t"));f.close()
 print("A139R2_NATIVE_COMPARISON_COMPLETE_REVIEW_REQUIRED");get_tree().quit(0)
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

func collision_receipt(body:StaticBody3D)->Dictionary:
 var d:=get_world_3d().direct_space_state;var rows:Array=[];var ok:=true
 for xz in [Vector2(-91,-108),Vector2(-73,-84),Vector2(-55,-60),Vector2(-73,-108),Vector2(-91,-84)]:
  var hit:=d.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(xz.x,2.,xz.y),Vector3(xz.x,-1.,xz.y)))
  if hit.is_empty() or hit.collider!=body or absf(hit.position.y-.04)>1e-5:ok=false
  rows.append(str(hit.get("position",Vector3.INF)))
 return {"ok":ok,"points":rows}
