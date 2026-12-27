extends Node3D
# Independent visual inspection of actual source mesh tiers and motion clips.
var camera:Camera3D
var actor:Node3D
var rig:Skeleton3D
var animator:AnimationPlayer
var result:Dictionary={}
var out:String
var floor:MeshInstance3D
var variant:String
func _ready()->void:
 variant="detail" if "--a28-detail" in OS.get_cmdline_user_args() else "baseline" if "--a28-baseline" in OS.get_cmdline_user_args() else "eco"
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/avatar-a28/"+variant);DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#788b86");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e4e0d7");env.ambient_light_energy=.56;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 if RenderingServer.get_current_rendering_method()=="forward_plus":env.ssao_enabled=true;env.ssao_radius=.3;env.ssao_intensity=.8
 var world:=WorldEnvironment.new();world.environment=env;add_child(world)
 for light in [[Vector3(-43,-28,0),Color("#fff4e4"),.65,true],[Vector3(-25,151,0),Color("#d7e7f1"),.22,false]]:
  var sun:=DirectionalLight3D.new();sun.rotation_degrees=light[0];sun.light_color=light[1];sun.light_energy=light[2];sun.shadow_enabled=light[3];sun.directional_shadow_max_distance=6.;sun.light_angular_distance=2.;add_child(sun)
 floor=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(8,8);floor.mesh=plane;floor.position.y=-.004;var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#727d72");mat.roughness=.94;floor.material_override=mat;add_child(floor)
 get_viewport().msaa_3d=Viewport.MSAA_4X
 var path:String="res://assets/generated/human-candidates/farmer-adult-asian-animated.glb" if variant=="baseline" else "res://assets/generated/human-a28/farmer-a28-"+variant+".glb"
 var src:=load(path) as PackedScene;assert(src!=null);actor=src.instantiate() as Node3D;add_child(actor);rig=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;animator=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 assert(rig.get_bone_count()==163)
 var tri:int=0;var count:int=0
 for n in actor.find_children("*","MeshInstance3D",true,false):
  var mesh:=n as MeshInstance3D;assert(mesh.skin!=null);count+=1
  for i in range(mesh.mesh.get_surface_count()):
   var arrays:Array=mesh.mesh.surface_get_arrays(i);tri+=arrays[Mesh.ARRAY_INDEX].size()/3
   var m:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
   if m:
    m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if "Human skin" in m.resource_name and variant!="baseline":
     m.roughness=.55;m.metallic_specular=.24
     if RenderingServer.get_current_rendering_method()=="forward_plus":m.subsurf_scatter_enabled=true;m.subsurf_scatter_skin_mode=true;m.subsurf_scatter_strength=.22
    if "hair" in m.resource_name.to_lower() or "eyelash" in m.resource_name.to_lower() or "eyebrow" in m.resource_name.to_lower():m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.25
 camera=Camera3D.new();camera.fov=39.;camera.near=.015;camera.far=30.;add_child(camera);camera.make_current()
 result={"variant":variant,"source":path,"bones":rig.get_bone_count(),"triangles":tri,"skinned_meshes":count,"renderer":RenderingServer.get_current_rendering_method(),"frames":[]}
 call_deferred("review")
func set_pose(clip:String,fraction:float)->void:
 assert(animator.has_animation(clip));animator.play(clip);animator.pause();animator.seek(animator.get_animation(clip).length*fraction,true)
 for i in range(3):await get_tree().process_frame
func capture(name:String,clip:String,fraction:float,eye:Vector3,target:Vector3)->void:
 await set_pose(clip,fraction);camera.position=eye;camera.look_at(target)
 var a:=rig.get_bone_global_pose(rig.find_bone("foot.L")).origin;var b:=rig.get_bone_global_pose(rig.find_bone("foot.R")).origin;var width:float=absf(a.x-b.x)
 if variant!="baseline" and clip=="Idle":assert(width>.20 and width<.35,"natural standing width")
 var frame:Dictionary={"name":name,"clip":clip,"fraction":fraction,"actual_ankle_width_m":width,"ankles":[[a.x,a.y,a.z],[b.x,b.y,b.z]]}
 if DisplayServer.get_name()!="headless":
  for i in range(7):await RenderingServer.frame_post_draw
  var shot:=get_viewport().get_texture().get_image();assert(shot.save_png(out.path_join(name+".png"))==OK);frame.size=[shot.get_width(),shot.get_height()]
 result.frames.append(frame)
func review()->void:
 await capture("01-idle-front","Idle",.2,Vector3(0,1.0,-3.05),Vector3(0,.89,0))
 await capture("02-idle-side","Idle",.4,Vector3(3.05,1.02,0),Vector3(0,.89,0))
 await capture("03-idle-back","Idle",.6,Vector3(0,1.0,3.05),Vector3(0,.89,0))
 await capture("04-face","Idle",.2,Vector3(-.26,1.60,-.66),Vector3(0,1.56,0))
 await capture("05-cloth","Idle",.3,Vector3(-.45,1.15,-1.15),Vector3(0,1.02,0))
 await capture("06-feet","Idle",.4,Vector3(.28,.32,-.90),Vector3(0,.14,0))
 for i in range(4):await capture("07-walk-%d"%i,"Walk",float(i)*.25,Vector3(2.65,1.02,-1.45),Vector3(0,.89,0))
 for i in range(4):await capture("08-jog-%d"%i,"Jog",float(i)*.25,Vector3(2.65,1.02,-1.45),Vector3(0,.89,0))
 await capture("09-interact","Interact",.5,Vector3(2.5,1.06,-1.8),Vector3(0,.94,0))
 await capture("10-pickup","Pickup",.5,Vector3(2.5,1.06,-1.8),Vector3(0,.94,0))
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("HUMAN_A28_NATIVE_REVIEW_OK ",variant," frames=",result.frames.size()," triangles=",result.triangles);get_tree().quit()
