extends Node3D
class_name EstateFoliage
const BASE:="res://assets/generated/foliage/"
const WORLD:="res://assets/generated/world/"
var quality:int=0
var player:EstatePlayer
var groups:Dictionary={}
var candidates:Array[Dictionary]=[]
var near_tree:PackedScene
var lazy_legacy_near_enabled:bool=false
var defer_near_to_successor:bool=false
var near_resource_loads:int=0
var near_resource_failures:int=0
var active:Dictionary={}
var elapsed:float=0.0
var last_position:=Vector3.INF
var billboard_count:int=0
var flower_count:int=0
var shrub_count:int=0
var cards:Array[MultiMeshInstance3D]=[]
var card_mats:Array[StandardMaterial3D]=[]
var card_base_colors:Array[Color]=[]

func load_packed(key:String)->ArrayMesh:
	var shapes:Array=JSON.parse_string(FileAccess.get_file_as_string(BASE+key+".json"))
	var bin:=FileAccess.get_file_as_bytes(BASE+key+".bin")
	var result:=ArrayMesh.new()
	for shape in shapes:
		var vertices:=PackedVector3Array();var normals:=PackedVector3Array();var uvs:=PackedVector2Array();var indices:=PackedInt32Array()
		var count:=int(shape["verts"])
		vertices.resize(count);normals.resize(count);uvs.resize(count)
		for i in range(count):
			var a:=int(shape["pos"])+i*12;vertices[i]=Vector3(bin.decode_float(a),bin.decode_float(a+4),bin.decode_float(a+8))
			a=int(shape["normal"])+i*12;normals[i]=Vector3(bin.decode_float(a),bin.decode_float(a+4),bin.decode_float(a+8))
			a=int(shape["uv"])+i*8;uvs[i]=Vector2(bin.decode_float(a),bin.decode_float(a+4))
		indices.resize(int(shape["indices"]))
		for i in range(indices.size()):indices[i]=bin.decode_u32(int(shape["index"])+i*4)
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uvs;arrays[Mesh.ARRAY_INDEX]=indices
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var m:=StandardMaterial3D.new()
		var name:String=shape["textures"][0]
		m.albedo_texture=load(BASE+name);m.roughness=.92
		m.normal_enabled=false # packed source tangents are not provided
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.cull_mode=BaseMaterial3D.CULL_DISABLED # packed Three.js winding differs from native clockwise meshes
		if name.ends_with(".png"):m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;m.alpha_scissor_threshold=.35
		result.surface_set_material(result.get_surface_count()-1,m)
	return result

func group_key(x:float,z:float,typ:int)->String:
	return "%d:%d:%d"%[floori(x/65.0),floori(z/65.0),typ]

func add_card(x:float,z:float,h:float,crown:float,rot:float,typ:int,eligible:bool)->void:
	var id:=group_key(x,z,typ)
	if not groups.has(id):groups[id]={"typ":typ,"positions":[]}
	var poses:Array=groups[id]["positions"]
	var idx:=poses.size()
	var position:=Vector3(x-200,.04,z-125)
	var entry:Dictionary={"position":position,"height":h,"crown":crown,"rot":rot,"typ":typ,"id":id,"idx":idx,"poses":[]}
	for q in range(2):
		var b:=Basis(Vector3.UP,rot+q*PI*.5).scaled_local(Vector3(crown*2.3,h,1))
		var tf:=Transform3D(b,position+Vector3.UP*h*.5)
		poses.append(tf);entry["poses"].append(tf)
	if eligible:candidates.append(entry)
	billboard_count+=1

func height_for(cat:String)->float:
	match cat:
		"kayu":return 15.0
		"naungan":return 9.4
		"pepaya":return 3.15
		"naga":return 1.8
	return 6.8

func batch_mesh(mesh:Mesh,transforms:Array[Transform3D],material:Material=null)->MultiMeshInstance3D:
	var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh;multi.instance_count=transforms.size()
	for i in range(transforms.size()):multi.set_instance_transform(i,transforms[i])
	var obj:=MultiMeshInstance3D.new();obj.multimesh=multi
	if material:obj.material_override=material
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj);return obj

