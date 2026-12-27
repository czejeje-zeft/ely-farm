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
var tree_materials:Array[StandardMaterial3D]=[]
var static_parts:Array[Node3D]=[]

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
	build_architecture_collisions()
	build_fences()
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

func setup_environment()->void:
	var env:=Environment.new()
	var sky:=Sky.new();var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("#7da6c4");sky_mat.sky_horizon_color=Color("#c9dfdb")
	sky_mat.ground_bottom_color=Color("#526744");sky_mat.ground_horizon_color=Color("#c9d1aa")
	sky.sky_material=sky_mat;env.sky=sky;env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#ccdbe1");env.ambient_light_energy=.35
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true;env.fog_light_color=Color("#cbdad6");env.fog_density=.00018
	var node:=WorldEnvironment.new();node.environment=env;add_child(node)
	sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-43,-35,0);sun.light_color=Color("#fff0d8");sun.light_energy=.82
	sun.shadow_enabled=quality>=2;sun.directional_shadow_max_distance=65.0;add_child(sun)

func build_terrain()->void:
	var ground:=ShaderMaterial.new()
	ground.shader=preload("res://estate_terrain.gdshader")
	var texs:Dictionary={"ground_macro":WM+"ground-real.jpg","grass_detail":BASE+"terrain/lawn_v5_diff.jpg","grass_normal":BASE+"terrain/lawn_v5_normal.jpg","earth_detail":BASE+"terrain-scans/mud_forest/diffuse.jpg","earth_normal":BASE+"terrain-scans/mud_forest/nor_gl.jpg","earth_rough":BASE+"terrain-scans/mud_forest/rough.jpg"}
	for k in texs:ground.set_shader_parameter(k,load(texs[k]))
	plane_rect(0,0,400,250,.04,ground).name="Rev07_400x250"
	collider(-10,-10,438,270,.26,-.22)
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
	plane_rect(400,120,16,6,.07,make_mat(Color("#a29b7c")))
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
	# Small detached garage, not in original detailed farm group, preserve footprint.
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
		var basis:=Basis(Vector3.UP,angle).scaled(Vector3(p0.distance_to(p1),.055,.055))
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
	var corners:=[v(0,0),v(400,0),v(400,250),v(0,250)]
	for i in range(4):fence_segment(corners[i],corners[(i+1)%4],posts,rails,i==1)
	for key in ["sapi","domba","ayam","kalkun","itik","angsa","isolation"]:
		var r:Array=plan["zones"][key]
		var xy:=[v(r[0],r[1]),v(r[0]+r[2],r[1]),v(r[0]+r[2],r[1]+r[3]),v(r[0],r[1]+r[3])]
		for i in range(4):fence_segment(xy[i],xy[(i+1)%4],posts,rails)
	var cube:=BoxMesh.new();cube.size=Vector3.ONE
	multi_mesh(cube,posts,make_mat(Color("#657365")));multi_mesh(cube,rails,make_mat(Color("#91998c")))
	# Outer fence collision with exact gate at z 119–127.
	collider(-.12,0,.24,250,1.2);collider(0,-.12,400,.24,1.2);collider(0,249.88,400,.24,1.2)
	collider(399.88,0,.24,119,1.2);collider(399.88,127,.24,123,1.2)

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

func tree_height(p:Dictionary)->float:
	match p.get("category",""):
		"kayu":return 15.0
		"naungan":return 9.4
		"hias":return 2.0
		"pepaya":return 3.15
		"naga":return 1.8
	return 6.8

func tree_transforms(x:float,z:float,h:float,crown:float,rot:float,out:Array[Transform3D])->void:
	for i in range(2):
		var basis:=Basis(Vector3.UP,rot+i*PI*.5).scaled(Vector3(crown*2.3,h,1))
		out.append(Transform3D(basis,v(x,z,h*.5+.04)))

func build_trees()->void:
	var quad:=QuadMesh.new();quad.size=Vector2.ONE
	for n in ["tree-photo.png","tree-photo2.png"]:
		var m:=make_mat(Color("#e3e9d3"))
		m.albedo_texture=load(WM+n);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=.3;m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tree_materials.append(m)
	var variants:Array=[[],[]]
	var rng:=RandomNumberGenerator.new();rng.seed=62419
	var serial:=0
	for p in plan["points"]:
		var cat:String=p["category"]
		var x:=float(p["x"]);var z:=float(p["y"])
		if cat in ["bambu","sagu","pisang"]:continue
		if cat=="lebah":
			box_visual(x-.4,z-.3,.8,.6,.48,.75,make_mat(Color("#b68e54")));continue
		var h:=tree_height(p);var crown:=float(p["r"])
		var t:Array[Transform3D]=[]
		tree_transforms(x,z,h,crown,rng.randf_range(0,TAU),t)
		variants[serial%2].append_array(t);serial+=1
	# Perimeter and outside forest remain photo LOD at all times on Eco.
	for x in range(-190,655,19):
		for z in range(-205,465,19):
			if (x>-18 and x<410 and z>-18 and z<270) or (x>410 and x<464):continue
			if rng.randf()<.28:continue
			var t:Array[Transform3D]=[]
			tree_transforms(x+rng.randf_range(0,7),z+rng.randf_range(0,7),rng.randf_range(11,19),rng.randf_range(4,7),rng.randf_range(0,TAU),t)
			variants[serial%2].append_array(t);serial+=1
	for i in range(2):
		var transforms:Array[Transform3D]=[];transforms.assign(variants[i])
		multi_mesh(quad,transforms,tree_materials[i])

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

