extends Node3D
class_name EstateGrass
var player:EstatePlayer
var quality:int=0
var mesh: ArrayMesh
var patch: MultiMeshInstance3D
var old_pos:=Vector3.INF
var lawn_rects:Array[Rect2]=[Rect2(112,20,30,5.8),Rect2(112,26,9.8,8.8),Rect2(112,35,1.9,12),Rect2(112,47.1,5.8,12.9),Rect2(122.5,47.1,6.2,12.9),Rect2(138,20,4,29),Rect2(137,200,15,27),Rect2(153,200,15,27),Rect2(187,197,12,30),Rect2(200,197,13,30),Rect2(267,146,12,17),Rect2(280,146,13,17),Rect2(242,196,11,12),Rect2(285,199,30,26),Rect2(325,198,25,27)]
func _ready()->void:
	var base:="res://assets/generated/grass-scan/"
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(base+"turf.json"))[0]
	var bin:=FileAccess.get_file_as_bytes(base+"turf.bin")
	var vertices:=PackedVector3Array();var normals:=PackedVector3Array();var uvs:=PackedVector2Array();var indices:=PackedInt32Array()
	for i in range(int(d["verts"])):
		var a:=int(d["pos"])+i*12;vertices.append(Vector3(bin.decode_float(a),bin.decode_float(a+4),bin.decode_float(a+8)))
		a=int(d["normal"])+i*12;normals.append(Vector3(bin.decode_float(a),bin.decode_float(a+4),bin.decode_float(a+8)))
		a=int(d["uv"])+i*8;uvs.append(Vector2(bin.decode_float(a),bin.decode_float(a+4)))
	for i in range(int(d["indices"])):indices.append(bin.decode_u32(int(d["index"])+i*4))
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uvs;arrays[Mesh.ARRAY_INDEX]=indices
	mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat:=StandardMaterial3D.new();mat.albedo_texture=load(base+"grass_bermuda_01_diff_1k.png")
	mat.albedo_color=Color(1.12,1.20,1.04);mat.roughness=.9
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;mat.alpha_scissor_threshold=.38
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mesh.surface_set_material(0,mat)
	patch=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=64;mm.visible_instance_count=0
	patch.multimesh=mm;patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(patch)
	rebuild()

func _process(_delta:float)->void:
	if is_instance_valid(player) and player.position.distance_to(old_pos)>1.25:rebuild()

func rebuild()->void:
	if not is_instance_valid(player):return
	old_pos=player.position
	var limit:=16 if quality==0 else (35 if quality==1 else 64)
	var radius:=2.5 if quality==0 else 4.0
	var spots:Array=[]
	var x0:=floorf(player.position.x/0.7)*.7
	var z0:=floorf(player.position.z/0.7)*.7
	for i in range(-6,7):
		for j in range(-6,7):
			var x:=x0+float(i)*.7;var z:=z0+float(j)*.7
			var d:=Vector2(x,z).distance_squared_to(Vector2(player.position.x,player.position.z))
			if d>radius*radius:continue
			var site:=Vector2(x+200,z+125)
			var inside:=false
			for rect in lawn_rects:
				if rect.grow(-.45).has_point(site):inside=true;break
			if inside:spots.append({"p":Vector3(x,.055,z),"d":d})
	spots.sort_custom(func(a,b):return a["d"]<b["d"])
	var n:=mini(limit,spots.size())
	for k in range(n):
		var p:Vector3=spots[k]["p"]
		var a:=sin(p.x*12.9898+p.z*78.233)*43758.5453
		a=(a-floor(a))*TAU
		patch.multimesh.set_instance_transform(k,Transform3D(Basis(Vector3.UP,a).scaled(Vector3(.9,.57,.9)),p))
	patch.multimesh.visible_instance_count=n

