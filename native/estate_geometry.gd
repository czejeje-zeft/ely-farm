extends Node3D
class_name EstateGeometry
const BASE := "res://assets/generated/"
const WM := BASE+"world/"
var plan:Dictionary
var animal_sites:Array
var special_sites:Array
var crop_sites:Array
var sun:DirectionalLight3D
var roots:Dictionary={}
var quality:int=0
var crop_batches:Array[MultiMeshInstance3D]=[]
var source_counts:Dictionary={}
var foliage:EstateFoliage
var defer_legacy_near_build_a129:bool=false
var static_parts:Array[Node3D]=[]
var courtyard_relief:ShaderMaterial
var world_environment:Environment
var main_gate:EstateGate
var hydrography:Node3D
var botanical_candidate_count:int=0
var terrain_materials:Array[ShaderMaterial]=[]
var material_audit:Dictionary={"glass":0,"wood":0,"stone":0,"plant_alpha":0,"planter_soil":0}

func v(x:float,z:float,y:float=0.0)->Vector3:
	return Vector3(x-200.0,y,z-125.0)
func read_data(path:String)->Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
func make_mat(color:Color,rough:float=.9)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=rough
	return m
func plane_rect(x:float,z:float,w:float,d:float,h:float,mat:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(w,d)
	node.mesh=mesh;node.material_override=mat;node.position=v(x+w*.5,z+d*.5,h)
	add_child(node)
	return node
func box_visual(x:float,z:float,w:float,d:float,h:float,y:float,mat:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=Vector3(w,h,d)
	node.mesh=mesh;node.material_override=mat;node.position=v(x+w*.5,z+d*.5,y+h*.5)
	add_child(node)
	return node
func collider(x:float,z:float,w:float,d:float,h:float,base:float=0.0)->void:
	var body:=StaticBody3D.new();var shape:=CollisionShape3D.new();var b:=BoxShape3D.new()
	b.size=Vector3(w,h,d);shape.shape=b;body.position=v(x+w*.5,z+d*.5,base+h*.5);body.add_child(shape);add_child(body)

func build(progress:Callable)->void:
	plan=read_data(BASE+"world-plan.json")
	animal_sites=read_data(WM+"animal-sites.json")
	special_sites=read_data(WM+"special-sites.json")
	crop_sites=read_data(WM+"crop-sites.json")
	assert(plan["points"].size()==171 and animal_sites.size()==206 and crop_sites.size()==14805)
	progress.call("Building terrain and river…",0.14)
	setup_environment()
	build_terrain()
	await get_tree().process_frame
	progress.call("Loading house, farm and greenhouse…",0.34)
	for name in ["home","greenhouse","farm"]:
		var model:=load_scene_model(name)
		if model:
			model.position=v(129,35)
			model.name="Estate_"+name
			roots[name]=model
			add_child(model)
		await get_tree().process_frame
	if "--lookdev-v9" in OS.get_cmdline_user_args():show_v9_exterior_candidate()
	if "--lookdev-bermuda" in OS.get_cmdline_user_args() or "--lookdev-bermuda-eco" in OS.get_cmdline_user_args():adapt_courtyard_shrubs()
	build_architecture_collisions()
	build_fences()
	if wants_gate():
		main_gate=EstateGate.new();main_gate.position=v(400,123,.04);add_child(main_gate)
	progress.call("Placing livestock and farm machines…",0.55)
	for typ in ["cow","sheep","hen","duck","goose","turkey"]:
		var sites:Array=[]
		for a in animal_sites:
			if a["type"]==typ:sites.append(a)
		batch_model(typ,sites)
		await get_tree().process_frame
	batch_model("tractor",[{"x":337,"z":46.5,"rot":1.1}])
	progress.call("Growing the landscape…",0.74)
	build_trees()
	for typ in ["banana","bamboo","palm"]:
		var sites:Array=[]
		for a in special_sites:
			if a["type"]==typ:sites.append(a)
		batch_model(typ,sites)
		await get_tree().process_frame
	progress.call("Preparing crop zones…",0.9)
	build_crops()
	source_counts={"plants":plan["points"].size(),"animals":animal_sites.size(),"crop_positions":crop_sites.size()}
	progress.call("Estate ready",1.0)
	await get_tree().process_frame

func wants_hydrography()->bool:
	return "--water-qa" in OS.get_cmdline_user_args() or "--water-eco-qa" in OS.get_cmdline_user_args() or "--water-play" in OS.get_cmdline_user_args()
func wants_gate()->bool:
	return wants_hydrography() or "--gate-smoke" in OS.get_cmdline_user_args() or "--gate-qa" in OS.get_cmdline_user_args() or "--gate-play" in OS.get_cmdline_user_args()
func soft_lookdev()->bool:
	return "--lookdev-climate" in OS.get_cmdline_user_args() or "--lookdev-soft" in OS.get_cmdline_user_args() or "--lookdev-soft-eco" in OS.get_cmdline_user_args()

func environment_panorama()->Texture2D:
	return load(BASE+"lighting/overcast_soil.hdr") if soft_lookdev() else load(WM+"sky.hdr")

func setup_environment()->void:
	var env:=Environment.new()
	var sky:=Sky.new();sky.radiance_size=Sky.RADIANCE_SIZE_128
	var sky_mat:=PanoramaSkyMaterial.new()
	sky_mat.panorama=environment_panorama();sky_mat.energy_multiplier=.85 if soft_lookdev() else 1.15
	sky.sky_material=sky_mat;env.sky=sky;env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#ccdbe1");env.ambient_light_energy=.35
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	if soft_lookdev():
		env.ambient_light_color=Color("#dbe6e4");env.ambient_light_energy=.62
	# Only capable native Forward+ renders true screen-space AO/indirect light.
	# Compatibility default retains inexpensive baked ground contact shading.
	if RenderingServer.get_current_rendering_method()=="forward_plus" and quality>=2:
		env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy=.72
		env.ssao_enabled=true;env.ssao_radius=1.0;env.ssao_intensity=1.5
		env.ssil_enabled=true;env.ssil_radius=1.5;env.ssil_intensity=.5
		env.glow_enabled=true;env.glow_bloom=.035
		print("M1_FORWARD_RENDERER active SSAO, SSIL and environment sky")

	env.fog_enabled=true;env.fog_light_color=Color("#cbdad6");env.fog_density=.00018;env.fog_sky_affect=0.0
	world_environment=env
	var node:=WorldEnvironment.new();node.environment=env;add_child(node)
	sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-43,-35,0);sun.light_color=Color("#fff0d8");sun.light_energy=.70
	if soft_lookdev():
		sun.light_energy=.24;sun.light_color=Color("#e8f1ee");sun.rotation_degrees=Vector3(-55,-35,0)
	sun.shadow_enabled=quality>=2;sun.directional_shadow_max_distance=65.0;add_child(sun)

func build_terrain()->void:
	var hydro_trial:bool=wants_hydrography()
	var ground:=ShaderMaterial.new()
	ground.shader=preload("res://estate_terrain.gdshader")
	var texs:Dictionary={"ground_macro":WM+"ground-real.jpg","grass_detail":BASE+"terrain/lawn_v5_diff.jpg","grass_normal":BASE+"terrain/lawn_v5_normal.jpg","earth_detail":BASE+"terrain-scans/mud_forest/diffuse.jpg","earth_normal":BASE+"terrain-scans/mud_forest/nor_gl.jpg","earth_rough":BASE+"terrain-scans/mud_forest/rough.jpg","sparse_detail":BASE+"terrain-scans/sparse_grass/diffuse.jpg","sparse_normal":BASE+"terrain-scans/sparse_grass/nor_gl.jpg","leafy_detail":BASE+"terrain-scans/leafy_grass/diffuse.jpg","shade_map":WM+"canopy-shade.png","bed_mask":WM+"bed-material-mask.png","moss_detail":BASE+"courtyard-ground/Ground037/diffuse.jpg","moss_normal":BASE+"courtyard-ground/Ground037/nor_gl.jpg","moss_rough":BASE+"courtyard-ground/Ground037/rough.jpg"}
	for k in texs:ground.set_shader_parameter(k,load(texs[k]))
	ground.set_shader_parameter("contact_map",load(WM+"ground-contact.png"))
	ground.set_shader_parameter("hydro_trial",hydro_trial)
	ground.set_shader_parameter("contact_strength",.48 if soft_lookdev() else 0.0)
	# Split the 400x250 canonical surface without any overlaps or gaps.
	# A denser M1 courtyard patch samples real height maps at vertices;
	# the flat collision surface remains within a few centimetres of it.
	for region in [[0,0,400,16],[0,16,108,50],[146,16,254,50],[0,66,400,184]]:
		plane_rect(region[0],region[1],region[2],region[3],.04,ground)
	courtyard_relief=ground.duplicate() as ShaderMaterial
	terrain_materials=[ground,courtyard_relief]
	courtyard_relief.set_shader_parameter("grass_height",load(BASE+"courtyard-ground/Grass005/displacement.jpg"))
	courtyard_relief.set_shader_parameter("earth_height",load(BASE+"terrain-scans/mud_forest/displacement.jpg"))
	courtyard_relief.set_shader_parameter("relief_center",Vector2(127.0-200.0,41.0-125.0))
	courtyard_relief.set_shader_parameter("relief_half_size",Vector2(19.0,25.0))
	courtyard_relief.set_shader_parameter("relief_strength",.025 if quality>=2 else .012)
	var tile:=plane_rect(108,16,38,50,.04,courtyard_relief)
	tile.name="Rev07_M1_CourtyardRelief";(tile.mesh as PlaneMesh).subdivide_width=95;(tile.mesh as PlaneMesh).subdivide_depth=125
	if hydro_trial:
		# Split only the ground collision surface, exclude the precise ditch cells.
		var xs:Array=[-10,1,3,397,399,427]
		var zs:Array=[-10,1,3,120,126,247,249,260]
		for ix in range(xs.size()-1):
			for iz in range(zs.size()-1):
				var x0:float=xs[ix];var x1:float=xs[ix+1];var z0:float=zs[iz];var z1:float=zs[iz+1]
				var x:float=(x0+x1)*.5;var z:float=(z0+z1)*.5
				var iscut:bool=(x>1 and x<399 and (z>1 and z<3 or z>247 and z<249)) or (x>1 and x<3 and z>3 and z<247) or (x>397 and x<399 and (z>3 and z<120 or z>126 and z<247))
				if not iscut:collider(x0,z0,x1-x0,z1-z0,.26,-.22)
	else:collider(-10,-10,438,270,.26,-.22)
	var outside:=make_mat(Color("#c4d0a6"));outside.albedo_texture=load(WM+"surround.jpg");outside.uv1_scale=Vector3(9,9,1);outside.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plane_rect(-650,-500,650,1250,-.10,outside)
	plane_rect(0,-500,427,500,-.10,outside)
	plane_rect(0,250,427,500,-.10,outside)
	plane_rect(400,0,15,250,-.09,outside)
	plane_rect(447,-500,650,1250,-.10,outside)
	var verge:=make_mat(Color("#70834f"));plane_rect(415,0,12,250,-.09,verge)
	var road:=make_mat(Color("#4b4c49"),.92)
	var shoulder:=make_mat(Color("#b7b39b"))
	plane_rect(416,-150,6,550,.01,road)
	plane_rect(415,-150,1,550,.015,shoulder);plane_rect(422,-150,1,550,.015,shoulder)
	var crossing:=make_mat(Color("#a29b7c"))
	if hydro_trial:
		crossing.albedo_color=Color("#a8a18d");crossing.albedo_texture=load(BASE+"courtyard-ground/Ground037/diffuse.jpg")
		crossing.normal_enabled=true;crossing.normal_texture=load(BASE+"courtyard-ground/Ground037/nor_gl.jpg")
		crossing.uv1_scale=Vector3(8,3,1)
		verge.albedo_color=Color("#c2c2b9");verge.albedo_texture=load(BASE+"terrain/lawn_v5_diff.jpg");verge.uv1_scale=Vector3(8,100,1)
	plane_rect(400,120,16,6,.07,crossing)
	if hydro_trial:
		hydrography=load("res://estate_hydrography.gd").new()
		add_child(hydrography)
		hydrography.build(self,"--water-qa" in OS.get_cmdline_user_args())
	else:
		var water:=make_mat(Color("#407877"),.31)
		water.normal_enabled=true;water.normal_texture=load(WM+"water-normal.png");water.normal_scale=.3;water.uv1_scale=Vector3(6,70,1)
		plane_rect(427,-500,20,1250,-.08,water).name="River_20m"
		# Perimeter ditch width 2m, gate crossing preserved.
		var ditch:=make_mat(Color("#4c8580"),.31)
		for r in [[1,1,398,2],[1,247,398,2],[1,3,2,244],[397,3,2,117],[397,126,2,121]]:
			plane_rect(r[0],r[1],r[2],r[3],.075,ditch)
		for r in [[3,3,394,2],[3,245,394,2],[3,5,2,240],[395,5,2,115],[395,126,2,119]]:
			box_visual(r[0],r[1],r[2],r[3],.22,.04,verge)
	for z in range(-146,400,12):
		plane_rect(418.93,float(z),.14,5,.028,shoulder)

func load_scene_model(n:String)->Node3D:
	var path:=WM+"models/"+n+".glb"
	if not ResourceLoader.exists(path):
		push_error("Missing imported model "+n)
		return null
	var packed:PackedScene=load(path)
	if packed==null:return null
	var model:=packed.instantiate() as Node3D
	if n in ["home","garage-lookdev","home-v9-exterior-lookdev"]:adapt_house_materials(model)
	var instance_path:=WM+"models/"+n+"-instances.json"
	if FileAccess.file_exists(instance_path):
		var groups:Dictionary=read_data(instance_path)
		for key in groups:
			var source:=model.find_child(key,true,false) as MeshInstance3D
			if source==null:
				push_error("Missing GPU batch "+str(key))
				continue
			var mult:=MultiMesh.new();mult.transform_format=MultiMesh.TRANSFORM_3D
			mult.mesh=source.mesh;mult.instance_count=groups[key].size()
			for i in range(mult.instance_count):
				var t:Array=groups[key][i]
				var q:=Quaternion(t[1][0],t[1][1],t[1][2],t[1][3])
				var b:=Basis(q.normalized()).scaled_local(Vector3(t[2][0],t[2][1],t[2][2]))
				mult.set_instance_transform(i,Transform3D(b,Vector3(t[0][0],t[0][1],t[0][2])))
			var batch:=MultiMeshInstance3D.new();batch.name=key+"_instances";batch.multimesh=mult
			source.get_parent().add_child(batch);batch.transform=source.transform
			source.hide()
			# Keep the baked architectural shell visible at long range; only
			# GPU-instanced detail batches are culled with distance on Eco.
			batch.set_meta("group",n)
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			static_parts.append(batch)
	return model

# Apply physical-scale candidate textures without changing structural geometry.
func house_photo_pbr(mat:StandardMaterial3D,key:String,meters:float,tint:Color)->void:
	var base:=BASE+"house-materials/"+key+"/"
	mat.albedo_texture=load(base+"diffuse.jpg")
	mat.albedo_color=tint
	mat.normal_enabled=true;mat.normal_texture=load(base+"nor_gl.jpg");mat.normal_scale=.27 if key.begins_with("brown") or key.begins_with("wood") else .42
	mat.roughness_texture=load(base+"rough.jpg");mat.roughness=1.0
	mat.ao_enabled=true;mat.ao_texture=load(base+"ao.jpg");mat.ao_light_affect=.10
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar=true;mat.uv1_world_triplanar=true
	mat.uv1_triplanar_sharpness=8.0
	mat.uv1_scale=Vector3.ONE/meters;mat.uv1_offset=Vector3.ZERO
	mat.metallic=0.0;mat.metallic_specular=.22

func adapt_house_materials(model:Node3D)->void:
	# glTF transmission is not a reliable real-time material in GL Compatibility.
	# The archive GLBs remain untouched; replace only named home surfaces.
	var visited:Dictionary={}
	var nodes:=model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D:nodes.append(model)
	for node in nodes:
		var mesh:Mesh=node.mesh
		if mesh==null or visited.has(mesh.get_instance_id()):continue
		visited[mesh.get_instance_id()]=true
		for i in range(mesh.get_surface_count()):
			var original:Material=mesh.surface_get_material(i)
			if not original is StandardMaterial3D:continue
			var label:=original.resource_name.to_lower()
			if "architectural glass" in label or "architectural glazing" in label:
				var glazing:=ShaderMaterial.new()
				glazing.resource_name="ElyFarm Native Glazing M1"
				glazing.shader=preload("res://estate_glazing.gdshader")
				glazing.set_shader_parameter("environment_panorama",environment_panorama())
				mesh.surface_set_material(i,glazing);material_audit["glass"]+=1
			elif "tropical hardwood" in label or "dark hardwood" in label or (soft_lookdev() and "deck timber board" in label):
				var wood:=original.duplicate() as StandardMaterial3D
				wood.albedo_color=Color(.73,.64,.54) if "oiled" in label else Color(.56,.47,.37)
				wood.roughness=.89;wood.metallic=0.0;wood.metallic_specular=.17;wood.normal_scale=.48
				wood.roughness_texture=null
				wood.uv1_triplanar=true;wood.uv1_world_triplanar=true;wood.uv1_triplanar_sharpness=8.0
				wood.uv1_scale=Vector3(.66,.66,.66);wood.uv1_offset=Vector3.ZERO
				if soft_lookdev():
					if "deck timber board" in label:
						house_photo_pbr(wood,"wood_floor_deck",1.8,Color(.68,.67,.65))
					else:
						house_photo_pbr(wood,"brown_planks_08",1.0,Color(.45,.39,.34) if "dark" in label else Color(.60,.52,.45))
				mesh.surface_set_material(i,wood);material_audit["wood"]+=1
			elif "fieldstones" in label or "weathered natural grey stone" in label:
				var stone:=original.duplicate() as StandardMaterial3D
				stone.albedo_color=Color(.82,.82,.79);stone.roughness=.89
				stone.uv1_triplanar=true;stone.uv1_world_triplanar=true;stone.uv1_triplanar_sharpness=10.0
				stone.uv1_scale=Vector3(.75,.75,.75);stone.uv1_offset=Vector3.ZERO;stone.normal_scale=.45
				if soft_lookdev():
					# Solid rock texture on actual individual stones, not fake repeated
					# mortar printed within each 3D stone.
					house_photo_pbr(stone,"rock_01",1.5,Color(.79,.78,.76))
				mesh.surface_set_material(i,stone);material_audit["stone"]+=1
			elif "flower" in label or "fern source" in label or "shrub source" in label:
				var foliage_mat:=original.duplicate() as StandardMaterial3D
				var atlas:=""
				if "flower2" in label:atlas="flower_gazania"
				elif "flower3" in label:atlas="flower_ursinia"
				elif "fern source" in label:atlas="fern_02"
				elif "shrub source" in label:atlas="nettle_plant"
				if not atlas.is_empty():
					foliage_mat.albedo_texture=load(BASE+"courtyard-plants/"+atlas+".png")
				foliage_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				foliage_mat.alpha_scissor_threshold=.36
				foliage_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
				foliage_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				foliage_mat.albedo_color=Color(.81,.86,.76)
				foliage_mat.roughness=.92;foliage_mat.metallic_specular=.15;foliage_mat.normal_scale=.42
				mesh.surface_set_material(i,foliage_mat);material_audit["plant_alpha"]+=1
			elif "dark moist tropical soil" in label:
				var soil:=original.duplicate() as StandardMaterial3D
				soil.albedo_texture=load(BASE+"terrain-scans/mud_forest/diffuse.jpg")
				soil.normal_enabled=true;soil.normal_texture=load(BASE+"terrain-scans/mud_forest/nor_gl.jpg");soil.normal_scale=.44
				soil.roughness=.94;soil.metallic_specular=.1
				soil.uv1_world_triplanar=true;soil.uv1_triplanar=true;soil.uv1_scale=Vector3(.44,.44,.44);soil.uv1_offset=Vector3.ZERO
				mesh.surface_set_material(i,soil);material_audit["planter_soil"]+=1
	print("M1_HOUSE_MATERIAL_AUDIT ",JSON.stringify(material_audit))

func show_v9_exterior_candidate()->void:
	# Preview only. Source envelope spans x[-4.04,10.96], z[-9.17,8.83];
	# align it exactly to approved [122,137] × [26,44] envelope. No
	# unreviewed interior furniture or altered layout is promoted to game.
	var candidate:=load_scene_model("home-v9-exterior-lookdev")
	if candidate==null:return
	var base:Node3D=roots["home"]
	for child in base.find_children("*","MeshInstance3D",true,false):child.hide()
	for child in base.find_children("*","MultiMeshInstance3D",true,false):
		var label:=String(child.name)
		if not label.begins_with("batch_") or int(label.substr(6,3))<7:child.hide()
	candidate.position=v(126.04,35.17,0.0);candidate.name="M1_V9ExteriorCandidate"
	add_child(candidate)

func build_architecture_collisions()->void:
	# Exact footprints follow existing Rev07 visual geometry. Outdoor free roam:
	# true doorway/wall collision and room interactions are the next milestone.
	var rects=[
	 [122,26,15,9,3.4],[129,35,8,9,3.4],[130,50,12,8,2.8],
	 [175,132,10,20,4.9],[185,132,15,20,5.6],
	 [322,27,12,20,4.5],[336,27,10,12,4.2],[302,27,10,12,4],[314,27,5,12,3.5],
	 [276,27,6,10,3.1],[284,27,4,6,3],[290,27,8,8,3.2],
	 [147,82,16,20,4.4],[97,222,12,12,3.4],[137,177,14,20,4.2],
	 [151,177,8,8,3.2],[151,187,6,6,2.4],[187,182,10,12,3.4],[198,182,6,6,2.3],
	 [267,137,10,6,2.6],[242,190,5,3,2.25],[287,192,8,6,2.8],[327,192,6,5,2.8],[352,173,7,7,2.8],[362,173,6,7,2.8]
	]
	for r in rects:collider(r[0],r[1],r[2],r[3],r[4],.04)
	# Garage remains a preview-only M1 candidate until inspected. Source base
	# nominal 13×9 m is scaled to the canonical 12×8 m footprint; eaves overhang.
	if "--lookdev-garage" in OS.get_cmdline_user_args():
		var garage:=load_scene_model("garage-lookdev")
		if garage:
			garage.position=v(136,54,.04);garage.scale=Vector3(12.0/13.0,.80,8.0/9.0)
			garage.name="M1_GarageCandidate";add_child(garage)
	else:
		var wall:=make_mat(Color("#807468"));var roof:=make_mat(Color("#3f3b34"))
		box_visual(130,50,12,8,2.8,.04,wall)
		box_visual(129.7,49.7,12.6,8.6,.24,2.84,roof)
	# Water pond in duck and goose yards (concept positions).
	var pond:=make_mat(Color("#4a8586"),.3)
	plane_rect(288,201,24,12,.09,pond)
	plane_rect(329,201,17,12,.09,pond)

func fence_segment(a:Vector3,b:Vector3,posts:Array[Transform3D],rails:Array[Transform3D],gap:bool=false)->void:
	var d:=b-a;var length:=d.length()
	var n:=maxi(1,int(ceil(length/5.0)))
	for k in range(n+1):
		var p:=a+d*float(k)/float(n)
		if gap and absf(p.z+2.0)<4.0:continue
		posts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.13,1.25,.13)),p+Vector3.UP*.65))
	for k in range(n):
		var t0:=float(k)/n;var t1:=float(k+1)/n
		var p0:=a+d*t0;var p1:=a+d*t1;var mid:=(p0+p1)*.5
		if gap and absf(mid.z+2.0)<4.0:continue
		var angle:=atan2(-d.z,d.x)
		var basis:=Basis(Vector3.UP,angle).scaled_local(Vector3(p0.distance_to(p1),.055,.055))
		for h in [.49,1.05]:rails.append(Transform3D(basis,mid+Vector3.UP*h))

