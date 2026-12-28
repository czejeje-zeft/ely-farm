extends Node3D
# Authored Faceunits morph A/B review. Same source body, rig, texture, pose,
# camera and light; no bone lid rotation on authored shape-key variant.
var out:String
var actor:Node3D
var rig:Skeleton3D
var camera:Camera3D
var rows:Array=[]
var quality:String="detail" if "--a94-stable-detail" in OS.get_cmdline_user_args() else "eco"
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/avatar-a94-stable/compatibility-"+quality+"");DirAccess.make_dir_recursive_absolute(out)
 var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#849694");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e5e7df");e.ambient_light_energy=.46;var w:=WorldEnvironment.new();w.environment=e;add_child(w)
 for s in [[Vector3(-30.,-26.,0.),Color("#fff5e8"),.63,true],[Vector3(-35.,155.,0.),Color("#e4e9f2"),.19,false]]:
  var l:=DirectionalLight3D.new();l.rotation_degrees=s[0];l.light_color=s[1];l.light_energy=s[2];l.shadow_enabled=s[3];l.directional_shadow_max_distance=5.;add_child(l)
 camera=Camera3D.new();camera.near=.01;camera.far=10.;camera.fov=37.;add_child(camera);camera.make_current();get_viewport().msaa_3d=Viewport.MSAA_2X;get_viewport().scaling_3d_scale=1.
 call_deferred("review")
func load_actor(path:String)->void:
 actor=(load(path) as PackedScene).instantiate();add_child(actor)
 for n in actor.find_children("*","MeshInstance3D",true,false):
  var mi:=n as MeshInstance3D
  for i in range(mi.mesh.get_surface_count()):
   var orig:=mi.get_active_material(i) as StandardMaterial3D
   if "source cornea" not in orig.resource_name.to_lower():continue
   var mat:=orig.duplicate() as StandardMaterial3D;mat.blend_mode=BaseMaterial3D.BLEND_MODE_MIX;mat.albedo_color=Color(.98,.99,1.,.035);mat.roughness=.075;mi.set_surface_override_material(i,mat)
 var anim:=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;anim.play("Idle");anim.pause();anim.seek(.16,true);anim.advance(0.);rig=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;rig.force_update_all_bone_transforms()
 assert(rig.get_bone_count()==163)
func capture(label:String,point:Vector3,offset:Vector3,fov:float)->void:
 camera.position=point+offset;camera.fov=fov;camera.look_at(point)
 for i in range(5):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out.path_join(label+".png"))==OK)
func views(tag:String)->void:
 var center:=Vector3(0.,1.57,-.07)
 await capture(tag+"-front",center,Vector3(0.,.01,-.48),37.)
 await capture(tag+"-oblique",center,Vector3(.24,.01,-.42),37.)
 var a:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("eye.L")).origin);var b:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("eye.R")).origin);var eye:Vector3=(a+b)*.5
 await capture(tag+"-eyes",eye,Vector3(0.,.005,-.29),30.)
func review()->void:
 load_actor("res://assets/generated/human-a28/farmer-a28-"+quality+".glb")
 await views("source-open")
 for side in ["L","R"]:
  for t in ["orbicularis03","orbicularis04"]:
   var id:int=rig.find_bone(t+"."+side);var d:float=30. if t=="orbicularis03" else -18.;rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id)*Quaternion(Vector3.BACK,deg_to_rad(d)))
 rig.force_update_all_bone_transforms();await views("source-bone-closed")
 actor.queue_free();await get_tree().process_frame;await get_tree().process_frame
 load_actor("res://assets/avatar-a94-stable/farmer-a28-blink-"+quality+".glb")
 var shapes:Array=[]
 for n in actor.find_children("*","MeshInstance3D",true,false):
  var m:=n as MeshInstance3D
  for i in range(m.get_blend_shape_count()):
   var name:String=str(m.mesh.get_blend_shape_name(i))
   if "eyeBlink" in name:shapes.append({"mesh":m,"index":i,"name":name})
 assert(shapes.size()>=2,"actual imported source blend shapes")
 for factor in [0.,.25,.50,.75,1.,0.]:
  for s in shapes:s.mesh.set_blend_shape_value(s.index,factor)
  for s in shapes:assert(absf(s.mesh.get_blend_shape_value(s.index)-factor)<.00001)
  var tag:String="authored-%d-%02d"%[rows.size(),int(factor*100.)];await views(tag);rows.append({"tag":tag,"actual_imported_weight":factor,"shape_count":shapes.size(),"source_rig":rig.get_bone_count()})
 var f:=FileAccess.open(out.path_join("actual-source-shapes.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"source_authored":true,"same_163_bone_rig":true,"same_source_pose":true,"rows":rows},"\t"));f.close();print("A94_STABLE_AUTHORED_SHAPES_NATIVE_PASS ",rows.size());get_tree().quit(0)
