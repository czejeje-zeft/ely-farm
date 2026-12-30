extends SceneTree
func _initialize()->void:call_deferred("go")
func go()->void:
 var scene:=Node3D.new();root.add_child(scene)
 var camera:=Camera3D.new();camera.current=true;scene.add_child(camera)
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.08,.08,.08);scene.add_child(env)
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.5
 var light:=DirectionalLight3D.new();light.light_energy=.65;scene.add_child(light)
 var diag:=load("res://wet_scene_diagnostic.gd").new() as Node
 var img:=Image.create(8,8,false,Image.FORMAT_RGBA8);img.fill(Color(.2,.6,.3,1.));var alpha:=ImageTexture.create_from_image(img)
 var centers:Array=[]
 var source:=StandardMaterial3D.new();source.albedo_texture=alpha;source.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;source.alpha_scissor_threshold=.35
 var shader_source:=ShaderMaterial.new();shader_source.shader=load("res://forest_standard_card_a122.gdshader");shader_source.set_shader_parameter("canopy",alpha);shader_source.set_shader_parameter("weather_radiance_ratio",.35)
 for i in range(7):
  var category:String=diag.COLORS.keys()[i]
  var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.28,.28);n.mesh=q;n.position=Vector3(-1.05+.35*i,0.,-2.);scene.add_child(n)
  if category=="far_tree":
   n.material_override=shader_source;diag.shader_debug(shader_source,category,true)
  else:n.material_override=diag.standard_debug(source,category,true)
  centers.append({"category":category,"world":n.global_position})
 var neutral:Array=[]
 for row in range(2):
  for i in range(3):
   var reflectance:float=[.18,.5,.9][i];var gray:=Color(reflectance,reflectance,reflectance).linear_to_srgb()
   var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.24,.24);n.mesh=q;n.position=Vector3(-.35+i*.35,.45 if row==0 else -.45,-2.);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var m:=StandardMaterial3D.new();m.albedo_color=gray;m.roughness=1.;m.metallic_specular=0.;m.cull_mode=BaseMaterial3D.CULL_DISABLED
   if row==0:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   n.material_override=m;scene.add_child(n);neutral.append({"row":row,"linear":reflectance,"world":n.global_position})
 for j in range(6):await RenderingServer.frame_post_draw
 var capture:=root.get_texture().get_image();assert(capture.save_png(OS.get_environment("CAL_OUT")+"/marker-calibration.png")==OK)
 var samples:Array=[]
 for c in centers:
  var mapped:Dictionary=diag.project_to_raster(camera,c.world,capture.get_size());var pix:Array=mapped.pixel
  var color:=capture.get_pixel(pix[0],pix[1]);mapped["category"]=c.category;mapped["rgb"]=[roundi(color.r*255),roundi(color.g*255),roundi(color.b*255)];samples.append(mapped)
 var chart:Array=[]
 for c in neutral:
  var mapped:Dictionary=diag.project_to_raster(camera,c.world,capture.get_size());var pix:Array=mapped.pixel
  var rgb:=capture.get_pixel(pix[0],pix[1]);mapped["row"]=c.row;mapped["linear"]=c.linear;mapped["rgb"]=[roundi(rgb.r*255),roundi(rgb.g*255),roundi(rgb.b*255)];chart.append(mapped)
 diag.restore_debug();assert(shader_source.shader.resource_path=="res://forest_standard_card_a122.gdshader" and is_equal_approx(shader_source.get_shader_parameter("weather_radiance_ratio"),.35))
 var f:=FileAccess.open(OS.get_environment("CAL_OUT")+"/marker-calibration.json",FileAccess.WRITE);f.store_string(JSON.stringify({"samples":samples,"neutral_chart":chart,"actual_native_small_fixture_not_game":true,"exact_a122_source_shader_restored":true,"reflectance_linear":[.18,.5,.9],"reflectance_srgb":[Color(.18,.18,.18).linear_to_srgb().r,Color(.5,.5,.5).linear_to_srgb().r,Color(.9,.9,.9).linear_to_srgb().r]}));f.close()
 diag.free();scene.free();quit(0)