func multi_mesh(mesh:Mesh,transforms:Array[Transform3D],mat:Material=null)->MultiMeshInstance3D:
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=transforms.size()
	for i in range(transforms.size()):mm.set_instance_transform(i,transforms[i])
	var obj:=MultiMeshInstance3D.new();obj.multimesh=mm
	if mat:obj.material_override=mat
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality>=2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj);return obj

func build_fences()->void:
	var posts:Array[Transform3D]=[];var rails:Array[Transform3D]=[]
	if is_instance_valid(hydrography):
		build_wire_perimeter()
	else:
		var corners:=[v(0,0),v(400,0),v(400,250),v(0,250)]
		for i in range(4):fence_segment(corners[i],corners[(i+1)%4],posts,rails,i==1)
	for key in ["sapi","domba","ayam","kalkun","itik","angsa","isolation"]:
		var r:Array=plan["zones"][key]
		var xy:=[v(r[0],r[1]),v(r[0]+r[2],r[1]),v(r[0]+r[2],r[1]+r[3]),v(r[0],r[1]+r[3])]
		for i in range(4):fence_segment(xy[i],xy[(i+1)%4],posts,rails)
	var cube:=BoxMesh.new();cube.size=Vector3.ONE
	multi_mesh(cube,posts,make_mat(Color("#657365")));multi_mesh(cube,rails,make_mat(Color("#91998c")))
	# Outer fence collision with exact gate at z 119-127.
	collider(-.12,0,.24,250,1.2);collider(0,-.12,400,.24,1.2);collider(0,249.88,400,.24,1.2)
	collider(399.88,0,.24,119,1.2);collider(399.88,127,.24,123,1.2)

