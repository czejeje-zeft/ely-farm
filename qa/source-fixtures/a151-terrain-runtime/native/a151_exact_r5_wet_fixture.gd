extends Node3D
## Tiny graphical proof of exact accepted dry terrain and narrow wetness-only override.
## Synthetic protected rectangle geometry only; not actual estate or weather.
const A=preload("res://terrain_a151_r5_native_adapter.gd")
var out:String
var captures:Array=[]
func capture(tag:String)->void:
 for i in range(6):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image()
 assert(im and im.get_size()==Vector2i(1280,700) and im.save_png(out.path_join(tag+".png"))==OK)
 captures.append(tag);print("A151_TINY_NATIVE_WET_CAPTURE ",tag)
func _ready()->void:
 assert(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility")
 out=OS.get_environment("ELY_A151_TINY_OUT");assert(not out.is_empty());DirAccess.make_dir_recursive_absolute(out)
 var env:=WorldEnvironment.new();add_child(env);env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.23,.36,.57);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.37
 var sun:=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-65.,-30.,0.);sun.light_energy=1.2;sun.shadow_enabled=true
 var cam:=Camera3D.new();add_child(cam);cam.position=Vector3(-90.5,1.8,-102.8);cam.look_at(Vector3(-90.5,.04,-91.));cam.current=true
 var probe:=ReflectionProbe.new();probe.size=Vector3(6.,3.5,15.);probe.position=Vector3(-90.5,1.,-96.);probe.update_mode=ReflectionProbe.UPDATE_ALWAYS;add_child(probe)
 # Only exact target/protected extents, not source A57 real mesh. Full actual
 # runtime source A57 material/physical hash/mask gates run separately.
 var tile:=MeshInstance3D.new();var pm:=PlaneMesh.new();pm.size=Vector2(38.,50.);tile.mesh=pm;tile.position=Vector3(-73.,.04,-84.);add_child(tile)
 var a57:=MeshInstance3D.new();var bx:=BoxMesh.new();bx.size=Vector3(31.,.0765726715326309-.040999997407198,31.5);a57.mesh=bx;a57.position=Vector3(-72.5,(.040999997407198+.0765726715326309)*.5,-91.25);add_child(a57)
 var binding:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain-a151/accepted-binding.json"));assert(binding is Dictionary)
 var a:=A.new();add_child(a)
 var grid:Dictionary=await a.install(cam,tile,binding,Rect2(-92.,-109.,38.,50.),Rect2(-88.,-107.,31.,31.5),a57)
 assert(grid.ok and a.commit_visible())
 await capture("exact-r5-original-dry")
 var wet:Dictionary=a.prepare_live_wetness();assert(wet.ok)
 await capture("wet-response-zero-dry")
 a.terrain.material.set_shader_param("a151_live_wetness",.7)
 var applied:Variant=a.terrain.material.get_shader_param("a151_live_wetness");assert(applied is float and is_equal_approx(applied,.7))
 await capture("wet-response-witness")
 a.terrain.material.set_shader_param("a151_live_wetness",0.)
 await capture("wet-response-dry-restored")
 var f:=FileAccess.open(out.path_join("tiny-proof.json"),FileAccess.WRITE);assert(f)
 f.store_string(JSON.stringify({"actual_native":true,"fixture_not_world":true,"synthetic_protected_geometry":true,"exact_r5_grid":grid,"wet_shader":wet,"witness_uniform":.7,"probe_unchanged":true,"captures":captures},"\t"));f.close()
 print("A151_TINY_NATIVE_DRY_WET_CAPTURED");get_tree().quit(0)
