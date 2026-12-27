extends Node3D
## Native A01 landscape specimen. All dimensions are meters.
const TEX := "res://assets/generated/terrain/"
const PLANE_SIZE := Vector2(16.0, 14.0)
var ground_material: ShaderMaterial
var specimen_mesh: PlaneMesh
var natural_surface: bool = false
var surface_button: Button
var player: CharacterBody3D
var camera: Camera3D
var sun: DirectionalLight3D
var grass_root: Node3D
var grass_label: Label
var quality_button: Button
var info_label: Label
var yaw: float = 0.0
var pitch: float = -0.16
var low_quality: bool = true
var is_frozen: bool = false
var touch_move_id: int = -1
var touch_look_id: int = -1
var touch_origin := Vector2.ZERO
var touch_move := Vector2.ZERO
var blade_material: ShaderMaterial
var scan_material: StandardMaterial3D
var scan_mesh: ArrayMesh
var card_mesh: ArrayMesh
var tile_count: int = 0
var cluster_count: int = 0
var triangle_estimate: int = 0
var last_grass_center := Vector3.INF

func _ready() -> void:
	setup_input()
	setup_environment()
	setup_ground()
	setup_player()
	setup_blade_material()
	setup_scan_grass()
	build_grass()
	setup_ui()
	set_pose("ground")
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args:
		await get_tree().process_frame
		await get_tree().physics_frame
		assert(tile_count > 0 and cluster_count > 0)
		assert(player.is_inside_tree() and camera.current)
		assert(get_node_or_null("GroundCollider") != null)
		var mobile_triangles := triangle_estimate
		low_quality = false
		build_grass()
		assert(triangle_estimate > mobile_triangles)
		print("NATIVE_SMOKE_OK tiles=", tile_count, " high_clusters=", cluster_count, " mobile_triangles=", mobile_triangles)
		get_tree().quit(0)
	elif "--qa" in args:
		await run_qa()

func setup_input() -> void:
	for a in [ ["forward", KEY_W], ["back", KEY_S], ["left", KEY_A], ["right", KEY_D], ["run", KEY_SHIFT] ]:
		var action: StringName = a[0]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = a[1]
		InputMap.action_add_event(action, key)

func setup_environment() -> void:
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#7699b6")
	sky_mat.sky_horizon_color = Color("#d8e6dc")
	sky_mat.ground_bottom_color = Color("#8b7e58")
	sky_mat.ground_horizon_color = Color("#d8d8b8")
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#c9d8df")
	environment.ambient_light_energy = 0.44
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43, -35, 0)
	sun.light_color = Color("#fff1d4")
	sun.light_energy = 0.86
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 18.0
	add_child(sun)

func setup_ground() -> void:
	var surface := MeshInstance3D.new()
	surface.name = "PhotographicLawnSoil"
	var mesh := PlaneMesh.new()
	mesh.size = PLANE_SIZE
	mesh.subdivide_width = 40
	mesh.subdivide_depth = 36
	surface.mesh = mesh
	specimen_mesh=mesh
	ground_material = ShaderMaterial.new()
	ground_material.shader = preload("res://terrain_material.gdshader")
	apply_ground_maps()
	surface.material_override = ground_material
	add_child(surface)
	var body := StaticBody3D.new()
	body.name = "GroundCollider"
	body.position.y = -0.10
	var shape := CollisionShape3D.new()
	var collider := BoxShape3D.new()
	collider.size = Vector3(16.0, 0.2, 14.0)
	shape.shape = collider
	body.add_child(shape)
	add_child(body)
	# Distant natural soil apron, only for specimen context; not estate geometry.
	var apron := MeshInstance3D.new()
	var apron_mesh := PlaneMesh.new()
	apron_mesh.size = Vector2(95.0, 95.0)
	var apron_mat := StandardMaterial3D.new()
	apron_mat.albedo_texture = load(TEX+"grass_diff.jpg")
	apron_mat.uv1_scale = Vector3(23,23,1)
	apron_mat.roughness = 0.94
	apron_mat.albedo_color = Color("#7a846a")
	apron_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	apron.mesh = apron_mesh
	apron.material_override = apron_mat
	apron.position.y = -0.035
	add_child(apron)