func build_wire_perimeter()->void:
	var panels:Array[Transform3D]=[];var posts:Array[Transform3D]=[];var braces:Array[Transform3D]=[]
	var segments:Array=[[v(0,0),v(400,0)],[v(400,0),v(400,119)],[v(400,127),v(400,250)],[v(400,250),v(0,250)],[v(0,250),v(0,0)]]
	for pair in segments:
		var a:Vector3=pair[0];var b:Vector3=pair[1];var delta:=b-a
		var n:=ceili(delta.length()/5.0);var angle:=atan2(-delta.z,delta.x)
		var rot:=Basis(Vector3.UP,angle)
		for k in range(n+1):
			var p:=a+delta*float(k)/n
			posts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.10,1.61,.10)),p+Vector3.UP*.80))
		for k in range(n):
			var p0:=a+delta*float(k)/n;var p1:=a+delta*float(k+1)/n;var mid:=(p0+p1)*.5
			var span:=p0.distance_to(p1)
			panels.append(Transform3D(rot.scaled_local(Vector3(span/5.0,1,1)),mid+Vector3.UP*.80))
			for h in [.145,1.455]:
				braces.append(Transform3D(rot.scaled_local(Vector3(span,.033,.033)),mid+Vector3.UP*h))
	# Generate an alpha-masked galvanized wire swatch in the correct panel ratio.
	var im:=Image.create(1024,256,true,Image.FORMAT_RGBA8)
	for y in range(256):
		for x in range(1024):
			var u:float=(float(x)+.5)/1024.0*5.0
			var v0:float=(float(y)+.5)/256.0*1.30
			var d1:float=absf(fposmod(u+v0,.125)-.0625)
			var d2:float=absf(fposmod(u-v0,.125)-.0625)
			var coverage:float=1.0-smoothstep(.002,.007,minf(d1,d2))
			im.set_pixel(x,y,Color(.58,.61,.60,coverage))
	im.generate_mipmaps()
	var wire:=make_mat(Color.WHITE,.57);wire.albedo_texture=ImageTexture.create_from_image(im);wire.metallic=.65
	wire.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;wire.alpha_scissor_threshold=.30;wire.cull_mode=BaseMaterial3D.CULL_DISABLED
	wire.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad:=QuadMesh.new();quad.size=Vector2(5,1.30)
	var cube:=BoxMesh.new();cube.size=Vector3.ONE
	var steel:=make_mat(Color("#536062"),.56);steel.metallic=.6
	multi_mesh(cube,posts,steel);multi_mesh(cube,braces,steel)
	var mm:=multi_mesh(quad,panels,wire);mm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func parts(node:Node,parent_transform:Transform3D,output:Array)->void:
	var t:=parent_transform
	if node is Node3D:t=parent_transform*node.transform
	if node is MeshInstance3D and node.mesh:
		output.append({"mesh":node.mesh,"transform":t,"material":node.material_override})
	for child in node.get_children():parts(child,t,output)

