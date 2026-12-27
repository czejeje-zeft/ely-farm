extends Node3D
## Independent visual and skinning review of the clothed adult human candidate.
var subject:Node3D
var rig:Skeleton3D
var camera:Camera3D
var output_dir:String
var report:Dictionary={}
var mesh_count:int=0
var detail:bool=false
var motion:bool=false
var forward_renderer:bool=false
func _ready()->void:
	detail="--human-detail" in OS.get_cmdline_user_args()
	motion="--human-motion" in OS.get_cmdline_user_args()
	forward_renderer=RenderingServer.get_current_rendering_method()=="forward_plus"
	output_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/human-candidate/"+("motion" if motion else ("detail" if detail else "base"))+("-forward" if forward_renderer else ""))
	get_viewport().msaa_3d=Viewport.MSAA_4X
	DirAccess.make_dir_recursive_absolute(output_dir)
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#7d8e8a")
	var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.7;sky.sky_material=pm;env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#d9e5e2");env.ambient_light_energy=.38
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	if forward_renderer:
		env.ssao_enabled=true;env.ssao_radius=.35;env.ssao_intensity=.65
		env.ssil_enabled=true;env.ssil_radius=.7;env.ssil_intensity=.4
	var w:=WorldEnvironment.new();w.environment=env;add_child(w)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-46,42,0);sun.light_color=Color("#fff0de");sun.light_energy=.36;sun.shadow_enabled=true;sun.directional_shadow_max_distance=8
	if forward_renderer:sun.light_angular_distance=2.5
	add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-22,-120,0);fill.light_color=Color("#c7d9ec");fill.light_energy=.15;add_child(fill)
	var floor:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(12,12);floor.mesh=plane
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#707a72");mat.roughness=.92;floor.material_override=mat;floor.position.y=-.007;add_child(floor)
	var filename:String="farmer-adult-asian-animated.glb" if motion else ("farmer-adult-asian-rigged-detail.glb" if detail else "farmer-adult-asian-rigged.glb")
	var asset:=load("res://assets/generated/human-candidates/"+filename) as PackedScene
	assert(asset!=null)
	subject=asset.instantiate() as Node3D;add_child(subject)
	var rigs:=subject.find_children("*","Skeleton3D",true,false)
	assert(rigs.size()==1,"expected actual skin skeleton")
	rig=rigs[0] as Skeleton3D
	assert(rig.get_bone_count()>=160,"rig missing joints")
	for n in subject.find_children("*","MeshInstance3D",true,false):
		var mi:=n as MeshInstance3D
		assert(mi.skin!=null,"unskinned mesh in full character")
		mesh_count+=1
		for i in range(mi.mesh.get_surface_count()):
			var m:=mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m:
				m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if "Human skin" in m.resource_name:
					m.roughness=.57;m.metallic_specular=.25;m.albedo_color=Color(.93,.89,.84)
					if forward_renderer:
						m.subsurf_scatter_enabled=true;m.subsurf_scatter_skin_mode=true;m.subsurf_scatter_strength=.24
				elif "Brown eyes" in m.resource_name:
					m.roughness=.14;m.clearcoat_enabled=true;m.clearcoat=.28;m.clearcoat_roughness=.11
				elif "hair" in m.resource_name.to_lower() or "eyebrow" in m.resource_name.to_lower() or "eyelashes" in m.resource_name.to_lower():
					m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					m.alpha_antialiasing_edge=.28
	print("HUMAN_NATIVE_RIG ",rig.get_bone_count()," mesh instances ",mesh_count)
	report["bone_count"]=rig.get_bone_count();report["skinned_mesh_instances"]=mesh_count;report["renderer"]=RenderingServer.get_current_rendering_method();report["SSS_requested_for_skin"]=forward_renderer;report["msaa_3d"]="4x";report["detail"]=detail
	camera=Camera3D.new();camera.fov=38;camera.near=.025;camera.far=50;add_child(camera);camera.make_current()
	call_deferred("review_motion" if motion else "review")