func apply_ground_maps() -> void:
	var scans := "res://assets/generated/terrain-scans/"
	var maps := {"lawn_albedo":TEX+"lawn_v5_diff.jpg","lawn_normal":TEX+"lawn_v5_normal.jpg","lawn_rough":TEX+"lawn_v5_rough.jpg","soil_albedo":TEX+"field_diff.jpg","soil_normal":TEX+"field_nor_gl.jpg","soil_rough":TEX+"field_rough.jpg","dry_albedo":TEX+"grass_diff.jpg"}
	if natural_surface:
		maps["lawn_albedo"]=scans+"leafy_grass/diffuse.jpg"
		maps["lawn_normal"]=scans+"leafy_grass/nor_gl.jpg"
		maps["lawn_rough"]=scans+"leafy_grass/rough.jpg"
		maps["soil_albedo"]=scans+"mud_forest/diffuse.jpg"
		maps["soil_normal"]=scans+"mud_forest/nor_gl.jpg"
		maps["soil_rough"]=scans+"mud_forest/rough.jpg"
	for k in maps:
		ground_material.set_shader_parameter(k,load(maps[k]))
	var extra := {"sparse_albedo":"sparse_grass/diffuse.jpg","sparse_normal":"sparse_grass/nor_gl.jpg","sparse_rough":"sparse_grass/rough.jpg","lawn_height":"leafy_grass/displacement.jpg","soil_height":"mud_forest/displacement.jpg","sparse_height":"sparse_grass/displacement.jpg"}
	for k in extra:
		ground_material.set_shader_parameter(k,load(scans+extra[k]))
	ground_material.set_shader_parameter("natural_surface",natural_surface)

func setup_player() -> void:
	player = CharacterBody3D.new()
	player.name = "InspectionPlayer"
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = 0.875
	player.add_child(collision)
	camera = Camera3D.new()
	camera.position.y = 1.66
	camera.fov = 67.0
	camera.near = 0.045
	camera.far = 120.0
	camera.current = true
	player.add_child(camera)
	add_child(player)

func setup_blade_material() -> void:
	blade_material = ShaderMaterial.new()
	blade_material.shader = preload("res://grass_blade.gdshader")

func _vertex(st: SurfaceTool, p: Vector3, c: Color) -> void:
	st.set_color(c)
	st.add_vertex(p)

func _blade_point(x: float,z: float,h: float,w: float,bend: float,forward: Vector2,t: float,side: float) -> Vector3:
	var cross := Vector2(-forward.y,forward.x)
	var p := Vector2(x,z) + forward * bend * t*t + cross * w * (1.0-t) * side
	return Vector3(p.x,h*t,p.y)