func batch_model(n:String,sites:Array)->void:
	if sites.is_empty():return
	var model:=load_scene_model(n)
	if model==null:return
	var found:Array=[]
	parts(model,Transform3D.IDENTITY,found)
	for part in found:
		var transforms:Array[Transform3D]=[]
		for a in sites:
			var rot:=float(a.get("rot",0))
			var t:=Transform3D(Basis(Vector3.UP,rot),v(float(a["x"]),float(a["z"]),.04))
			transforms.append(t*part["transform"])
		var obj:=multi_mesh(part["mesh"],transforms,part["material"])
		obj.name="Batch_"+n
		obj.set_meta("group","actor")
		static_parts.append(obj)
	model.free()

func build_trees()->void:
	foliage=EstateFoliage.new();foliage.quality=quality;foliage.lazy_legacy_near_enabled=defer_legacy_near_build_a129
	add_child(foliage)
	foliage.build(plan["points"])
	for p in plan["points"]:
		if p["category"]=="lebah":
			var x:=float(p["x"]);var z:=float(p["y"])
			box_visual(x-.4,z-.3,.8,.6,.48,.75,make_mat(Color("#b68e54")))

func crop_mesh(kind:int)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(5):
		var a:=k*2.399
		var right:=Vector3(cos(a),0,sin(a))
		var cross:=Vector3(-right.z,0,right.x)
		var height:=.43 if kind==0 else (.9 if kind==1 else .36)
		var width:=.045 if kind==1 else .035
		var tip:=right*.16+Vector3.UP*height
		for p in [cross*width,-cross*width,tip]:
			st.add_vertex(p)
	st.generate_normals()
	var mesh:=st.commit();var color:=Color("#68914a") if kind==0 else (Color("#689844") if kind==1 else Color("#789d54"))
	var mat:=make_mat(color);mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	return mesh