func build(points:Array)->void:
	var quad:=QuadMesh.new();quad.size=Vector2.ONE
	for n in ["tree-photo.png","tree-photo2.png"]:
		var m:=StandardMaterial3D.new();m.albedo_color=Color("#d0dcc6");m.roughness=.96
		m.albedo_texture=load(WORLD+n);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;m.alpha_scissor_threshold=.30
		m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		card_mats.append(m)
	# Historical scenes keep exact original eager behavior unless opt-in.
	lazy_legacy_near_enabled=lazy_legacy_near_enabled or "--lazy-legacy-foliage" in OS.get_cmdline_user_args()
	if not lazy_legacy_near_enabled:near_tree=load(BASE+"tree-near.glb")
	var fern:=load_packed("fern");var flower:=load_packed("flower2")
	var shrubs:Array[Transform3D]=[];var blossoms:Array[Transform3D]=[]
	var rng:=RandomNumberGenerator.new();rng.seed=62419
	var serial:=0
	var soft:bool="--lookdev-climate" in OS.get_cmdline_user_args() or "--lookdev-soft" in OS.get_cmdline_user_args() or "--lookdev-soft-eco" in OS.get_cmdline_user_args()
	if soft:
		for k in range(4):
			var mat:=card_mats[0].duplicate() as StandardMaterial3D
			mat.albedo_texture=load("res://assets/generated/tree-candidates/broadleaf-card-"+str(k)+".png")
			mat.albedo_color=Color("#b2c3b0");mat.alpha_scissor_threshold=.24
			card_mats.append(mat)
	for m in card_mats:card_base_colors.append(m.albedo_color)
	for p in points:
		var cat:String=p["category"]
		var x:=float(p["x"]);var z:=float(p["y"])
		if cat in ["bambu","sagu","pisang","lebah"]:continue
		if cat=="hias":
			var is_flower:bool=p["species"]=="Bunga pukul delapan"
			for i in range(5 if is_flower else 3):
				var sc:=.8 if is_flower else 1.35
				var t:=Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*sc),Vector3(x-200+rng.randf_range(-.45,.45),.04,z-125+rng.randf_range(-.45,.45)))
				if is_flower:blossoms.append(t)
				else:shrubs.append(t)
			if is_flower:flower_count+=1
			else:shrub_count+=1
			continue
		add_card(x,z,height_for(cat),float(p["r"]),rng.randf_range(0,TAU),serial%2,cat in ["buah","naungan","kayu"])
		serial+=1
	# Surrounding forest stays on photo impostors, in irregular groves rather
	# than an artificial grid. Canonical estate sites above are not shifted.
	for x in range(-205,655,17):
		for z in range(-220,470,17):
			if (x>-19 and x<414 and z>-19 and z<270) or (x>410 and x<465):continue
			var noise_density:=sin(float(x)*.045+cos(float(z)*.023))*sin(float(z)*.041)
			if rng.randf()>.67+noise_density*.26:continue
			add_card(x+rng.randf_range(-7.5,7.5),z+rng.randf_range(-7.5,7.5),rng.randf_range(10,20),rng.randf_range(3.8,7.2),rng.randf_range(0,TAU),serial%2,false)
			serial+=1
	# Dense irregular buffer and understory strictly beyond the canonical estate
	# boundary. Do not alter housing/plant coordinates or road/river corridor.
	if soft:
		for x in range(-20,421,10):
			for z in [-14,-24,-39]:
				if x>405:continue
				if rng.randf()<.83:
					var h:=rng.randf_range(9,18)
					var typ:=rng.randi_range(2,5) if rng.randf()<.32 else rng.randi_range(0,1)
					add_card(x+rng.randf_range(-3.0,3.0),z+rng.randf_range(-2.0,2.0),h,h*rng.randf_range(.31,.48),rng.randf_range(0,TAU),typ,false)
				if rng.randf()<.38:
					add_card(x+rng.randf_range(-3.0,3.0),z+rng.randf_range(-2.0,2.0),rng.randf_range(3.0,6.0),rng.randf_range(2.1,3.8),rng.randf_range(0,TAU),rng.randi_range(0,1),false)
	for key in groups:
		var group:Dictionary=groups[key]
		var poses:Array[Transform3D]=[];poses.assign(group["positions"])
		var obj:=batch_mesh(quad,poses,card_mats[group["typ"]])
		obj.visibility_range_end=720.0;obj.visibility_range_end_margin=30.0
		group["node"]=obj;cards.append(obj)
	if not shrubs.is_empty():
		var batch:=batch_mesh(fern,shrubs);batch.visibility_range_end=46.0
	if not blossoms.is_empty():
		var batch:=batch_mesh(flower,blossoms);batch.visibility_range_end=45.0

