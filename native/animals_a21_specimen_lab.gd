extends Node3D
var cam:Camera3D
var output:String
var metrics:Dictionary={}
func _ready()->void:
 output=ProjectSettings.globalize_path("res://../qa/quality/M1/animals-a21/specimens");DirAccess.make_dir_recursive_absolute(output)
 get_viewport().msaa_3d=Viewport.MSAA_4X
 var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#a5aaa3")
 var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.9;sky.sky_material=pm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e2e9e0");e.ambient_light_energy=.50;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=e;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-57,-35,0);sun.light_energy=.62;sun.light_color=Color("#fff0df");sun.shadow_enabled=true;sun.directional_shadow_max_distance=15;add_child(sun)
 var base:=MeshInstance3D.new();var pl:=PlaneMesh.new();pl.size=Vector2(12,12);base.mesh=pl;base.position.y=-.004
 var soil:=StandardMaterial3D.new();soil.albedo_texture=load("res://assets/generated/crop-a16/gravel_ground_01-diffuse.jpg");soil.normal_enabled=true;soil.normal_texture=load("res://assets/generated/crop-a16/gravel_ground_01-nor_gl.jpg");soil.normal_scale=.35;soil.albedo_color=Color("#aaa69c");soil.roughness=.93;soil.uv1_scale=Vector3(4.0,4.0,4.0);base.material_override=soil;add_child(base)
 cam=Camera3D.new();cam.fov=36;cam.near=.002;cam.far=35;add_child(cam);cam.make_current()
 call_deferred("capture")
func wait_render(n:int)->void:
 for i in range(n):await RenderingServer.frame_post_draw
func grab(name:String,v:Vector3,target:Vector3)->void:
 cam.position=v;cam.look_at(target);await wait_render(6);var im:=get_viewport().get_texture().get_image();assert(im.save_png(output.path_join(name+".png"))==OK)
func capture()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/animals-a21/manifest.json"))
 if ("--animal-rig-refresh" in OS.get_cmdline_user_args() or "--animal-new-rigs" in OS.get_cmdline_user_args() or "--animal-cow-compare" in OS.get_cmdline_user_args()) and FileAccess.file_exists(output.path_join("metrics.json")):metrics=JSON.parse_string(FileAccess.get_file_as_string(output.path_join("metrics.json")))
 for item in manifest.files:
  if "--animal-rig-refresh" in OS.get_cmdline_user_args() and not str(item.file).begins_with("tevy-"):continue
  if "--animal-new-rigs" in OS.get_cmdline_user_args() and not str(item.file).begins_with("rigged-"):continue
  if "--animal-cow-compare" in OS.get_cmdline_user_args() and not str(item.file).begins_with("rigged-grab3d-"):continue
  var p:String="res://assets/generated/animals-a21/"+item.file;var sc:=load(p) as PackedScene
  if sc==null:push_error("Source load failed "+p);get_tree().quit(1);return
  var n:=sc.instantiate() as Node3D;add_child(n)
  var bounds:=AABB();var first:=true;var material_count:=0;var skeletons:Array=n.find_children("*","Skeleton3D",true,false);var players:Array=n.find_children("*","AnimationPlayer",true,false)
  for node in n.find_children("*","MeshInstance3D",true,false):
   var mi:=node as MeshInstance3D;var b:AABB=mi.global_transform*mi.get_aabb();bounds=b if first else bounds.merge(b);first=false
   for i in range(mi.mesh.get_surface_count()):
    var mat:=mi.mesh.surface_get_material(i) as StandardMaterial3D
    if mat:mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;material_count+=1
  if first:push_error("No meshes "+p);get_tree().quit(1);return
  n.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
  var ext:float=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z));var h:float=bounds.size.y;var center:=Vector3(0,h*.48,0);var name:String=item.file.get_basename()
  var bone_count:=0
  for s in skeletons:bone_count+=s.get_bone_count()
  var anim:Dictionary={};var ap:AnimationPlayer=players[0] if not players.is_empty() else null
  if ap and ap.has_animation("idle"):ap.play("idle");ap.seek(.2,true);ap.speed_scale=0
  await grab(name+"-three-quarter",Vector3(ext*1.15,h*.82,ext*1.45),center)
  await grab(name+"-side",Vector3(ext*1.66,h*.65,0.1),center)
  await grab(name+"-rear",Vector3(-ext*1.15,h*.81,-ext*1.45),center)
  if ap:
   for a in ap.get_animation_list():
    if a=="RESET":continue
    var clip:=ap.get_animation(a);var poses:Array=[]
    ap.play(a);ap.speed_scale=0;ap.seek(0.0,true);await wait_render(5)
    for s in skeletons:
     var q:Array=[]
     for j in range(s.get_bone_count()):q.append(s.get_bone_global_pose(j))
     poses.append(q)
    ap.seek(clip.length*.37,true);await wait_render(5);var maxdelta:=0.0;var maxangle:=0.0
    for k in range(skeletons.size()):
     var s:Skeleton3D=skeletons[k]
     for j in range(s.get_bone_count()):
      var before:Transform3D=poses[k][j];var after:Transform3D=s.get_bone_global_pose(j);maxdelta=maxf(maxdelta,before.origin.distance_to(after.origin));maxangle=maxf(maxangle,before.basis.get_rotation_quaternion().angle_to(after.basis.get_rotation_quaternion()))
    anim[str(a)]={"duration":clip.length,"actual_joint_translation_delta_m":maxdelta,"actual_joint_rotation_delta_rad":maxangle}
    if name.ends_with("lod0"):
     await grab(name+"-motion-"+str(a),Vector3(ext*1.66,h*.65,.1),center)
  metrics[name]={"source_triangles":item.triangles,"bounds_m":[bounds.size.x,bounds.size.y,bounds.size.z],"materials":material_count,"skeleton_joints":bone_count,"animation_pose_checks":anim}
  print("A21_ANIMAL_RENDER ",name," bounds=",bounds.size," joints=",bone_count," anim=",anim.keys())
  n.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(output.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(metrics,"\t"));f.close();print("ANIMAL_A21_SPECIMENS_OK ",metrics.size());get_tree().quit()