func make_cluster(seed_value: int, blades: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors := [Color("#3c592c"),Color("#496632"),Color("#586f38"),Color("#6e7841"),Color("#38542b")]
	for i in range(blades):
		var x := rng.randf_range(-0.075,0.075)
		var z := rng.randf_range(-0.075,0.075)
		var h := rng.randf_range(0.032,0.082)
		var w := rng.randf_range(0.0026,0.0048)
		var bend := rng.randf_range(0.025,0.066)
		var a := rng.randf_range(0.0,TAU)
		var forward := Vector2(cos(a),sin(a))
		var c: Color = colors[rng.randi_range(0,colors.size()-1)]
		var root_color := c.darkened(0.24)
		var middle := c.darkened(0.08)
		var tip := c.lerp(Color("#a4a66b"),0.12)
		var p0 := _blade_point(x,z,h,w,bend,forward,0,-1)
		var p1 := _blade_point(x,z,h,w,bend,forward,0,1)
		var p2 := _blade_point(x,z,h,w,bend,forward,0.35,-1)
		var p3 := _blade_point(x,z,h,w,bend,forward,0.35,1)
		var p4 := _blade_point(x,z,h,w,bend,forward,0.70,-1)
		var p5 := _blade_point(x,z,h,w,bend,forward,0.70,1)
		var p6 := _blade_point(x,z,h,w,bend,forward,1,0)
		_vertex(st,p0,root_color); _vertex(st,p1,root_color); _vertex(st,p2,middle)
		_vertex(st,p1,root_color); _vertex(st,p3,middle); _vertex(st,p2,middle)
		_vertex(st,p2,middle); _vertex(st,p3,middle); _vertex(st,p4,tip)
		_vertex(st,p3,middle); _vertex(st,p5,tip); _vertex(st,p4,tip)
		_vertex(st,p4,tip); _vertex(st,p5,tip); _vertex(st,p6,tip)
	st.generate_normals()
	var result := st.commit()
	result.surface_set_material(0,blade_material)
	return result

func build_procedural_grass() -> void:
	if is_instance_valid(grass_root):
		remove_child(grass_root)
		grass_root.queue_free()
	grass_root = Node3D.new()
	grass_root.name = "BiomeGrassTiles"
	add_child(grass_root)
	tile_count = 0
	cluster_count = 0
	var near_blades: int = 8 if low_quality else 13
	var far_blades: int = 5 if low_quality else 6
	var near_variants: Array[ArrayMesh] = []
	var far_variants: Array[ArrayMesh] = []
	for i in range(4):
		near_variants.append(make_cluster(12809+i*371,near_blades))
		far_variants.append(make_cluster(23021+i*371,far_blades))
	triangle_estimate = 0
	last_grass_center = player.position
	var rng := RandomNumberGenerator.new()
	rng.seed = 712386
	for tx in range(4):
		for tz in range(7):
			var x0 := -7.8+tx*2.0
			var z0 := -6.8+tz*2.0
			var close := Vector2(x0+1.0,z0+1.0).distance_to(Vector2(player.position.x,player.position.z))<3.8
			var blade_count := near_blades if close else far_blades
			var spacing: float = (0.16 if low_quality else 0.105) if close else (0.32 if low_quality else 0.25)
			var rows := int(2.0/spacing)
			var transforms: Array[Transform3D] = []
			for i in range(rows):
				for j in range(rows):
					var x := x0+(i+0.5)*spacing+rng.randf_range(-0.30,0.30)*spacing
					var z := z0+(j+0.5)*spacing+rng.randf_range(-0.30,0.30)*spacing
					if z>6.8 or x>0.45+0.15*sin(z*2.6):
						continue
					if rng.randf()<0.05+0.18*pow(0.5+0.5*sin(x*0.8+z*0.9),3.0):
						continue
					var scale := rng.randf_range(0.75,1.23)
					var matrix := Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(Vector3.ONE*scale)
					transforms.append(Transform3D(matrix,Vector3(x,0.006,z)))
			if transforms.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = (near_variants if close else far_variants)[(tx+tz)%4]
			mm.instance_count = transforms.size()
			for k in range(transforms.size()):
				mm.set_instance_transform(k,transforms[k])
			var inst := MultiMeshInstance3D.new()
			inst.multimesh = mm
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if close and not low_quality else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			inst.visibility_range_end = 19.0 if low_quality else 35.0
			grass_root.add_child(inst)
			tile_count += 1
			cluster_count += transforms.size()
			triangle_estimate += transforms.size()*blade_count*5
	sun.shadow_enabled = not low_quality
	if is_instance_valid(grass_label):
		grass_label.text = "%s · %d clumps · %d grass triangles" % ["Mobile" if low_quality else "Detail",cluster_count,triangle_estimate]
	if is_instance_valid(quality_button):
		quality_button.text = "Detail" if low_quality else "Mobile"

# Source scan is reconstructed from the original packed vertex/index data,
# not traced from a screenshot. Photo alpha atlas, original normals and UVs.
func setup_scan_grass() -> void:
	var base := "res://assets/generated/grass-scan/"
	var desc: Array = JSON.parse_string(FileAccess.get_file_as_string(base+"turf.json"))
	var d: Dictionary = desc[0]
	var bin := FileAccess.get_file_as_bytes(base+"turf.bin")
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(int(d["verts"])):
		var q := int(d["pos"])+i*12
		vertices.append(Vector3(bin.decode_float(q),bin.decode_float(q+4),bin.decode_float(q+8)))
		q=int(d["normal"])+i*12
		normals.append(Vector3(bin.decode_float(q),bin.decode_float(q+4),bin.decode_float(q+8)))
		q=int(d["uv"])+i*8
		uv.append(Vector2(bin.decode_float(q),bin.decode_float(q+4)))
	for i in range(int(d["indices"])):
		indices.append(bin.decode_u32(int(d["index"])+i*4))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	scan_mesh=ArrayMesh.new()
	scan_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	scan_material=StandardMaterial3D.new()
	scan_material.albedo_texture=load(base+"grass_bermuda_01_diff_1k.png")
	scan_material.albedo_color=Color(1.12,1.20,1.04)
	scan_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	scan_material.roughness=0.93
	scan_material.metallic_specular=0.14
	scan_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	scan_material.alpha_scissor_threshold=0.38
	scan_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	scan_material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	scan_mesh.surface_set_material(0,scan_material)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rand:=RandomNumberGenerator.new()
	rand.seed=93871
	for i in range(28):
		var center:=Vector3(rand.randf_range(-0.45,0.45),0,rand.randf_range(-0.45,0.45))
		var a:=rand.randf_range(0.0,TAU)
		var right:=Vector3(cos(a),0,sin(a))*rand.randf_range(0.07,0.13)
		var h:=rand.randf_range(0.06,0.125)
		var top:=Vector3(rand.randf_range(-0.015,0.015),h,rand.randf_range(-0.015,0.015))
		var vv: Array[Vector3]=[center-right,center+right,center+right+top,center-right+top]
		var col:=i%4;var row:=int(i/4)%3
		var u0:=float(col)/4.0+0.005;var u1:=float(col+1)/4.0-0.005
		var v0:=float(row)/3.0+0.005;var v1:=float(row+1)/3.0-0.005
		var tt: Array[Vector2]=[Vector2(u0,v1),Vector2(u1,v1),Vector2(u1,v0),Vector2(u0,v0)]
		for j in [0,1,2,0,2,3]:
			st.set_uv(tt[j])
			st.set_normal(Vector3.UP)
			st.add_vertex(vv[j])
	card_mesh=st.commit()
	card_mesh.surface_set_material(0,scan_material)

func build_grass() -> void:
	if not is_instance_valid(scan_mesh):
		build_procedural_grass()
		return
	if is_instance_valid(grass_root):
		remove_child(grass_root)
		grass_root.queue_free()
	grass_root=Node3D.new()
	grass_root.name="RealBermudaLOD"
	add_child(grass_root)
	last_grass_center=player.position
	var near: Array[Transform3D]=[]
	var distant: Array[Transform3D]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=91226
	for i in range(14):
		for j in range(24):
			var x:float=-7.55+i*0.55+rng.randf_range(-0.075,0.075)
			var z:float=-6.45+j*0.55+rng.randf_range(-0.075,0.075)
			if x>0.20 or z>6.6:
				continue
			if natural_surface and sin(x*1.7+cos(z*1.3)*2.0)*sin(z*1.9)>0.25:
				continue
			# Lawn-grade blades 4-10 cm; slight overlap gives natural coverage.
			var sc:=Vector3(rng.randf_range(0.76,0.97),rng.randf_range(0.40,0.68),rng.randf_range(0.76,0.97))
			var t:=Transform3D(Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(sc),Vector3(x,0.008,z))
			var distance:=Vector2(x,z).distance_to(Vector2(player.position.x,player.position.z))
			if distance<(1.85 if low_quality else 3.3) and x<0.0:
				near.append(t)
			elif player.position.y<3.0:
				if (i+j)%2==0:distant.append(t)
	for pair in [[scan_mesh,near],[card_mesh,distant]]:
		var selected: Array=pair[1]
		if selected.is_empty():continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=pair[0]
		mm.instance_count=selected.size()
		for k in range(selected.size()):
			mm.set_instance_transform(k,selected[k])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (pair[0]==scan_mesh and not low_quality) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grass_root.add_child(node)
	tile_count=near.size()+distant.size()
	cluster_count=tile_count
	triangle_estimate=near.size()*1690+distant.size()*56
	sun.shadow_enabled=not low_quality
	get_viewport().scaling_3d_scale=0.70 if low_quality else 1.0
	specimen_mesh.subdivide_width=40 if low_quality else 112
	specimen_mesh.subdivide_depth=36 if low_quality else 98
	if OS.has_feature("mobile"):
		Engine.max_fps=30
	if is_instance_valid(grass_label):
		grass_label.text="%s · %d near / %d far patches · %d triangles" % ["Mobile" if low_quality else "Detail",near.size(),distant.size(),triangle_estimate]
	if is_instance_valid(quality_button):
		quality_button.text="Detail" if low_quality else "Mobile"

func make_button(row: HBoxContainer, title: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(92,42)
	b.pressed.connect(action)
	row.add_child(b)
	return b

func setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(14,14)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.075,0.12,0.095,0.87)
	style.set_corner_radius_all(10)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel",style)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",7)
	panel.add_child(box)
	var title := Label.new()
	title.text = "ELY FARM  /  NATIVE ASSET LAB"
	title.add_theme_font_size_override("font_size",20)
	box.add_child(title)
	info_label = Label.new()
	info_label.text = "A01 · Grass / soil PBR specimen · 16 × 14 m · Poly Haven CC0"
	box.add_child(info_label)
	grass_label = Label.new()
	grass_label.text = "Mobile · %d scan/LOD patches · %d grass triangles" % [cluster_count,triangle_estimate]
	box.add_child(grass_label)
	var row := HBoxContainer.new()
	box.add_child(row)
	make_button(row,"Ground",func():set_pose("ground"))
	make_button(row,"Macro",func():set_pose("macro"))
	make_button(row,"Overview",func():set_pose("overview"))
	quality_button = make_button(row,"Detail",func():low_quality=not low_quality;build_grass())
	surface_button=make_button(row,"Natural",func():natural_surface=not natural_surface;apply_ground_maps();build_grass();surface_button.text="Lawn" if natural_surface else "Natural")
	var controls := Label.new()
	controls.text = "WASD + mouse · click ground to look · Esc releases mouse\nMobile: drag left to walk, drag right to look"
	controls.add_theme_font_size_override("font_size",12)
	box.add_child(controls)

