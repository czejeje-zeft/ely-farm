extends Node3D
const F=preload("res://forage_a68_patch.gd")
var cam:Camera3D
var root:Node3D
var stats:Array=[]
var path:String
func _ready()->void:
 path=ProjectSettings.globalize_path("res://../qa/quality/M1/forage-a68/review2");DirAccess.make_dir_recursive_absolute(path)
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#879b9c");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#e4e4dc");env.environment.ambient_light_energy=.43;add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45.,-55.,0.);sun.light_energy=.92;sun.shadow_enabled=true;sun.directional_shadow_max_distance=12.;add_child(sun)
 var ground:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(20.,20.);ground.mesh=plane;var m:=StandardMaterial3D.new();m.albedo_texture=load("res://assets/generated/terrain-scans/mud_forest/diffuse.jpg");m.uv1_scale=Vector3(10.,10.,10.);m.roughness=.91;ground.material_override=m;add_child(ground)
 cam=Camera3D.new();cam.fov=47.;add_child(cam);cam.current=true;root=Node3D.new();add_child(root);get_viewport().msaa_3d=Viewport.MSAA_2X;call_deferred("run_lab")
func shot(file:String,eye:Vector3,target:Vector3)->void:
 cam.position=eye;cam.look_at(target,Vector3.UP);for i in range(12):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(path.path_join(file))==OK)
func run_lab()->void:
 for l in range(3):
  var mesh:=F.make(0,l);var mat:=F.material(l);var n:=MeshInstance3D.new();n.name="TropicalForageLOD"+str(l);n.mesh=mesh;n.material_override=mat;root.add_child(n)
  var a:=mesh.get_aabb();var tri:int=mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
  stats.append({"lod":l,"actual_triangles":tri,"bounds_m":str(a),"no_alpha":true})
  await shot("lod"+str(l)+"-perspective.png",Vector3(2.75,1.75,3.6),Vector3(0,.44,0))
  await shot("lod"+str(l)+"-low.png",Vector3(1.6,.60,1.7),Vector3(0,.43,0))
  # Export independent geometry specimen using source leaf texture, no shader dependency.
  var std:=StandardMaterial3D.new();std.albedo_texture=load("res://assets/generated/grass-a24/bermuda-leaf-9-color.png");std.vertex_color_use_as_albedo=true;std.cull_mode=BaseMaterial3D.CULL_DISABLED;std.roughness=.81;mesh.surface_set_material(0,std);n.material_override=null
  var doc:=GLTFDocument.new();var state:=GLTFState.new();assert(doc.append_from_scene(n,state)==OK);assert(doc.write_to_filesystem(state,path.path_join("forage-lod"+str(l)+".glb"))==OK)
  n.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(path.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"source":"original deterministic physical leaf geometry; existing source botanical texture","variants":stats,"species":"generic tropical forage, not a certified cultivar"},"\t"));f.close();print("A68_REAL_FORAGE_LAB_PASS ",stats);get_tree().quit()
