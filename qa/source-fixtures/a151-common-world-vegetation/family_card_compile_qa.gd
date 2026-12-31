extends SceneTree
# Source-card compiler only, no game/visual acceptance. Exact generated payload.
func _initialize()->void:call_deferred("go")
func go()->void:
 assert(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility")
 var root3:=Node3D.new();root.add_child(root3)
 var cam:=Camera3D.new();cam.current=true;root3.add_child(cam)
 cam.position=Vector3(0.,1.2,5.);cam.look_at(Vector3(0.,1.2,0.))
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.06,.06,.06);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.5;root3.add_child(env)
 var sun:=DirectionalLight3D.new();sun.light_energy=.7;sun.rotation_degrees=Vector3(-30.,30.,0.);root3.add_child(sun)
 var path:="res://assets/generated/tree-a26-family-qa/island_tree_02/"
 var sh:Shader=load("res://family_card_world_light_v1.gdshader")
 assert(sh and FileAccess.get_sha256(sh.resource_path)=="5d945bacec049e04ce9831ed5881175ef8c0d844ff54f3cc5efba243730442a0")
 var m:=ShaderMaterial.new();m.shader=sh
 var refl:=load(path+"reflectance-0.png") as Texture2D;assert(refl)
 m.set_shader_parameter("reflectance",refl)
 for row in [["rg","view_relative_normal"],["rough","physical_roughness"],["weights","material_weights"]]:
  var im:=load(path+"explicit-"+row[0]+"-0-lossless.res") as Image
  assert(im and im.get_width()==1024 and im.get_mipmap_count()==10)
  var tex:=ImageTexture.create_from_image(im)
  assert(tex.get_image().get_data()==im.get_data())
  m.set_shader_parameter(row[1],tex)
 # Compile the exact C-owner marker clone in the same six native frames,
 # using the same generic owner-mask implementation as the actual stage.
 var addon:=load("res://vegetation_light_qa.gd").new() as Node
 var marker:ShaderMaterial=addon.shader_clone({"material":m,"category":"island_far_other"},true)
 assert(marker and marker.shader!=sh and m.shader==sh)
 for k in ["reflectance","view_relative_normal","physical_roughness","material_weights","source_angle","alpha_cut","alpha_edge"]:
  assert(marker.get_shader_parameter(k)==m.get_shader_parameter(k),"C marker changed source "+k)
 for alpha in ["ALPHA=alb.a;","ALPHA_SCISSOR_THRESHOLD=alpha_cut;","ALPHA_ANTIALIASING_EDGE=alpha_edge;","ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(reflectance,0));"]:
  assert(alpha in sh.code and alpha in marker.shader.code)
 var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(2.4,2.4);n.mesh=q;n.position=Vector3(-1.5,1.2,0.);n.material_override=m;root3.add_child(n)
 var mn:=MeshInstance3D.new();mn.mesh=q;mn.position=Vector3(1.5,1.2,0.);mn.material_override=marker;root3.add_child(mn)
 for i in range(6):await RenderingServer.frame_post_draw
 var raster:=root.get_texture().get_image();assert(raster and raster.get_size()==Vector2i(640,480))
 var out:=OS.get_environment("VEG_CAL_OUT");assert(not out.is_empty())
 assert(raster.save_png(out.path_join("actual-family-card-compiler.png"))==OK)
 var first:=raster.get_pixel(0,0);var changed:int=0;var source_pixels:int=0;var marker_pixels:int=0
 for y in range(480):
  for x in range(640):
   if raster.get_pixel(x,y)!=first:
    changed+=1
    if x<320:source_pixels+=1
    else:marker_pixels+=1
 assert(changed>=1000 and source_pixels>=500 and marker_pixels>=500,"No actual source card or C-owner marker draw")
 var f:=FileAccess.open(out.path_join("actual-family-card-compiler.json"),FileAccess.WRITE);assert(f)
 f.store_string(JSON.stringify({"shader_path":sh.resource_path,"shader_sha256":FileAccess.get_sha256(sh.resource_path),"native_backend":RenderingServer.get_current_rendering_method(),"actual_draw_nonbackground_pixels":changed,"source_card_pixels":source_pixels,"C_marker_pixels":marker_pixels,"shared_exact_alpha_parameters":true,"C_marker_clone_sha256":marker.shader.code.sha256_text(),"source_view":"island_tree_02/0","gameplay_claim":false,"visual_acceptance":false},"\t"));f.close()
 addon.free();root3.free();print("FAMILY_CARD_SOURCE_ACTUAL_NATIVE_COMPILER_PASS");quit()
