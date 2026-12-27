extends Node3D
# Independent asset-only quality review, not incorporated into gameplay.
var camera:Camera3D
var specimen:Node3D
var root_dir:String
var frames:Dictionary={}
func _ready()->void:
	root_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/botany-candidates")
	DirAccess.make_dir_recursive_absolute(root_dir)
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var pm:=PanoramaSkyMaterial.new()
	pm.panorama=load("res://assets/generated/world/sky.hdr")
	sky.sky_material=pm
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution=0.0
	env.ambient_light_color=Color("#d9e6df")
	env.ambient_light_energy=0.42
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	var world_env:=WorldEnvironment.new()
	world_env.environment=env
	add_child(world_env)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-58,-33,0)
	sun.light_energy=0.62
	sun.light_color=Color("#fff0df")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=3.0
	add_child(sun)
	var base:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(8,8);base.mesh=plane
	base.position.y=-.006
	var soil:=StandardMaterial3D.new()
	soil.albedo_texture=load("res://assets/generated/courtyard-ground/Ground037/diffuse.jpg")
	soil.normal_enabled=true;soil.normal_scale=.35;soil.normal_texture=load("res://assets/generated/courtyard-ground/Ground037/nor_gl.jpg")
	soil.albedo_color=Color(.49,.42,.35);soil.roughness=.95
	soil.uv1_scale=Vector3(4,4,4)
	base.material_override=soil;add_child(base)
	camera=Camera3D.new();camera.fov=38;camera.near=.005;camera.far=30
	add_child(camera);camera.make_current()
	call_deferred("capture")
func capture()->void:
	for variant in ["jasmine-0-lod0","jasmine-1-lod0","jasmine-0-lod1","jasmine-1-lod1","portulaca-0-lod0","portulaca-1-lod0","portulaca-0-lod1","portulaca-1-lod1"]:
		var path:="res://assets/generated/botany/%s.glb"%variant
		assert(ResourceLoader.exists(path),path)
		var asset:=load(path) as PackedScene
		specimen=asset.instantiate() as Node3D
		add_child(specimen)
		adapt_materials(specimen)
		var jasmine:bool=variant.begins_with("jasmine")
		var h:=.52 if jasmine else .15
		var size:=.86 if jasmine else .49
		for view in ["three-quarter","overhead","macro"] if variant.ends_with("lod0") else ["three-quarter"]:
			match view:
				"three-quarter":camera.position=Vector3(size*.88,h*.82,size)
				"overhead":camera.position=Vector3(.1,size*1.38,.07)
				"macro":camera.position=Vector3(size*.32,h*.93,size*.52)
			camera.look_at(Vector3(0,h*.48 if view!="macro" else h*.79,0),Vector3.UP)
			for idx in range(8):await RenderingServer.frame_post_draw
			var image:=get_viewport().get_texture().get_image()
			var file:String=variant+"-"+view+".png"
			assert(image.save_png(root_dir.path_join(file))==OK)
			frames[file]={"width":image.get_width(),"height":image.get_height(),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
			print("BOTANY_CAPTURE ",file)
		specimen.queue_free()
		await get_tree().process_frame
	var f:=FileAccess.open(root_dir.path_join("metrics.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(frames,"\t"));f.close()
	print("BOTANY_REVIEW_REQUIRED")
	get_tree().quit()

func adapt_materials(node:Node)->void:
	if node is MeshInstance3D:
		var mi:=node as MeshInstance3D
		for index in range(mi.mesh.get_surface_count()):
			var source:=mi.mesh.surface_get_material(index) as StandardMaterial3D
			if source==null:continue
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://botany_pbr.gdshader")
			var part:int=1 if source.resource_name=="leaves" else (2 if source.resource_name=="petals" else 0)
			mat.set_shader_parameter("botany_part",part)
			mat.set_shader_parameter("micro_photo",load("res://assets/generated/botany/leaf-micro.png" if part!=2 else "res://assets/generated/botany/petal-micro.png"))
			mat.set_shader_parameter("roughness_value",.65 if part==1 else (.8 if part==2 else .82))
			mi.set_surface_override_material(index,mat)
	for child in node.get_children():adapt_materials(child)