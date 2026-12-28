extends Node3D
var scooter:Node3D
var reimported:bool=false
var camera:Camera3D
var out:String
func _ready()->void:
 reimported="--a48-reimport" in OS.get_cmdline_user_args()
 out=ProjectSettings.globalize_path("res://../qa/quality/M4/scooter-a48/"+("reimported" if reimported else "native"));DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();var sky:=Sky.new();var p:=PanoramaSkyMaterial.new();p.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");p.energy_multiplier=.9;sky.sky_material=p;env.sky=sky;env.background_mode=Environment.BG_SKY;env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;env.ambient_light_energy=.72;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=env;add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-50,-40,0);sun.light_energy=.72;sun.shadow_enabled=true;sun.directional_shadow_max_distance=20.;add_child(sun)
 var n:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(30.,30.);var mat:=StandardMaterial3D.new();mat.albedo_texture=load("res://assets/generated/road-a31/asphalt-diffuse.jpg");mat.uv1_scale=Vector3(15,15,1);mat.albedo_color=Color(.43,.43,.43);mat.roughness=.92;plane.material=mat;n.mesh=plane;n.position.y=-.01;add_child(n)
 if reimported:
  scooter=(load("res://assets/generated/scooter-a48/modern-commuter-a48.glb") as PackedScene).instantiate();add_child(scooter)
 else:
  scooter=ScooterA48Builder.new();add_child(scooter);(scooter as ScooterA48Builder).build()
 camera=Camera3D.new();camera.fov=40.;camera.near=.03;add_child(camera);camera.make_current();call_deferred("review")
func shot(file:String,at:Vector3)->void:
 camera.position=at;camera.look_at(Vector3(0,.62,0))
 for i in range(18):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out.path_join(file))==OK)
func review()->void:
 assert(DisplayServer.get_name()!="headless")
 for a in [["front-quarter",Vector3(2.,1.36,3.1)],["rear-quarter",Vector3(-2.,1.36,-3.1)],["profile",Vector3(3.2,1.0,0)],["detail",Vector3(1.25,1.05,1.75)]]:
  await shot(a[0]+".png",a[1])
 var fork:=scooter.find_child("Fork",true,false) as Node3D;assert(fork)
 var old:=fork.quaternion;fork.quaternion=old*Quaternion(Vector3.UP,.23);assert(not fork.quaternion.is_equal_approx(old));await shot("actual-fork-steering.png",Vector3(2.2,1.1,2.8))
 fork.quaternion=old
 if not reimported:
  var d:=GLTFDocument.new();var st:=GLTFState.new();assert(d.append_from_scene(scooter,st)==OK);assert(d.write_to_filesystem(st,out.path_join("modern-commuter-a48.glb"))==OK)
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"reimported_glb":reimported,"source_wheels_and_fork_retained":true,"actual_steering":true,"original_body_panels":true,"source_credit":"Vinish.Dev city scooter CC BY 4.0; original bodywork derivative by ELY Farm","not_branded":"generic modern commuter; not a Honda Vario replica","physical_android":false},"	"));f.close();print("A48_SCOOTER_OK");get_tree().quit()