func picture(name:String,pos:Vector3,target:Vector3)->void:
	camera.position=pos;camera.look_at(target)
	for i in range(12):await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	assert(im.save_png(output_dir.path_join(name+".png"))==OK)
	report[name]={"width":im.get_width(),"height":im.get_height(),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	print("HUMAN_CAPTURE ",name)

func rotate_rest_axis(bone_name:String,axis:Vector3,angle:float)->void:
	var index:=rig.find_bone(bone_name)
	if index<0:return
	var rest:=rig.get_bone_global_rest(index)
	var local_axis:Vector3=(rest.basis.inverse()*axis).normalized()
	rig.set_bone_pose_rotation(index,Quaternion(local_axis,angle))

func review()->void:
	await picture("rest-front",Vector3(0,1.05,-3.25),Vector3(0,.87,0))
	await picture("rest-three-quarter",Vector3(1.9,1.10,-2.70),Vector3(0,.87,0))
	var wrist:=rig.find_bone("wrist.L");assert(wrist>=0)
	var before:=rig.get_bone_global_pose(wrist).origin
	# Proof of deformable rig, not an animation clip: relax both A-pose arms.
	for side in ["L","R"]:
		var arm:=rig.find_bone("upperarm01."+side);assert(arm>=0)
		var p:=rig.get_bone_global_rest(arm).origin
		var sign_value:float=1.0 if p.x<0.0 else -1.0
		rotate_rest_axis("upperarm01."+side,Vector3(0,0,1),sign_value*.47)
		rotate_rest_axis("lowerarm01."+side,Vector3(1,0,0),.10)
	rig.force_update_all_bone_transforms()
	var after:=rig.get_bone_global_pose(wrist).origin
	assert(after.distance_to(before)>.05,"wrist did not move")
	report["wrist_pose_delta_m"]=after.distance_to(before)
	await picture("posed-front",Vector3(0,1.05,-3.25),Vector3(0,.87,0))
	await picture("posed-three-quarter",Vector3(1.9,1.10,-2.70),Vector3(0,.87,0))
	await picture("posed-back",Vector3(0,1.05,3.25),Vector3(0,.87,0))
	await picture("face-detail",Vector3(.29,1.64,-.66),Vector3(0,1.56,-.02))
	var hand:Vector3=rig.to_global(after)
	await picture("hand-detail",hand+Vector3(-.24,.11,-.46),hand+Vector3(-.025,-.07,0))
	var f:=FileAccess.open(output_dir.path_join("native-rig-report.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close()
	print("HUMAN_RIG_REVIEW_REQUIRED ",report);get_tree().quit()


func review_motion()->void:
	var players:=subject.find_children("*","AnimationPlayer",true,false)
	assert(players.size()==1,"actual imported animation player required")
	var player:=players[0] as AnimationPlayer
	var names:=player.get_animation_list()
	print("IMPORTED_ANIMATIONS ",names)
	report["animations"]={}
	var wrist:=rig.find_bone("wrist.L")
	var foot:=rig.find_bone("foot.L")
	for label in ["Idle","Walk","Jog","Interact","Pickup"]:
		assert(player.has_animation(label),"clip not imported: "+label)
		var animation:=player.get_animation(label)
		player.play(label);player.pause()
		var positions:Array[Vector3]=[]
		var feet:Array[Vector3]=[]
		for j in range(4):
			var at:float=animation.length*float(j)/4.0
			player.seek(at,true);player.advance(0.0)
			rig.force_update_all_bone_transforms()
			positions.append(rig.get_bone_global_pose(wrist).origin)
			feet.append(rig.get_bone_global_pose(foot).origin)
			await picture(label.to_lower()+"-"+str(j),Vector3(2.20,1.07,-2.65),Vector3(0,.86,0))
		var hand_move:float=0.0
		var foot_move:float=0.0
		for j in range(1,positions.size()):
			hand_move=maxf(hand_move,positions[j].distance_to(positions[0]))
			foot_move=maxf(foot_move,feet[j].distance_to(feet[0]))
		assert(hand_move>.001 or foot_move>.001,"clip pose remained static: "+label)
		report["animations"][label]={"seconds":animation.length,"tracks":animation.get_track_count(),"sampled_wrist_delta_m":hand_move,"sampled_foot_delta_m":foot_move}
	var f:=FileAccess.open(output_dir.path_join("native-motion-report.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"	"));f.close()
	print("HUMAN_MOTION_CANDIDATE_REVIEW_REQUIRED ",report["animations"]);get_tree().quit()
