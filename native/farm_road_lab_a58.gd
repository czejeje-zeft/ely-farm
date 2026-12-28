extends Node3D
const Road=preload("res://farm_road_a58.gd")
var road:FarmRoadA58
var old:MeshInstance3D
var camera:Camera3D
var p:String
func _ready()->void:
 var e:=WorldEnvironment.new();var env:=Environment.new();e.environment=env;env.background_mode=Environment.BG_COLOR;env.background_color=Color("#b9cad7");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e7e9e4");env.ambient_light_energy=.36;add_child(e);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-45,0);sun.light_energy=.72;sun.shadow_enabled=true;add_child(sun);camera=Camera3D.new();camera.current=true;camera.fov=62.;add_child(camera)
 var oldmat:=StandardMaterial3D.new();oldmat.albedo_texture=load("res://assets/generated/terrain-scans/mud_forest/diffuse.jpg");oldmat.normal_enabled=true;oldmat.normal_texture=load("res://assets/generated/terrain-scans/mud_forest/nor_gl.jpg");oldmat.normal_scale=.65;oldmat.roughness=.91;oldmat.uv1_triplanar=true;oldmat.uv1_world_triplanar=true;oldmat.uv1_scale=Vector3.ONE*.5;old=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(5.99,17.99);old.mesh=plane;old.material_override=oldmat;old.position=Vector3(3.,.04,9.);add_child(old)
 road=Road.new();add_child(road);var m:=StandardMaterial3D.new();m.albedo_texture=load("res://assets/generated/ground-a58/gravel_road/diffuse.jpg");m.normal_enabled=true;m.normal_texture=load("res://assets/generated/ground-a58/gravel_road/normal.jpg");m.normal_scale=.86;m.roughness_texture=load("res://assets/generated/ground-a58/gravel_road/roughness.jpg");m.roughness=.9;m.ao_enabled=true;m.ao_texture=load("res://assets/generated/ground-a58/gravel_road/ao.jpg");m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;road.build(m,true,[Rect2(0,0,6,18)],Vector2.ZERO);road.hide()
 p=ProjectSettings.globalize_path("res://../qa/quality/M1/road-a58/"+RenderingServer.get_current_rendering_method());DirAccess.make_dir_recursive_absolute(p);call_deferred("test")
func shots(tag:String)->void:
 var i:int=0;for view in [[Vector3(3.,1.65,1.2),Vector3(3.,.12,10.)],[Vector3(1.4,.36,6.1),Vector3(2.0,.06,8.2)],[Vector3(4.55,.75,7.25),Vector3(3.0,.08,9.)]]:
  camera.position=view[0];camera.look_at(view[1],Vector3.UP);for j in range(35):await RenderingServer.frame_post_draw
  assert(get_viewport().get_texture().get_image().save_png(p.path_join(tag+"-"+str(i)+".png"))==OK);i+=1
func test()->void:
 await shots("before");old.hide();road.show();await shots("after");var f:=FileAccess.open(p.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"samples":6,"road":road.proof()},"\t"));f.close();print("A58_ROAD_LAB_PASS ",road.proof());get_tree().quit()
