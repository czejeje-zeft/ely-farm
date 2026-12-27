extends Node3D
class_name EstateHydrography
## Opt-in bank/water candidate with actual recessed geometry and collision.
const LEVEL:float=-.42
const DITCHES:Array=[[1,1,398,2],[1,247,398,2],[1,3,2,244],[397,3,2,117],[397,126,2,121]]
var geom:Node3D
var water_materials:Array[ShaderMaterial]=[]
var reflection:SubViewport
var reflection_camera:Camera3D
var flow_texture:ImageTexture
var wave_texture:ImageTexture
var bank_material:ShaderMaterial
var reflection_on:bool=false
var bank_triangles:int=0
var bank_colliders:int=0
var surface_count:int=0
var last_source_camera:Camera3D

func is_ditch(x:float,z:float)->bool:
	for r in DITCHES:
		if x>r[0] and x<r[0]+r[2] and z>r[1] and z<r[1]+r[3]:return true
	return false

func build(g:Node3D,planar_enabled:bool)->void:
	geom=g;reflection_on=planar_enabled
	bank_material=ShaderMaterial.new();bank_material.shader=preload("res://estate_bank_trial.gdshader")
	var base="res://assets/generated/"
	var rel:Dictionary={"mud_color":"terrain-scans/mud_forest/diffuse.jpg","mud_normal":"terrain-scans/mud_forest/nor_gl.jpg","mud_rough":"terrain-scans/mud_forest/rough.jpg","moss_color":"courtyard-ground/Ground037/diffuse.jpg","grass_color":"terrain/lawn_v5_diff.jpg"}
	for k in rel:
		bank_material.set_shader_parameter(k,load(base+rel[k]))
	var im:=Image.create(128,128,false,Image.FORMAT_RGB8)
	for y in range(128):
		for x in range(128):
			var a:float=TAU*float(x)/128.0;var b:float=TAU*float(y)/128.0
			im.set_pixel(x,y,Color(.5+.31*sin(a*2.0+sin(b)),.5+.28*cos(b*2.0+sin(a)),.5))
	flow_texture=ImageTexture.create_from_image(im)
	# Seamless multi-frequency wind wave field, generated analytically rather
	# than falsely calling a regular sine pattern a scanned water material.
	var wave:=Image.create(256,256,false,Image.FORMAT_RGB8)
	var rng:=RandomNumberGenerator.new();rng.seed=551720
	var modes:Array=[]
	for i in range(48):
		var kx:int=rng.randi_range(1,22);var ky:int=rng.randi_range(-13,13)
		var k:=Vector2(kx,ky)
		var amp:float=.24/pow(maxf(1,k.length()),.80)
		modes.append([k,rng.randf_range(0,TAU),amp])
	for y in range(256):
		for x in range(256):
			var uv:=Vector2(float(x)/256.0,float(y)/256.0)
			var slope:=Vector2.ZERO
			for mode in modes:
				var k:Vector2=mode[0]
				slope+=k.normalized()*cos(TAU*k.dot(uv)+float(mode[1]))*float(mode[2])
			var normal:=Vector3(slope.x,slope.y,1).normalized()
			wave.set_pixel(x,y,Color(normal.x*.5+.5,normal.y*.5+.5,normal.z*.5+.5))
	wave.generate_mipmaps();wave_texture=ImageTexture.create_from_image(wave)
	for r in DITCHES:channel(r[0],r[1],r[2],r[3],.65,-.85,true)
	channel(427,-500,20,1250,2.5,-1.35,false)
	if reflection_on:
		reflection=SubViewport.new();reflection.name="PlanarMirror";reflection.size=Vector2i(480,256)
		reflection.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		reflection.world_3d=get_viewport().world_3d
		add_child(reflection)
		reflection_camera=Camera3D.new();reflection_camera.cull_mask=((1<<20)-1) & ~((1<<19)|(1<<18))
		reflection.add_child(reflection_camera);reflection_camera.make_current()
		for m in water_materials:
			m.set_shader_parameter("planar",reflection.get_texture());m.set_shader_parameter("has_planar",true)
	print("HYDRO_TRIAL ",bank_triangles," triangles ",bank_colliders," collision channels ",surface_count," water surfaces, planar ",reflection_on)

