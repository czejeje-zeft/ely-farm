extends Node3D
var out:String
var camera:Camera3D
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/grass-a24/specimens");DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#a3afa1");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#d5e1d0");env.ambient_light_energy=.45;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var world:=WorldEnvironment.new();world.environment=env;add_child(world);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-50,-45,0);sun.light_energy=.63;sun.shadow_enabled=true;sun.directional_shadow_max_distance=2.;add_child(sun)
 var mesh:=PlaneMesh.new();mesh.size=Vector2(3,3);var g:=MeshInstance3D.new();g.mesh=mesh;var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#726a4c");mat.roughness=.96;g.material_override=mat;add_child(g)
 camera=Camera3D.new();camera.near=.005;camera.fov=46.;add_child(camera);camera.make_current();call_deferred("test")
func test()->void:
 var report:Dictionary={}
 for high in [false,true]:
  var b:=GrassA24Field.new();b.high=high
  for v in range(2):
   for lod in range(3):
    if high and lod>0:continue
    var n:=MeshInstance3D.new();n.mesh=b.tile_mesh(v,lod);add_child(n);var key:="tile-%d-lod%d-%s"%[v,lod,"detail" if high else "eco"];report[key]=b.mesh_stats["%d-%d"%[v,lod]]
    for a in [["quarter",Vector3(.55,.28,.68),Vector3(0,.037,0)],["grazing",Vector3(.17,.09,.41),Vector3(0,.04,-.06)],["macro",Vector3(.05,.047,.18),Vector3(0,.032,.02)]]:
     camera.position=a[1];camera.look_at(a[2]);for i in range(8):await RenderingServer.frame_post_draw
     assert(get_viewport().get_texture().get_image().save_png(out.path_join(key+"-"+a[0]+".png"))==OK)
    n.queue_free();await get_tree().process_frame
  b.free()
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close();print("GRASS_A24_SPECIMENS_OK ",report.size());get_tree().quit()
