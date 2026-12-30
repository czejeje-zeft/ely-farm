extends Node3D
func _ready() -> void:
	# ABI & world-grid smoke only. No authored source PBR or relief is claimed.
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(-73,10,-84)
	camera.look_at(Vector3(-80,.04,-94))
	camera.current = true
	var terrain := Terrain3D.new()
	terrain.region_size = 128
	terrain.vertex_spacing = .5
	terrain.collision_mode = 0
	add_child(terrain)
	terrain.set_camera(camera)
	terrain.region_size=128
	terrain.vertex_spacing=.5
	terrain.collision_mode=0
	print("A139 actual config ",terrain.region_size," ",terrain.vertex_spacing," ",terrain.collision_mode, " props ",terrain.get_property_list().filter(func(p):return "region_size" in p.name or "collision_mode" in p.name))
	await get_tree().process_frame
	if terrain.data == null:
		push_error("missing terrain data"); get_tree().quit(1); return
	var images: Array[Image] = [Image.create_empty(256,256,false,Image.FORMAT_RF),null,null]
	images[0].fill(Color(.04,0,0,1))
	terrain.data.import_images(images,Vector3(-128,0,-128))
	await get_tree().process_frame
	var regions = terrain.data.get_regions_active()
	var max_error := 0.0
	var samples := 0
	for x in range(-92,-53):
		for z in range(-109,-58):
			var h:float = terrain.data.get_height(Vector3(x,0,z))
			if not is_finite(h): push_error("nonfinite height");get_tree().quit(2);return
			max_error=maxf(max_error,absf(h-.04));samples+=1
	print("A139_TERRAIN3D_ABI_SMOKE ",JSON.stringify({"engine":Engine.get_version_info(),"regions":regions.size(),"samples":samples,"max_height_error_m":max_error,"collision_disabled":terrain.collision_mode==0,"world_tile":[-92,-109,38,50],"note":"flat source base height only, not A125 PBR/relief or rendering proof"}))
	get_tree().quit(0 if regions.size()==4 and max_error<1e-6 else 3)
