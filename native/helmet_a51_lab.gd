extends Node3D
var camera:Camera3D
var object:Node3D
var out:String
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M4/helmet-a51/native");DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();var sky:=Sky.new();var pano:=PanoramaSkyMaterial.new();pano.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");sky.sky_material=pano;env.sky=sky;env.background_mode=Environment.BG_SKY;env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;env.ambient_light_energy=.8;var w:=WorldEnvironment.new();w.environment=env;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48,-35,0);sun.light_energy=.8;sun.shadow_enabled=true;add_child(sun)
 object=Node3D.new();add_child(object);var m:Node3D=(load("res://assets/generated/helmet-a51/black-motorcycle-helmet.glb") as PackedScene).instantiate();object.add_child(m);var b:=bounds(object);var sc:float=.31/b.size.y;object.scale=Vector3.ONE*sc;object.position=-Vector3(b.get_center().x,b.position.y,b.get_center().z)*sc
 var floor_node:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(3,3);var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#777b80");mat.roughness=.88;plane.material=mat;floor_node.mesh=plane;floor_node.position.y=-.003;add_child(floor_node)
 camera=Camera3D.new();camera.fov=35;camera.near=.015;add_child(camera);camera.make_current();call_deferred("review")
func bounds(n:Node3D)->AABB:
 var first:=true;var b:AABB
 for child in n.find_children("*","MeshInstance3D",true,false):
  if not child.mesh:continue
  var a:AABB=child.global_transform*child.mesh.get_aabb()
  if first:b=a;first=false
  else:b=b.merge(a)
 assert(not first);return b
func review()->void:
 assert(DisplayServer.get_name()!="headless")
 for rec in [["plus-z",Vector3(.22,.25,.78)],["minus-z",Vector3(.22,.25,-.78)],["side",Vector3(.80,.21,0)],["underside",Vector3(.22,.035,.62)]]:
  camera.position=rec[1];camera.look_at(Vector3(0,.155,0));for i in range(15):await RenderingServer.frame_post_draw
  assert(get_viewport().get_texture().get_image().save_png(out.path_join(rec[0]+".png"))==OK)
 var b:=bounds(object);var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"scaled_dimensions_m":[b.size.x,b.size.y,b.size.z],"not_certified_safety_gear":true},"\t"));f.close();print("A51_HELMET_SPECIMEN_OK ",b.size);get_tree().quit()