func build_crops()->void:
	var meshes:Array[ArrayMesh]=[crop_mesh(0),crop_mesh(1),crop_mesh(2)]
	var bins:Dictionary={}
	for p in crop_sites:
		var x:=float(p[0]);var z:=float(p[1]);var name:String=p[2]
		var typ:=0 if name in ["grass","solarforage","sela_feed"] else (1 if name=="feedcrop" else 2)
		var key:=str(int(x/25.0))+":"+str(int(z/25.0))+":"+str(typ)
		if not bins.has(key):bins[key]={"type":typ,"items":[]}
		var spacing:=float(p[3])
		var basis:=Basis(Vector3.UP,float(p[4])).scaled(Vector3(spacing,1,spacing))
		bins[key]["items"].append(Transform3D(basis,v(x,z,.07)))
	for key in bins:
		var bucket:Dictionary=bins[key]
		var transforms:Array[Transform3D]=[];transforms.assign(bucket["items"])
		var node:=multi_mesh(meshes[bucket["type"]],transforms)
		node.visibility_range_end=42.0 if quality==0 else 65.0
		node.visibility_range_end_margin=4.0;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crop_batches.append(node)



func adapt_courtyard_shrubs()->void:
	# Original 73 generic ornamental shrub placements, preserve actual world
	# centers and do not replace flowering plants or fern species.
	var batch:MultiMeshInstance3D
	for node in static_parts:
		if node.get_meta("group","")=="home" and node.name=="batch_010_instances":
			batch=node as MultiMeshInstance3D;break
	if not is_instance_valid(batch):return
	var paths:Array=["anthurium_botany_01_a-mid","anthurium_botany_01_b-mid","calathea_orbifolia_01_a-mid","calathea_orbifolia_01_c-mid","shrub_04-mid"]
	var collections:Array=[]
	for path in paths:
		var scene:=load(BASE+"plant-a12/"+str(path)+".glb") as PackedScene
		assert(scene)
		var model:=scene.instantiate();var source:=model as MeshInstance3D
		if not source:
			var nodes:=model.find_children("*","MeshInstance3D",true,false)
			assert(not nodes.is_empty());source=nodes[0]
		var mesh:=source.mesh as ArrayMesh
		for i in range(mesh.get_surface_count()):
			var mat:=mesh.surface_get_material(i) as StandardMaterial3D
			if mat:
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		collections.append({"mesh":mesh,"transforms":[],"bounds":mesh.get_aabb()})
		model.free()
	var original:=batch.multimesh.mesh.get_aabb()
	for i in range(batch.multimesh.instance_count):
		var t:Transform3D=batch.global_transform*batch.multimesh.get_instance_transform(i)
		var bounds:AABB=t*original
		var rec:Dictionary=collections[i%collections.size()]
		var src:AABB=rec["bounds"]
		var diameter:float=maxf(bounds.size.x,bounds.size.z)
		var scale:float=clampf(diameter/maxf(src.size.x,src.size.z),.52,1.18)
		var rot:=Basis(Vector3.UP,float(i)*2.399).scaled_local(Vector3.ONE*scale)
		var localbase:=Vector3(src.get_center().x,src.position.y,src.get_center().z)
		var worldbase:=Vector3(bounds.get_center().x,maxf(bounds.position.y,.045),bounds.get_center().z)
		rec["transforms"].append(Transform3D(rot,worldbase-rot*localbase))
		botanical_candidate_count+=1
	for rec in collections:
		var array:Array[Transform3D]=[];array.assign(rec["transforms"])
		var obj:=multi_mesh(rec["mesh"],array)
		obj.name="OriginalShrubSites_BotanicalCandidate"
		obj.visibility_range_end=45 if quality==0 else 70
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if quality==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	batch.hide()
	print("BOTANICAL_SITE_CANDIDATE ",botanical_candidate_count," original shrub sites retained")
