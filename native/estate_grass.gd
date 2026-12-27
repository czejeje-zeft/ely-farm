extends Node3D
class_name EstateGrass
var player:EstatePlayer
var quality:int=0
var patch:MultiMeshInstance3D
var middle:MultiMeshInstance3D
var fill:MultiMeshInstance3D
var far:MultiMeshInstance3D
var far_count:int=0
var fill_count:int=0
var old_pos:=Vector3.INF
var mask:Image
var near_count:int=0
var middle_count:int=0

func _ready()->void:
	var texture:Texture2D=load("res://assets/generated/world/vegetation-mask.png")
	mask=texture.get_image()
	if mask.is_compressed():mask.decompress()
	patch=make_patch(photo_mesh("grass-near",.34,.125),900)
	middle=make_patch(photo_mesh("grass-mid",.48,.105),620)
	fill=make_patch(fine_tuft(),1100)
	far=make_patch(far_impostor(),1800)
	rebuild()

func make_patch(mesh:ArrayMesh,capacity:int)->MultiMeshInstance3D:
	var obj:=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh;mm.instance_count=capacity;mm.visible_instance_count=0
	obj.multimesh=mm;obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj);return obj

func photo_mesh(key:String,width:float,height:float)->ArrayMesh:
	var scene:PackedScene=load("res://assets/generated/foliage/"+key+".glb")
	var model:=scene.instantiate()
	var source:MeshInstance3D=model as MeshInstance3D
	if source==null:
		var list:=model.find_children("*","MeshInstance3D",true,false)
		assert(not list.is_empty());source=list[0]
	var original:=source.mesh as ArrayMesh
	var bound:=original.get_aabb()
	var result:=ArrayMesh.new()
	for index in range(original.get_surface_count()):
		var arrays:=original.surface_get_arrays(index)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var scale_factor:=Vector3(width/maxf(bound.size.x,.01),height/maxf(bound.size.y,.01),width/maxf(bound.size.z,.01))
		for i in range(vertices.size()):
			vertices[i]=(vertices[i]-Vector3(bound.get_center().x,bound.position.y,bound.get_center().z))*scale_factor
		arrays[Mesh.ARRAY_VERTEX]=vertices
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat:=original.surface_get_material(index) as StandardMaterial3D
		var shader_mat:=ShaderMaterial.new();shader_mat.shader=preload("res://estate_grass_blade.gdshader")
		shader_mat.set_shader_parameter("blade_atlas",mat.albedo_texture)
		shader_mat.set_shader_parameter("blade_height",height)
		shader_mat.set_shader_parameter("shade_map",load("res://assets/generated/world/canopy-shade.png"))
		result.surface_set_material(result.get_surface_count()-1,shader_mat)
	model.free()
	return result

func far_impostor()->ArrayMesh:
	# Distant tuft from the original Grass Medium 01 atlas's full-clump
	# photographic region. Four triangles, never used at close distance.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv0:=Vector2(190.0/1024.0,772.0/1024.0)
	var uv1:=Vector2(515.0/1024.0,924.0/1024.0)
	for angle in [0.0,PI*.5]:
		var side:=Vector3(cos(angle),0,sin(angle))*.31
		var vertices:=[-side,side,side+Vector3.UP*.14,-side,side+Vector3.UP*.14,-side+Vector3.UP*.14]
		var texcoords:=[Vector2(uv0.x,uv1.y),uv1,Vector2(uv1.x,uv0.y),Vector2(uv0.x,uv1.y),Vector2(uv1.x,uv0.y),uv0]
		for i in range(6):
			st.set_uv(texcoords[i]);st.set_normal(Vector3.UP);st.add_vertex(vertices[i])
	var mesh:=st.commit()
	var mat:=ShaderMaterial.new();mat.shader=preload("res://estate_grass_blade.gdshader")
	var photo:=patch.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	mat.set_shader_parameter("blade_atlas",photo.get_shader_parameter("blade_atlas"))
	mat.set_shader_parameter("blade_height",.14)
	mat.set_shader_parameter("shade_map",load("res://assets/generated/world/canopy-shade.png"))
	mesh.surface_set_material(0,mat);return mesh

