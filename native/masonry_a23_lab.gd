extends Node3D
var metrics:Dictionary={}
var cam:Camera3D
var out:String
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/courtyard-a23/masonry");DirAccess.make_dir_recursive_absolute(out)
 var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#9da8a2");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d7e1d7");e.ambient_light_energy=.49;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=e;add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-26,-58,0);sun.shadow_enabled=true;sun.light_energy=.57;add_child(sun)
 cam=Camera3D.new();cam.fov=46;cam.near=.01;add_child(cam);cam.make_current()
 call_deferred("test")
func test()->void:
 for tier in ["eco","detail"]:
  var m:=MasonryA23.new();var n:=MeshInstance3D.new();n.mesh=m.column(.30,.25,2.84,tier=="detail");n.position.y=1.42;add_child(n)
  var box:=BoxMesh.new();box.size=Vector3(.30,2.84,.25);var base:=MeshInstance3D.new();base.mesh=box;base.material_override=m.material;base.position=n.position;add_child(base)
  metrics[tier]=m.last_stats
  for a in [["whole",Vector3(3.2,1.70,2.65),Vector3(0,1.45,0)],["grazing",Vector3(.385,1.44,1.23),Vector3(0,1.36,.08)],["macro",Vector3(.32,1.5,.40),Vector3(0,1.48,.10)]]:
   cam.position=a[1];cam.look_at(a[2])
   for i in range(12):await RenderingServer.frame_post_draw
   assert(get_viewport().get_texture().get_image().save_png(out.path_join(tier+"-"+a[0]+".png"))==OK)
  n.queue_free();base.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(metrics,"\t"));f.close();print("MASONRY_A23_ROUTE_OK ",metrics);get_tree().quit()
