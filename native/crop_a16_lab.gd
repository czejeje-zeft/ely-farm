extends Node3D
## Every selected original glTF and LOD reviewed as real native renders.
var camera:Camera3D
var root_dir:String
var frames:Dictionary={}
var specimen:Node3D
func _ready()->void:
	root_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/crop-a16/specimens")
	DirAccess.make_dir_recursive_absolute(root_dir)
	get_viewport().msaa_3d=Viewport.MSAA_4X
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#a4aaa3")
	var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.8;sky.sky_material=pm;env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#cbdad0");env.ambient_light_energy=.46
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	var w:=WorldEnvironment.new();w.environment=env;add_child(w)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-58,-35,0);sun.light_energy=.52;sun.light_color=Color("#fff0df");sun.shadow_enabled=true;sun.directional_shadow_max_distance=4;add_child(sun)
	var base:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(4,4);base.mesh=plane;base.position.y=-.004
	var soil:=StandardMaterial3D.new();soil.albedo_texture=load("res://assets/generated/house-materials/wood_floor_deck/diffuse.jpg")
	soil.normal_enabled=true;soil.normal_scale=.55;soil.normal_texture=load("res://assets/generated/house-materials/wood_floor_deck/nor_gl.jpg")
	soil.albedo_color=Color("#7f7161");soil.roughness=.92;soil.uv1_scale=Vector3(3.2,3.2,3.2);base.material_override=soil;add_child(base)
	camera=Camera3D.new();camera.fov=38;camera.near=.002;camera.far=20;add_child(camera);camera.make_current()
	call_deferred("capture")
func capture()->void:
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/crop-a16/manifest.json"))
	if "--crop-refresh-tomato" in OS.get_cmdline_user_args() and FileAccess.file_exists(root_dir.path_join("metrics.json")):
		frames=JSON.parse_string(FileAccess.get_file_as_string(root_dir.path_join("metrics.json")))
	for item in manifest["files"]:
		if not str(item["file"]).ends_with(".glb"):continue
		if "--crop-refresh-tomato" in OS.get_cmdline_user_args() and item["asset"]!="tomato-original":continue
		var file:String=item["file"]
		var variant:String=file.get_basename()
		var path:="res://assets/generated/crop-a16/"+file
		assert(ResourceLoader.exists(path),path)
		var asset:=load(path) as PackedScene
		if asset==null:push_error(path);get_tree().quit(1);return
		specimen=asset.instantiate() as Node3D;add_child(specimen)
		var bb:=AABB();var first:bool=true;var mats:int=0
		for n in specimen.find_children("*","MeshInstance3D",true,false):
			var mi:=n as MeshInstance3D
			var aabb: AABB=mi.global_transform*mi.get_aabb()
			bb=aabb if first else bb.merge(aabb);first=false
			for i in range(mi.mesh.get_surface_count()):
				var m:=mi.mesh.surface_get_material(i) as StandardMaterial3D
				assert(m!=null,"source material lost")
				m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				m.cull_mode=BaseMaterial3D.CULL_DISABLED
				if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
					m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.24
				mats+=1
		assert(not first and bb.size.y>.01)
		specimen.position-=Vector3(bb.get_center().x,bb.position.y,bb.get_center().z)
		var extent:float=maxf(bb.size.x,maxf(bb.size.y,bb.size.z));var h:float=bb.size.y
		for view in ["three-quarter","macro"] if true else ["three-quarter"]:
			if view=="three-quarter":camera.position=Vector3(extent*1.20,maxf(h*.80,extent*.48),extent*1.50)
			else:camera.position=Vector3(extent*.54,h*.94,extent*.76)
			camera.look_at(Vector3(0,h*.46 if view=="three-quarter" else h*.70,0))
			for i in range(9):await RenderingServer.frame_post_draw
			var im:=get_viewport().get_texture().get_image()
			var fn:String=variant+"-"+str(view)+".png";assert(im.save_png(root_dir.path_join(fn))==OK)
			frames[fn]={"triangle_source":item["triangles"],"bounds_m":[bb.size.x,bb.size.y,bb.size.z],"materials":mats,"width":im.get_width(),"height":im.get_height(),"native_rendered_primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
			print("A16_CROP_CAPTURE ",fn," bounds ",bb.size)
		specimen.queue_free();await get_tree().process_frame
	var f:=FileAccess.open(root_dir.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(frames,"\t"));f.close()
	print("A16_CROP_REVIEW_REQUIRED ",frames.size()," rendered frames");get_tree().quit()
