extends Node3D
class_name EstateGrass
var player:EstatePlayer
var quality:int=0
var patch:MultiMeshInstance3D
var middle:MultiMeshInstance3D
var fill:MultiMeshInstance3D
var far:MultiMeshInstance3D
var coarse:MultiMeshInstance3D
var coarse_count:int=0
var far_count:int=0
var fill_count:int=0
var old_pos:=Vector3.INF
var mask:Image
var near_count:int=0
var middle_count:int=0
var lawn_trial:bool=false
var bank_trial:bool=false
var bermuda_trial:bool=false
var patch_b:MultiMeshInstance3D
var middle_b:MultiMeshInstance3D
var low_b:MultiMeshInstance3D

func _ready()->void:
	bermuda_trial="--lookdev-bermuda" in OS.get_cmdline_user_args() or "--lookdev-bermuda-eco" in OS.get_cmdline_user_args()
	bank_trial="--water-qa" in OS.get_cmdline_user_args() or "--water-eco-qa" in OS.get_cmdline_user_args() or "--water-play" in OS.get_cmdline_user_args()
	lawn_trial=bank_trial or "--lookdev-lawn" in OS.get_cmdline_user_args() or "--lookdev-lawn-eco" in OS.get_cmdline_user_args()
	var texture:Texture2D=load("res://assets/generated/world/vegetation-mask.png")
	mask=texture.get_image()
	if mask.is_compressed():mask.decompress()
	if bermuda_trial:
		patch=make_patch(bermuda_mesh("0-near"),340);patch_b=make_patch(bermuda_mesh("1-near"),340)
		middle=make_patch(bermuda_mesh("0-mid"),650);middle_b=make_patch(bermuda_mesh("1-mid"),650)
		fill=make_patch(bermuda_mesh("0-low"),1800);low_b=make_patch(bermuda_mesh("1-low"),1800)
	else:
		patch=make_patch(photo_mesh("grass-near",.40 if lawn_trial else .34,.164 if lawn_trial else .125),900)
		middle=make_patch(photo_mesh("grass-mid",.55 if lawn_trial else .48,.136 if lawn_trial else .105),620)
		fill=make_patch(fine_tuft(),2700)
	far=make_patch(far_impostor(),3600)
	if lawn_trial and not bermuda_trial:coarse=make_patch(fine_tuft(true),5400)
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
		if lawn_trial:
			var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			for k in range(normals.size()):
				normals[k]=Vector3(normals[k].x/scale_factor.x,normals[k].y/scale_factor.y,normals[k].z/scale_factor.z).normalized()
			arrays[Mesh.ARRAY_NORMAL]=normals
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat:=original.surface_get_material(index) as StandardMaterial3D
		var shader_mat:=ShaderMaterial.new();shader_mat.shader=preload("res://estate_grass_lawn_trial.gdshader") if lawn_trial else preload("res://estate_grass_blade.gdshader")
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
	var uv0:=Vector2.ZERO
	var uv1:=Vector2.ONE
	for angle in [0.0,PI*.5]:
		var side:=Vector3(cos(angle),0,sin(angle))*.31
		var vertices:=[-side,side,side+Vector3.UP*.14,-side,side+Vector3.UP*.14,-side+Vector3.UP*.14]
		var texcoords:=[Vector2(uv0.x,uv1.y),uv1,Vector2(uv1.x,uv0.y),Vector2(uv0.x,uv1.y),Vector2(uv1.x,uv0.y),uv0]
		for i in range(6):
			st.set_uv(texcoords[i]);st.set_normal(Vector3.UP);st.add_vertex(vertices[i])
	var mesh:=st.commit()
	var mat:=ShaderMaterial.new();mat.shader=preload("res://estate_grass_lawn_trial.gdshader") if lawn_trial else preload("res://estate_grass_blade.gdshader")
	mat.set_shader_parameter("blade_atlas",load("res://assets/generated/foliage/grass-far.png"))
	mat.set_shader_parameter("blade_height",.14)
	mat.set_shader_parameter("shade_map",load("res://assets/generated/world/canopy-shade.png"))
	mesh.surface_set_material(0,mat);return mesh

func fine_tuft(coarse_lod:bool=false)->ArrayMesh:
	var rng:=RandomNumberGenerator.new();rng.seed=713
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(14 if coarse_lod else (61 if lawn_trial else 42)):
		var a:=rng.randf_range(0,TAU)
		var r:=sqrt(rng.randf())*(.245 if coarse_lod else .165)
		var root:=Vector3(cos(a)*r,0,sin(a)*r)
		var heading:=rng.randf_range(0,TAU)
		var side:=Vector3(cos(heading),0,sin(heading));var lean:=Vector3(-side.z,0,side.x)
		var h:=rng.randf_range(.075,.138) if lawn_trial else rng.randf_range(.045,.095);var w:=rng.randf_range(.0055,.008) if coarse_lod else (rng.randf_range(.003,.0055) if lawn_trial else rng.randf_range(.0024,.0042))
		var mid:=root+Vector3.UP*h*.52+lean*h*.19
		var tip:=root+Vector3.UP*h+lean*h*rng.randf_range(.23,.72)
		var verts:=[root-side*w,root+side*w,mid+side*w*.65,root-side*w,mid+side*w*.65,mid-side*w*.65,mid-side*w*.65,mid+side*w*.65,tip]
		var levels:=[0.0,0.0,.54,0.0,.54,.54,.54,.54,1.0]
		var tint:=rng.randf_range(.74,1.12)
		for j in range(9):
			st.set_uv(Vector2(tint,levels[j]));st.set_normal(Vector3(-side.z,.5,side.x).normalized() if lawn_trial else Vector3.UP);st.add_vertex(verts[j])
	var result:=st.commit();var m:=ShaderMaterial.new()
	m.shader=preload("res://estate_grass_lawn_trial.gdshader") if lawn_trial else preload("res://estate_grass_fill.gdshader")
	if lawn_trial:
		m.set_shader_parameter("photo",false);m.set_shader_parameter("blade_height",.138)
	m.set_shader_parameter("shade_map",load("res://assets/generated/world/canopy-shade.png"))
	result.surface_set_material(0,m);return result

