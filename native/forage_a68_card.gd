extends Node3D
const F=preload("res://forage_a68_patch.gd")
func _ready()->void:
 get_viewport().transparent_bg=true;get_viewport().msaa_3d=Viewport.MSAA_2X
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_CLEAR_COLOR;env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#e1e6db");env.environment.ambient_light_energy=.50;add_child(env)
 var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-48.,-42.,0.);light.light_energy=.80;add_child(light)
 var mesh:=F.make(0,1);var node:=MeshInstance3D.new();node.mesh=mesh;node.material_override=F.material(1,true);node.material_override.set_shader_parameter("wind_strength",0.);add_child(node)
 var a:=mesh.get_aabb();var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=3.1;add_child(cam);cam.current=true
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M1/forage-a68/review3");DirAccess.make_dir_recursive_absolute(out)
 for side in ["front","side"]:
  cam.position=a.get_center()+(Vector3(0.,0.,5.) if side=="front" else Vector3(5.,0.,0.));cam.look_at(a.get_center(),Vector3.UP)
  for i in range(16):await RenderingServer.frame_post_draw
  assert(get_viewport().get_texture().get_image().save_png(out.path_join("card-"+side+".png"))==OK)
 print("A68_ACTUAL_CARD_RENDER_PASS");get_tree().quit()
