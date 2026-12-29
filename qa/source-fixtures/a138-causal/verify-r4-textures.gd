extends SceneTree
const B=preload("res://terrain_sampler_a136.gd")
func _initialize()->void:
 call_deferred("run")
func run()->void:
 var b:=B.new()
 var mat:=ShaderMaterial.new();mat.shader=load(B.SOURCE_PATH)
 var expected:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://r4-native-texture-receipt.json"))
 if expected.count!=27:quit(1);return
 for row in expected.textures:
  var path:String=row.image.path
  if path.is_empty():continue
  var texture:=load(path) as Texture2D
  if not texture:quit(1);return
  mat.set_shader_parameter(row.name,texture)
 var mask:=Image.create(320,320,false,Image.FORMAT_RG8);mask.fill(Color(1.,.7,0.,1.));mat.set_shader_parameter("lawn_coverage125",ImageTexture.create_from_image(mask))
 var raw:=FileAccess.get_file_as_bytes("res://assets/landscape-a125/lawn_a125_normal_rough_ao.bin")
 assert(raw.size()==3457658 and b.digest(raw)=="4617709e1d09f6cb11ca6b33b13d2d1680004a588cd66d2cd4f5d1bf1c6a9f58")
 var pbr:=Image.new();assert(pbr.load_png_from_buffer(raw)==OK and pbr.get_size()==Vector2i(1024,1024) and pbr.get_format()==Image.FORMAT_RGBA8)
 assert(pbr.generate_mipmaps()==OK);mat.set_shader_parameter("lawn_pbr125",ImageTexture.create_from_image(pbr))
 var actual:Dictionary=JSON.parse_string(JSON.stringify(b.inspect(mat)))
 var f:=FileAccess.open(OS.get_environment("ELY_A138_OUT").path_join("actual-r4-texture-receipt.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify(actual,"\t"));f.close()
 if actual!=expected:
  for i in range(27):
   if actual.textures[i]!=expected.textures[i]:print("A138_TEXTURE_RECEIPT_MISMATCH ",expected.textures[i]," ACTUAL ",actual.textures[i])
  push_error("R4 texture runtime byte/mip parity rejected");quit(1);return
 print("A138_R4_ACTUAL_RUNTIME_TEXTURE_PARITY_PASS 27")
 var cap_file:=FileAccess.open(OS.get_environment("ELY_A138_OUT").path_join("godot-device.json"),FileAccess.WRITE)
 cap_file.store_string(JSON.stringify({"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"actual_target_measurement":true}));cap_file.close()
 quit(0)
