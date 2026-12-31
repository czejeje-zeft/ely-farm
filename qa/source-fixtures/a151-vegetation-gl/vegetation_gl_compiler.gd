extends SceneTree
# Tiny actual GPU-rendered marker shader/AA/cutout + neutral reflectance compiler.
# It compiles the same addon-generated code, not a substituted engine fixture.
func _initialize()->void:call_deferred("go")
func go()->void:
 assert(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility")
 var scene:=Node3D.new();root.add_child(scene)
 var cam:=Camera3D.new();cam.current=true;scene.add_child(cam)
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.08,.08,.08);scene.add_child(env)
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.5
 var light:=DirectionalLight3D.new();light.light_energy=.65;scene.add_child(light)
 var addon:=load("res://vegetation_light_qa.gd").new() as Node
 var img:=Image.create(16,16,true,Image.FORMAT_RGBA8);img.fill(Color(.20,.6,.30,1.))
 for y in range(16):
  for x in range(16):
   if x<4 and y<4:img.set_pixel(x,y,Color(.20,.6,.3,0.))
 img.generate_mipmaps()
 var alpha:=ImageTexture.create_from_image(img)
 var standard:=StandardMaterial3D.new();standard.albedo_texture=alpha;standard.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;standard.alpha_scissor_threshold=.34
 standard.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;standard.alpha_antialiasing_edge=.2;standard.cull_mode=BaseMaterial3D.CULL_DISABLED;standard.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 var far:=ShaderMaterial.new();far.shader=load("res://forest_standard_card_a122.gdshader");far.set_shader_parameter("canopy",alpha);far.set_shader_parameter("weather_radiance_ratio",.35)
 var keys:Array=addon.COLORS.keys();var marker:Array=[]
 for i in range(keys.size()):
  var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.19,.19);n.mesh=q
  n.position=Vector3(-.66+float(i%7)*.22,.20-float(floori(float(i)/7.))*.24,-2.);scene.add_child(n)
  var cat:String=keys[i]
  if cat.begins_with("island_far"):n.material_override=addon.shader_clone({"material":far,"category":cat},true)
  else:n.material_override=addon.standard_debug(standard,cat,true)
  marker.append({"category":cat,"world":n.global_position,"corner":n.global_position+Vector3(-.082,.082,0.)})
 var neutral:Array=[]
 for row in range(2):
  for i in range(3):
   var lin:float=[.18,.5,.9][i]
   var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.15,.15);n.mesh=q;n.position=Vector3(-.18+float(i)*.18,-.40-float(row)*.18,-2.);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var m:=StandardMaterial3D.new();m.albedo_color=Color(lin,lin,lin).linear_to_srgb();m.roughness=1.;m.metallic_specular=0.;m.cull_mode=BaseMaterial3D.CULL_DISABLED
   if row==0:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   n.material_override=m;scene.add_child(n);neutral.append({"row":row,"linear":lin,"world":n.global_position})
 for i in range(6):await RenderingServer.frame_post_draw
 var raster:=root.get_texture().get_image();assert(raster and raster.get_size()==Vector2i(640,480))
 var out:=OS.get_environment("VEG_CAL_OUT");assert(not out.is_empty());assert(raster.save_png(out.path_join("actual-marker-compiler.png"))==OK)
 var samples:Array=[]
 for m in marker:
  var center:Dictionary=addon.project_to_raster(cam,m.world,raster.get_size());var pix:Array=center.pixel;var col:=raster.get_pixel(pix[0],pix[1])
  var cp:Dictionary=addon.project_to_raster(cam,m.corner,raster.get_size());var ci:Array=cp.pixel;var cc:=raster.get_pixel(ci[0],ci[1])
  samples.append({"category":m.category,"center":pix,"rgb":[col.r,col.g,col.b],"corner":ci,"corner_rgb":[cc.r,cc.g,cc.b]})
 var chart:Array=[]
 for m in neutral:
  var p:Dictionary=addon.project_to_raster(cam,m.world,raster.get_size());var pix:Array=p.pixel;var c:=raster.get_pixel(pix[0],pix[1])
  chart.append({"row":m.row,"linear":m.linear,"pixel":pix,"rgb":[c.r,c.g,c.b]})
 assert(far.shader.resource_path=="res://forest_standard_card_a122.gdshader" and is_equal_approx(float(far.get_shader_parameter("weather_radiance_ratio")),.35))
 assert(standard.alpha_antialiasing_mode==BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE and is_equal_approx(standard.alpha_scissor_threshold,.34))
 var f:=FileAccess.open(out.path_join("actual-marker-compiler.json"),FileAccess.WRITE);assert(f)
 f.store_string(JSON.stringify({"actual_native":true,"method":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"gpu_adapter":RenderingServer.get_video_adapter_name(),"marker_samples":samples,"neutral":chart,"source_resources_unchanged":true,"synthetic_alpha_fixture_not_game":true},"\t"));f.close()
 addon.free();scene.free()
 print("VEGETATION_GL_ACTUAL_MARKER_COMPILER_CAPTURED");quit(0)
