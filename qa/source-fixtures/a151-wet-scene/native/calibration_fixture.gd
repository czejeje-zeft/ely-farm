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
 diag.free();scene.free();await candidate_compiler();quit(0)
# Mandatory actual GPU compiler/dry parity in the existing tiny native gate.
# Synthetic tiny maps are not appearance evidence; full source world follows.
func candidate_compiler()->void:
 var scene:=Node3D.new();root.add_child(scene)
 var camera:=Camera3D.new();scene.add_child(camera);camera.position=Vector3(0.,2.,3.);camera.look_at(Vector3.ZERO,Vector3.UP);camera.make_current()
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.08,.08,.08);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.35;scene.add_child(env)
 var light:=DirectionalLight3D.new();scene.add_child(light);light.rotation_degrees=Vector3(-55.,-20.,0.);light.light_energy=.7
 var mesh:=PlaneMesh.new();mesh.size=Vector2(3.,3.);mesh.subdivide_width=12;mesh.subdivide_depth=12
 var node:=MeshInstance3D.new();node.mesh=mesh;scene.add_child(node)
 var old:Shader=load("res://courtyard_a125r2_lawn_pbr_candidate.gdshader");var candidate:Shader=load("res://courtyard_wet_film_candidate.gdshader")
 assert(old.code.sha256_text()=="320311a4a2270863a47a30eca970697493243045910d6da639c27d3c80f931f7" and candidate.code.sha256_text()=="2ad8086c7540f1a5096a82a40e7874ed4b4be7ad988418ed9f954b6fceefe37f")
 var albedo_i:=Image.create(16,16,false,Image.FORMAT_RGBA8);var arm_i:=Image.create(16,16,false,Image.FORMAT_RGBA8)
 var nrm_i:=Image.create(16,16,false,Image.FORMAT_RGBA8);nrm_i.fill(Color(.5,.5,1.,1.))
 var coarse_i:=Image.create(16,16,false,Image.FORMAT_RF);coarse_i.fill(Color(.02,0.,0.,1.))
 var ctl_i:=Image.create(16,16,false,Image.FORMAT_RGBA8);ctl_i.fill(Color(.75,.1,.4,1.))
 for y in range(16):
  for x in range(16):
   albedo_i.set_pixel(x,y,Color(.28+.025*sin(x+y),.36,.17,1.))
   arm_i.set_pixel(x,y,Color(.9,.8,.5+.10*sin(float(x+y)),1.))
 var albedo:=ImageTexture.create_from_image(albedo_i);var arm:=ImageTexture.create_from_image(arm_i);var nrm:=ImageTexture.create_from_image(nrm_i);var coarse:=ImageTexture.create_from_image(coarse_i);var ctl:=ImageTexture.create_from_image(ctl_i)
 var props:Dictionary={"albedo_atlas":albedo,"normal_atlas":nrm,"arm_height":arm,"coarse_height":coarse,"detail_control":ctl,"detail_lawn_color":albedo,"detail_lawn_normal":nrm,"detail_path_color":albedo,"detail_path_normal":nrm,"detail_soil_color":albedo,"detail_soil_normal":nrm,"slab_contact":ctl,"lawn_coverage125":ctl,"lawn_pbr125":arm,"estate_origin_world":Vector2.ZERO,"control_corner":Vector2(-1.5,-1.5),"control_size":Vector2(3.,3.),"outer_rect":Vector4(-1.5,-1.5,3.,3.),"inner_rect":Vector4(-.1,-.1,.2,.2),"clip_enabled":false,"medium_ring":false,"lawn_enabled125":false,"surface_wetness":0.}
 var receipts:Array=[]
 for micro in [false,true]:
  props["micro_patch"]=micro
  var sets:Array=[]
  for source in [old,candidate]:
   var mat:=ShaderMaterial.new();mat.shader=source
   for k in props:mat.set_shader_parameter(k,props[k])
   node.material_override=mat
   for j in range(6):await RenderingServer.frame_post_draw
   var pic:=root.get_texture().get_image();assert(pic and pic.get_size().x>0)
   sets.append(pic.get_data())
  assert(sets[0]==sets[1],"tiny real dry shader old/candidate mismatch")
  (node.material_override as ShaderMaterial).set_shader_parameter("surface_wetness",1.)
  for j in range(6):await RenderingServer.frame_post_draw
  var wet:=root.get_texture().get_image().get_data();assert(wet!=sets[1],"tiny actual wet candidate no response")
  receipts.append({"micro":micro,"pixel_bytes":sets[0].size(),"dry_sha256":sets[0].hex_encode().sha256_text(),"candidate_dry_exact":true,"wet_pixels_differ":true})
 var f:=FileAccess.open(OS.get_environment("CAL_OUT")+"/candidate-shader-compiler.json",FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native_renderer":RenderingServer.get_current_rendering_method(),"actual_compile_and_dry_parity":true,"synthetic_maps_only":true,"no_world_visual_acceptance":true,"receipts":receipts}));f.close()
 scene.free();print("A151_WET_CANDIDATE_NATIVE_SHADER_COMPILE_PASS")
