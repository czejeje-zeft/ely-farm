extends Node3D
var cam:Camera3D
var output:String
func _ready()->void:
 assert(DisplayServer.get_name()!="headless");output=ProjectSettings.globalize_path("res://../qa/quality/M1/sofa-a54/native");DirAccess.make_dir_recursive_absolute(output)
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#78807e");var sky:=Sky.new();var sk:=PanoramaSkyMaterial.new();sk.panorama=load("res://assets/generated/sky-a54/kloppenheim_03_puresky.hdr");sk.energy_multiplier=.45;sky.sky_material=sk;sky.radiance_size=Sky.RADIANCE_SIZE_128;env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#eeeeea");env.ambient_light_energy=.40;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;var world:=WorldEnvironment.new();world.environment=env;add_child(world)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38.,-45.,0.);sun.light_energy=.58;sun.light_color=Color("#fff3e1");sun.shadow_enabled=true;sun.shadow_blur=1.6;sun.directional_shadow_max_distance=9.;add_child(sun)
 var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-12.,115.,0.);fill.light_energy=.19;fill.light_color=Color("#dde8ec");add_child(fill)
 var floor:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=Vector3(8.,.075,8.);var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#c6b49a");mat.roughness=.75;mat.albedo_texture=load("res://assets/generated/house-a15/materials/wood_floor/diffuse.jpg");mat.normal_enabled=true;mat.normal_texture=load("res://assets/generated/house-a15/materials/wood_floor/nor_gl.jpg");mat.uv1_triplanar=true;mat.uv1_world_triplanar=true;mat.uv1_scale=Vector3.ONE*.75;b.material=mat;floor.mesh=b;floor.position.y=-.05;add_child(floor)
 cam=Camera3D.new();cam.near=.025;cam.fov=36.;add_child(cam);cam.make_current();get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X;call_deferred("review")
func review()->void:
 var proof:Array=[];var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/sofa-a54/manifest.json"))
 for variant in ["high","lod1"]:
  var file:String=info.file if variant=="high" else info.lod_file;var model:Node3D=(load("res://assets/generated/sofa-a54/"+file) as PackedScene).instantiate();add_child(model);var bounds:AABB;var first:=true;var triangles:int=0
  for n in model.find_children("*","MeshInstance3D",true,false):
   var a:AABB=n.global_transform*n.mesh.get_aabb();bounds=a if first else bounds.merge(a);first=false
   for i in range(n.mesh.get_surface_count()):triangles+=n.mesh.surface_get_array_index_len(i)/3
  var shots:Array=[];for a in [["quarter",Vector3(2.95,1.35,3.55),Vector3(0,.46,0)],["front",Vector3(.0,1.20,3.95),Vector3(0,.48,.02)],["cushion-close",Vector3(.5,1.16,1.36),Vector3(.28,.54,.02)],["back",Vector3(-2.95,1.6,-3.8),Vector3(0,.48,0)]]:
   cam.position=a[1];cam.look_at(a[2]);await RenderingServer.frame_post_draw;for j in range(14):await RenderingServer.frame_post_draw
   var shot:String=variant+"-"+a[0]+".png";assert(get_viewport().get_texture().get_image().save_png(output.path_join(shot))==OK);shots.append(shot)
  proof.append({"variant":variant,"dimensions_m":[bounds.size.x,bounds.size.y,bounds.size.z],"triangles":triangles,"images":shots,"rendered":true});model.queue_free();await get_tree().process_frame
 var out:=FileAccess.open(output.path_join("specimens.json"),FileAccess.WRITE);out.store_string(JSON.stringify(proof,"\t"));out.close();print("A54_SOFA_NATIVE_OK ",proof);get_tree().quit()