func fine_tuft()->ArrayMesh:
	var rng:=RandomNumberGenerator.new();rng.seed=713
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(23):
		var a:=rng.randf_range(0,TAU)
		var r:=sqrt(rng.randf())*.14
		var root:=Vector3(cos(a)*r,0,sin(a)*r)
		var heading:=rng.randf_range(0,TAU)
		var side:=Vector3(cos(heading),0,sin(heading));var lean:=Vector3(-side.z,0,side.x)
		var h:=rng.randf_range(.068,.118);var w:=rng.randf_range(.0038,.0075)
		var mid:=root+Vector3.UP*h*.52+lean*h*.19
		var tip:=root+Vector3.UP*h+lean*h*rng.randf_range(.23,.72)
		var verts:=[root-side*w,root+side*w,mid+side*w*.65,root-side*w,mid+side*w*.65,mid-side*w*.65,mid-side*w*.65,mid+side*w*.65,tip]
		var levels:=[0.0,0.0,.54,0.0,.54,.54,.54,.54,1.0]
		var tint:=rng.randf_range(.84,1.05)
		for j in range(9):
			st.set_uv(Vector2(tint,levels[j]));st.set_normal(Vector3.UP);st.add_vertex(verts[j])
	var result:=st.commit();var m:=ShaderMaterial.new()
	m.shader=preload("res://estate_grass_fill.gdshader")
	m.set_shader_parameter("shade_map",load("res://assets/generated/world/canopy-shade.png"))
	result.surface_set_material(0,m);return result

func _process(_delta:float)->void:
	if is_instance_valid(player) and player.position.distance_to(old_pos)>1.0:rebuild()

func vegetated(x:float,z:float)->bool:
	var u:=(x+200.0)/400.0;var v:=(z+125.0)/250.0
	if u<=0.0 or u>=1.0 or v<=0.0 or v>=1.0:return false
	return mask.get_pixel(clampi(int(u*mask.get_width()),0,mask.get_width()-1),clampi(int(v*mask.get_height()),0,mask.get_height()-1)).r>.5

func noise2(x:float,z:float)->float:
	var a:=sin(x*12.9898+z*78.233)*43758.5453
	return a-floor(a)

func populate(node:MultiMeshInstance3D,spacing:float,inside:float,outside:float,limit:int)->int:
	var spots:Array=[]
	var ix:=floori(player.position.x/spacing);var iz:=floori(player.position.z/spacing)
	var extent:=ceili(outside/spacing)+1
	for i in range(-extent,extent+1):
		for j in range(-extent,extent+1):
			var x:=float(ix+i)*spacing
			var z:=float(iz+j)*spacing
			x+=(noise2(x,z)-.5)*spacing*.76;z+=(noise2(z,x)-.5)*spacing*.76
			var d:=Vector2(x,z).distance_to(Vector2(player.position.x,player.position.z))
			if d<inside or d>outside or not vegetated(x,z):continue
			spots.append({"p":Vector3(x,.045,z),"d":d})
	spots.sort_custom(func(a,b):return a["d"]<b["d"])
	var n:=mini(limit,spots.size())
	for k in range(n):
		var p:Vector3=spots[k]["p"]
		var a:=noise2(p.x,p.z)*TAU
		var h:=.68+noise2(p.z,p.x)*.66
		var b:=Basis(Vector3.UP,a).scaled(Vector3(1,h,1))
		node.multimesh.set_instance_transform(k,Transform3D(b,p))
	node.multimesh.visible_instance_count=n
	return n

func rebuild()->void:
	if not is_instance_valid(player) or mask==null:return
	old_pos=player.position
	var radius:=3.6 if quality==0 else (4.5 if quality==1 else 5.4)
	var outer:=6.8 if quality==0 else (8.5 if quality==1 else 10.0)
	near_count=populate(patch,.30,0.0,radius,900)
	middle_count=populate(middle,.53,radius-.16,outer,620)
	fill_count=populate(fill,.22,0.0,radius+.35,1100)
	far_count=populate(far,.64,outer-.25,15.5 if quality==0 else 17.5,1800)