func set_pose(key: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.velocity = Vector3.ZERO
	yaw = 0.0
	if key=="macro":
		player.position = Vector3(-1.5,0.02,2.3)
		camera.position.y = 0.33
		pitch = -0.36
		is_frozen = true
	elif key=="soil":
		player.position=Vector3(4.4,0.02,3.8)
		camera.position.y=0.55
		pitch=-0.53
		is_frozen=true
	elif key=="transition":
		player.position=Vector3(0.45,0.02,3.8)
		camera.position.y=0.55
		pitch=-0.53
		is_frozen=true
	elif key=="overview":
		player.position = Vector3(9.0,8.5,10.0)
		camera.position.y = 0.8
		yaw = 0.66
		pitch = -0.53
		is_frozen = true
	else:
		player.position = Vector3(-2.1,0.02,5.1)
		camera.position.y = 1.66
		pitch = -0.26
		is_frozen = false
	player.rotation.y = yaw
	camera.rotation.x = pitch
	if is_instance_valid(grass_root):
		build_grass()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		look(event.relative)
	elif event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x<get_viewport().get_visible_rect().size.x*0.48 and touch_move_id==-1:
				touch_move_id=event.index;touch_origin=event.position;touch_move=Vector2.ZERO
			elif touch_look_id==-1:
				touch_look_id=event.index
		else:
			if event.index==touch_move_id:
				touch_move_id=-1;touch_move=Vector2.ZERO
			if event.index==touch_look_id:
				touch_look_id=-1
	elif event is InputEventScreenDrag:
		if event.index==touch_move_id:
			touch_move=((event.position-touch_origin)/75.0).limit_length(1.0)
		elif event.index==touch_look_id:
			look(event.relative*0.9)

func look(motion: Vector2) -> void:
	yaw -= motion.x*0.003
	pitch = clampf(pitch-motion.y*0.003,-1.35,1.35)
	player.rotation.y = yaw
	camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or is_frozen:
		return
	var input_dir := Input.get_vector("left","right","forward","back")
	if touch_move.length()>0.08:
		input_dir=touch_move
	var direction := player.transform.basis*Vector3(input_dir.x,0,input_dir.y)
	var speed := 4.8 if Input.is_action_pressed("run") else 2.3
	player.velocity.x = direction.x*speed
	player.velocity.z = direction.z*speed
	player.velocity.y = -0.1 if player.is_on_floor() else player.velocity.y-9.81*delta
	player.move_and_slide()
	player.position.x=clampf(player.position.x,-7.6,7.6)
	player.position.z=clampf(player.position.z,-6.5,6.5)
	if player.position.y < -1.0:
		set_pose("ground")
	elif player.position.distance_to(last_grass_center)>2.2:
		build_grass()

func run_qa() -> void:
	var out := ProjectSettings.globalize_path("res://../qa/native-lab")
	DirAccess.make_dir_recursive_absolute(out)
	for quality in [true,false]:
		low_quality = quality
		build_grass()
		for preset in ["ground","macro","overview"]:
			set_pose(preset)
			for i in range(25):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var prefix := "mobile" if quality else "detail"
			img.save_png(out+"/"+prefix+"-"+preset+".png")
			print("NATIVE_FRAME ",prefix," ",preset," clusters=",cluster_count," triangles=",triangle_estimate," fps=",Engine.get_frames_per_second())
	natural_surface=true
	apply_ground_maps()
	low_quality=false
	for preset in ["macro","transition","soil"]:
		set_pose(preset)
		for i in range(25):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out+"/natural-"+preset+".png")
		print("NATIVE_FRAME natural ",preset," - scanned soil/grass transition")
	get_tree().quit(0)

