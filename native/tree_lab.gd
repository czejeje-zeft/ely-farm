extends Node3D
var camera:Camera3D
var specimen:Node3D
var ground:MeshInstance3D
var env:Environment
var output_dir:String
var report:Dictionary={}
func _ready()->void:
	output_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/tree-candidates")
	DirAccess.make_dir_recursive_absolute(output_dir)
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.82
	sky.sky_material=pm;env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#d7e2da");env.ambient_light_energy=.54
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	var e:=WorldEnvironment.new();e.environment=env;add_child(e)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-56,-35,0)
	sun.light_color=Color("#edf3e8");sun.light_energy=.39;sun.shadow_enabled=true
	sun.directional_shadow_max_distance=30;add_child(sun)
	ground=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(65,65);ground.mesh=plane
	ground.position.y=-.015
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=load("res://assets/generated/courtyard-ground/Ground037/diffuse.jpg")
	mat.albedo_color=Color(.67,.62,.54);mat.roughness=.96
	mat.uv1_scale=Vector3(31,31,31);ground.material_override=mat;add_child(ground)
	camera=Camera3D.new();camera.fov=43;camera.near=.04;camera.far=150
	add_child(camera);camera.make_current()
	call_deferred("capture")
func frame(file:String)->void:
	for i in range(12):await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	assert(im.save_png(output_dir.path_join(file))==OK)
	report[file]={"width":im.get_width(),"height":im.get_height(),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"format":im.get_format()}
	print("TREE_CAPTURE ",file)
func capture()->void:
	for name in ["broadleaf-detail","broadleaf-mid"]:
		var source:=load("res://assets/generated/tree-candidates/"+name+".glb") as PackedScene
		specimen=source.instantiate() as Node3D;add_child(specimen)
		var meshes:=specimen.find_children("*","MeshInstance3D",true,false)
		if specimen is MeshInstance3D:meshes.append(specimen)
		assert(not meshes.is_empty())
		var box: AABB=(meshes[0] as MeshInstance3D).get_aabb()
		var height:=box.size.y
		specimen.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z)
		var center:=Vector3(0,height*.51,0)
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		camera.position=Vector3(height*1.4,height*.65,height*1.8)
		camera.look_at(center)
		await frame(name+"-three-quarter.png")
		camera.position=Vector3(height*.4,height*.55,height*.73)
		camera.look_at(Vector3(0,height*.69,0))
		await frame(name+"-canopy.png")
		camera.position=Vector3(height*.22,height*.145,height*.52)
		camera.look_at(Vector3(0,height*.18,0))
		await frame(name+"-trunk.png")
		report[name]={"height_m":height,"bounds_m":[box.size.x,box.size.y,box.size.z]}
		if name=="broadleaf-detail":
			# Aligned orthographic impostors from real geometry. Store alpha, not fake cutout.
			ground.hide();env.background_mode=Environment.BG_COLOR;env.background_color=Color(0,0,0,0)
			get_viewport().transparent_bg=true
			camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=height*1.14
			for k in range(4):
				var a:=k*PI*.5
				camera.position=Vector3(sin(a)*height*3,height*.5,cos(a)*height*3)
				camera.look_at(Vector3(0,height*.5,0))
				await frame("impostor-"+str(k)+".png")
			get_viewport().transparent_bg=false;env.background_mode=Environment.BG_SKY;ground.show()
		specimen.queue_free();await get_tree().process_frame
	var f:=FileAccess.open(output_dir.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close()
	print("TREE_REVIEW_REQUIRED");get_tree().quit()