func set_card_visible(entry:Dictionary,visible:bool)->void:
	var obj:MultiMeshInstance3D=groups[entry["id"]]["node"]
	for i in range(2):
		var t:Transform3D=entry["poses"][i]
		if not visible:t=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),t.origin+Vector3.DOWN*2)
		obj.multimesh.set_instance_transform(int(entry["idx"])+i,t)

func ensure_near_resource()->bool:
	if near_tree!=null:return true
	near_tree=load(BASE+"tree-near.glb") as PackedScene if ResourceLoader.exists(BASE+"tree-near.glb") else null
	if near_tree==null:near_resource_failures+=1;return false
	near_resource_loads+=1;return true

func retire_near()->void:
	defer_near_to_successor=true
	for id in active.keys():
		var n:Node3D=active[id]
		if is_instance_valid(n):n.hide();n.queue_free()
	active.clear();near_tree=null;last_position=Vector3.INF

func update_near(force:bool=false)->void:
	if defer_near_to_successor:return
	if not is_instance_valid(player):return
	if not force and player.position.distance_to(last_position)<1.6:return
	last_position=player.position
	var ranked:Array=[]
	var cap:=1 if quality==0 else (2 if quality==1 else 4)
	var radius:=17.5 if quality==0 else (23.0 if quality==1 else 30.0)
	for i in range(candidates.size()):
		var c:Dictionary=candidates[i]
		var dist:float=player.position.distance_to(c["position"])
		if dist<radius+ (2.0 if active.has(i) else 0.0):ranked.append({"id":i,"dist":dist})
	ranked.sort_custom(func(a,b):return a["dist"]<b["dist"])
	var chosen:Dictionary={}
	for i in range(mini(cap,ranked.size())):chosen[ranked[i]["id"]]=true
	for id in active.keys():
		if not chosen.has(id):
			set_card_visible(candidates[id],true)
			active[id].queue_free();active.erase(id)
	for id in chosen:
		if active.has(id):continue
		var c:Dictionary=candidates[id]
		# Never hide the card if fallback hydration fails.
		if not ensure_near_resource():set_card_visible(c,true);continue
		var obj:=Node3D.new();var model:=near_tree.instantiate() as Node3D
		if model==null:set_card_visible(c,true);obj.free();continue
		set_card_visible(c,false)
		obj.add_child(model)
		var mesh_node:MeshInstance3D=model as MeshInstance3D
		if mesh_node==null:
			var meshes:=model.find_children("*","MeshInstance3D",true,false)
			if not meshes.is_empty():mesh_node=meshes[0]
		if mesh_node==null:
			set_card_visible(c,true);obj.queue_free();continue
		var bound:=mesh_node.get_aabb()
		var sc:=Vector3(float(c["crown"])*2.0/maxf(.1,bound.size.x),float(c["height"])/maxf(.1,bound.size.y),float(c["crown"])*2.0/maxf(.1,bound.size.z))
		model.scale=sc
		model.position=-Vector3(bound.get_center().x,bound.position.y,bound.get_center().z)*sc
		obj.position=c["position"];obj.rotation.y=c["rot"]
		mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality>=2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(obj);active[id]=obj
	if lazy_legacy_near_enabled and active.is_empty():near_tree=null

func _process(delta:float)->void:
	elapsed+=delta
	if elapsed>.5:
		elapsed=0
		update_near()

func set_climate_lighting(light:float)->void:
	for i in range(card_mats.size()):
		var base:Color=card_base_colors[i]
		card_mats[i].albedo_color=Color(base.r*light,base.g*light,base.b*light,base.a)

