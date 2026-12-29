extends Node3D
## Tiny native sky-only raster fixture. NOT world evidence. Uses exact staged
## four HDR photo inputs, same Compatibility Filmic sky material, two known
## world camera bearings, explicit synthetic uniforms from nominated weather
## categories. Actual production clock and scene are tested by separate QA.
const Probe134=preload("res://sky_a134_ab_probe.gd")
var p:=Probe134.new()
var m:=ShaderMaterial.new()
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var camera:=Camera3D.new()
var rows:Array=[]
var out:String
func _ready()->void:
 call_deferred("run")
func photo(path:String)->Texture2D:
 var t:=load(path) as Texture2D;assert(t and t.get_width()>0);return t
func pair(tag:String,cloud:float,day:float,rain:float,ratio:float,look:Vector3)->void:
 camera.look_at(look,Vector3.UP)
 m.set_shader_parameter("cloud_mix",cloud);m.set_shader_parameter("daylight",day);m.set_shader_parameter("rain_amount",rain);m.set_shader_parameter("sky_irradiance_ratio",ratio)
 m.set_shader_parameter("solar_disk_visibility",0. if day==0. else 1.-cloud);m.set_shader_parameter("twilight",0.)
 var d:=p.uniforms(m);var lighting:=p.lighting(env,sun)
 var pose:=camera.global_transform
 for entry in [{"path":Probe134.ORIGINAL,"suffix":"before"},{"path":Probe134.CANDIDATE,"suffix":"after"}]:
  p.set_shader(m,entry.path,d)
  for i in range(12):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();assert(im and not im.is_empty() and im.save_png(out.path_join(tag+"-"+entry.suffix+".png"))==OK)
  assert(camera.global_transform==pose and p.uniforms(m)==d and p.lighting(env,sun)==lighting)
 p.set_shader(m,Probe134.ORIGINAL,d);rows.append({"tag":tag,"camera":str(pose),"uniforms":p.serial(d),"lighting":lighting,"restored":true})
 print("A134_TINY_CAPTURE ",tag)
func run()->void:
 assert(DisplayServer.get_name()!="headless")
 out=OS.get_environment("ELY_A134_OUT");assert(not out.is_empty());DirAccess.make_dir_recursive_absolute(out)
 m.shader=load(Probe134.ORIGINAL) as Shader;assert(m.shader.code.sha256_text()==Probe134.ORIGINAL_SHA)
 m.set_shader_parameter("clear_panorama",photo("res://assets/generated/world/sky.hdr"))
 m.set_shader_parameter("cloudy_panorama",photo("res://assets/generated/lighting/overcast_soil.hdr"))
 m.set_shader_parameter("photo_clear",photo("res://assets/generated/sky-a121r2/qwantani_noon_diffuse_repaired.hdr"))
 m.set_shader_parameter("photo_sparse",photo("res://assets/generated/sky-a121r2/kloofendal_48d_partly_cloudy_puresky.hdr"))
 m.set_shader_parameter("solar_direction",Vector3(.039038,.932437,-.359218))
 m.set_shader_parameter("solar_anchor_u",.01722834);m.set_shader_parameter("cloud_drift_u",0.)
 var sky:=Sky.new();sky.sky_material=m;sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL;sky.radiance_size=Sky.RADIANCE_SIZE_128
 env.background_mode=Environment.BG_SKY;env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_energy=.56;env.ambient_light_color=Color("#dbe6df");env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var world:=WorldEnvironment.new();world.environment=env;add_child(world);add_child(sun);add_child(camera);camera.current=true;camera.fov=75.
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X
 await pair("clear-nw-courtyard",.135,1.,0.,.826187593,Vector3(-.371391,0.,-.928477))
 await pair("clear-sw-mango",.135,1.,0.,.826187593,Vector3(-6.6,1.2,5.6))
 await pair("overcast-sw",.975,1.,.0,.53,Vector3(-6.6,1.2,5.6))
 await pair("night-sw",.98,0.,0.,1.,Vector3(-6.6,1.2,5.6))
 var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"actual_world":false,"tiny_native_shader_raster":true,"synthetic_uniforms":true,"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),"rows":rows},"\t"));f.close()
 print("A134_TINY_NATIVE_AB_CAPTURED ",rows.size());get_tree().quit(0)