func channel(x:float,z:float,w:float,d:float,slope:float,bottom:float,collision:bool)->void:
	var along_z:bool=d>w
	var length:float=d if along_z else w
	var width:float=w if along_z else d
	var step:float=2.0 if collision else 5.0
	var pieces:int=ceili(length/step)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Top is exactly the original terrain edge. The surface below is a real
	# trapezoid, not a cyan decal; varying bed depth adds natural irregularity.
	var cross:Array[float]=[0.0,slope,width-slope,width]
	for i in range(pieces):
		var t0:=length*float(i)/float(pieces)
		var t1:=length*float(i+1)/float(pieces)
		for j in range(3):
			var a:=bank_point(x,z,along_z,t0,cross[j],j,bottom)
			var b:=bank_point(x,z,along_z,t1,cross[j],j,bottom)
			var c:=bank_point(x,z,along_z,t1,cross[j+1],j+1,bottom)
			var e:=bank_point(x,z,along_z,t0,cross[j+1],j+1,bottom)
			# Clockwise faces as seen from above in Godot.
			var verts:Array=[a,c,b,a,e,c] if along_z else [a,b,c,a,c,e]
			for v in verts:
				st.set_uv(Vector2(v.x,v.z));st.add_vertex(v)
			bank_triangles+=2
	st.generate_normals();st.generate_tangents()
	var m:=st.commit()
	var bank:=MeshInstance3D.new();bank.mesh=m;bank.material_override=bank_material;bank.name="RecessedBank";bank.layers=1<<18;add_child(bank)
	if collision:
		bank.create_trimesh_collision();bank_colliders+=1
	var lip:float=slope*clampf((.04-LEVEL)/(.04-bottom),0.0,1.0)
	var water:=ShaderMaterial.new();water.shader=preload("res://estate_water_trial.gdshader")
	water.set_shader_parameter("waves",wave_texture)
	water.set_shader_parameter("flow_map",flow_texture)
	water.set_shader_parameter("panorama",geom.environment_panorama())
	water.set_shader_parameter("flow_direction",Vector2(0,1) if along_z else Vector2(1,0))
	water.set_shader_parameter("wave_scale",1.25 if collision else .57)
	water.set_shader_parameter("water_tint",Color("#31473b") if collision else Color("#3d584d"))
	water_materials.append(water)
	var surface:MeshInstance3D
	if along_z:surface=geom.plane_rect(x+lip,z,w-lip*2,d,LEVEL,water)
	else:surface=geom.plane_rect(x,z+lip,w,d-lip*2,LEVEL,water)
	surface.layers=1<<19;surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.name="FlowingWater";surface_count+=1

func bank_point(x:float,z:float,along_z:bool,t:float,c:float,j:int,bottom:float)->Vector3:
	var y:float=.04 if j in [0,3] else bottom+.055*sin(t*.57+j*2.3)+.025*sin(t*1.19)
	return geom.v(x+c if along_z else x+t,z+t if along_z else z+c,y)

func _process(_delta:float)->void:
	if not is_instance_valid(reflection_camera):return
	var camera:=get_viewport().get_camera_3d()
	if not is_instance_valid(camera):return
	last_source_camera=camera
	var sz:=get_viewport().get_visible_rect().size
	reflection.size=Vector2i(480,maxi(128,roundi(480*sz.y/maxf(sz.x,1))))
	var t:=camera.global_transform
	var p:=t.origin;p.y=2.0*LEVEL-p.y
	var x:=t.basis.x;x.y=-x.y
	var y:=t.basis.y;y.y=-y.y;y=-y
	var z:=t.basis.z;z.y=-z.y
	reflection_camera.global_transform=Transform3D(Basis(x,y,z),p)
	reflection_camera.fov=camera.fov;reflection_camera.near=camera.near;reflection_camera.far=camera.far
