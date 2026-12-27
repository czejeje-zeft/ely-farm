extends Node3D
## Independent seated rig review before placing in the cab.
var human:Node3D
var skeleton:Skeleton3D
var animator:AnimationPlayer
var camera:Camera3D
var output_dir:String
var poses:Dictionary={}
func _ready()->void:
 output_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/tractor-a18/seated");DirAccess.make_dir_recursive_absolute(output_dir)
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#a0a99d");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e9e9de");env.ambient_light_energy=.50;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;var w:=WorldEnvironment.new();w.environment=env;add_child(w)
 var l:=DirectionalLight3D.new();l.rotation_degrees=Vector3(-40,-35,0);l.light_energy=.65;l.shadow_enabled=true;add_child(l)
 var plane:=MeshInstance3D.new();var p:=PlaneMesh.new();p.size=Vector2(5,5);p.material=mat(Color("#897f6a"));plane.mesh=p;add_child(plane)
 human=(load("res://assets/generated/tractor-a18/farmer-adult-seated.glb") as PackedScene).instantiate() as Node3D;add_child(human)
 skeleton=human.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;animator=human.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;assert(animator.has_animation("Seated"));animator.play("Seated");animator.seek(.65,true);animator.pause()
 camera=Camera3D.new();camera.fov=43;camera.near=.025;add_child(camera);camera.make_current();call_deferred("review")
func mat(c:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.88;return m
func bone(name:String)->Vector3:
 var i:=skeleton.find_bone(name);assert(i>=0,name);return skeleton.global_transform*skeleton.get_bone_global_pose(i).origin
func review()->void:
 await get_tree().process_frame
 var hips:Vector3=(bone("upperleg01.L")+bone("upperleg01.R"))*.5;var knees:Vector3=(bone("lowerleg01.L")+bone("lowerleg01.R"))*.5;var feet:Vector3=(bone("foot.L")+bone("foot.R"))*.5;var head:=bone("head");var hands:Vector3=(bone("wrist.L")+bone("wrist.R"))*.5
 # Seat measurement from actual seated bone positions; separate studio reference.
 var cushion:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=Vector3(.48,.07,.43);b.material=mat(Color("#343c37"));cushion.mesh=b;cushion.position=Vector3(hips.x,hips.y-.095,hips.z);add_child(cushion)
 var stand:=MeshInstance3D.new();var s:=BoxMesh.new();s.size=Vector3(.36,maxf(.05,cushion.position.y-.035),.33);s.material=mat(Color("#60665c"));stand.mesh=s;stand.position=Vector3(hips.x,s.size.y*.5,hips.z);add_child(stand)
 poses={"hips":[hips.x,hips.y,hips.z],"knees":[knees.x,knees.y,knees.z],"feet":[feet.x,feet.y,feet.z],"head":[head.x,head.y,head.z],"hands":[hands.x,hands.y,hands.z],"seat_reference_y":cushion.position.y+.035,"bones":skeleton.get_bone_count(),"clip":"Seated","time_s":.65,"note":"Actual retargeted seated idle; not steering wheel or foot-pedal IK."}
 for v in [["front",Vector3(1.65,1.45,-2.4)],["side",Vector3(2.75,1.35,0)],["rear",Vector3(-1.7,1.45,2.4)]]:
  camera.position=v[1];camera.look_at(Vector3(0,.77,0))
  for i in range(12):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();assert(im.save_png(output_dir.path_join(str(v[0])+".png"))==OK)
 var f:=FileAccess.open(output_dir.path_join("pose.json"),FileAccess.WRITE);f.store_string(JSON.stringify(poses,"\t"));f.close();print("TRACTOR_A18_SEATED_REVIEW ",poses);get_tree().quit()