func _process(_delta:float)->void:
	if is_instance_valid(player) and player.position.distance_to(old_pos)>1.0:rebuild()

func vegetated(x:float,z:float)->bool:
	if bank_trial:
		var cx:=x+200.0;var cz:=z+125.0
		# No grass in depth or on gateway/road; rooted lip and verge only.
		if cx>1 and cx<399 and (cz>1 and cz<3 or cz>247 and cz<249):return false
		if cx>1 and cx<3 and cz>3 and cz<247:return false
		if cx>397 and cx<399 and (cz>3 and cz<120 or cz>126 and cz<247):return false
		if cx>395.1 and cx<400 and cz>4 and cz<246 and not (cz>118.6 and cz<127.4):return true
		if cx>=3.12 and cx<5.1 and cz>3.2 and cz<246.8:return true
		if cx>3.3 and cx<396.7 and (cz>3.1 and cz<5.1 or cz>244.9 and cz<246.9):return true
		if cx>423.1 and cx<426.8 and cz>-150 and cz<400:return true
	var u:=(x+200.0)/400.0;var v:=(z+125.0)/250.0
	if u<=0.0 or u>=1.0 or v<=0.0 or v>=1.0:return false
	return mask.get_pixel(clampi(int(u*mask.get_width()),0,mask.get_width()-1),clampi(int(v*mask.get_height()),0,mask.get_height()-1)).r>.5

func noise2(x:float,z:float)->float:
	var a:=sin(x*12.9898+z*78.233)*43758.5453
	return a-floor(a)

func populate(node:MultiMeshInstance3D,spacing:float,inside:float,outside:float,limit:int,variant:int=-1)->int:
	var spots:Array=[]
	var ix:=floori(player.position.x/spacing);var iz:=floori(player.position.z/spacing)
	var extent:=ceili(outside/spacing)+1
	for i in range(-extent,extent+1):
		for j in range(-extent,extent+1):
			var x:=float(ix+i)*spacing
			var z:=float(iz+j)*spacing
			x+=(noise2(x,z)-.5)*spacing*.76;z+=(noise2(z,x)-.5)*spacing*.76
			var d:=Vector2(x,z).distance_to(Vector2(player.position.x,player.position.z))
			if variant>=0 and posmod(ix+i+iz+j,2)!=variant:continue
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
	if bermuda_trial:
		var rnear:float=2.05 if quality==0 else 3.4
		var rmid:float=4.9 if quality==0 else 7.2
		var rlow:float=9.0 if quality==0 else 13.0
		near_count=populate(patch,.315,0,rnear,340,0)+populate(patch_b,.315,0,rnear,340,1)
		middle_count=populate(middle,.36,rnear-.12,rmid,650,0)+populate(middle_b,.36,rnear-.12,rmid,650,1)
		fill_count=populate(fill,.53,rmid-.15,rlow,1800,0)+populate(low_b,.53,rmid-.15,rlow,1800,1)
		far_count=populate(far,.60,rlow-.25,18.0 if quality==0 else 22.0,2600)
		return
	near_count=populate(patch,.30,0.0,radius,900)
	middle_count=populate(middle,.53,radius-.16,outer,620)
	fill_count=populate(fill,.22 if quality==0 else .205,0.0,radius+.42,1400 if quality==0 else 2700)
	far_count=populate(far,.60 if quality==0 else .53,outer-.25,17.0 if quality==0 else 20.0,2200 if quality==0 else 3600)
	if lawn_trial and coarse:
		coarse_count=populate(coarse,.37 if quality==0 else .34,radius+.23,10.5 if quality==0 else 13.0,2400 if quality==0 else 5400)

func set_wind_force(strength:float,light:float=1.0)->void:
	for node in [patch,patch_b,middle,middle_b,fill,low_b,far,coarse]:
		if not is_instance_valid(node):continue
		var mesh:Mesh=node.multimesh.mesh
		for i in range(mesh.get_surface_count()):
			var mat:=mesh.surface_get_material(i) as ShaderMaterial
			if mat:
				mat.set_shader_parameter("wind_strength",clampf(strength,.2,3.0))
				mat.set_shader_parameter("climate_light",clampf(light,.04,1.0))


func bermuda_mesh(key:String)->ArrayMesh:
	var scene:=load("res://assets/generated/plant-a12/bermuda-sward-"+key+".glb") as PackedScene
	assert(scene!=null,"real Bermuda sward candidate missing")
	var model:=scene.instantiate()
	var source:=model as MeshInstance3D
	if not source:
		var children:=model.find_children("*","MeshInstance3D",true,false)
		assert(not children.is_empty());source=children[0] as MeshInstance3D
	var result:=source.mesh.duplicate() as ArrayMesh
	for i in range(result.get_surface_count()):
		var original:=result.surface_get_material(i) as StandardMaterial3D
		var mat:=ShaderMaterial.new();mat.shader=preload("res://estate_grass_bermuda_trial.gdshader")
		mat.set_shader_parameter("original_color",original.albedo_texture)
		mat.set_shader_parameter("original_normal",original.normal_texture)
		result.surface_set_material(i,mat)
	model.free()
	return result
