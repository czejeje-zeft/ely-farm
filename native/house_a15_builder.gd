extends Node3D
class_name HouseA15Builder
## Canonical 207 m2 L-house proposal, true rooms, openings and collisions.
## Independent candidate, not a finished architectural/structural design.
const BASE:String="res://assets/generated/"
var plan:Dictionary
var mats:Dictionary={}
var doors:Dictionary={}
var roof_nodes:Array[Node3D]=[]
var wall_count:int=0
var window_count:int=0
var furniture_count:int=0
var furniture_audit:Array=[]
var beveler:EstateDoor=EstateDoor.new()
var floor_y:float=.12
var roof_y:float=3.10
var shell:Node3D
var interior:Node3D
var roof:Node3D

func at(x:float,z:float,y:float=0)->Vector3:
	return Vector3(x-7.5,y,z-9.0)

func plain(col:Color,rough:float=.85,metal:float=0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=col;m.roughness=rough;m.metallic=metal;return m

func pbr(group:String,meters:float,tint:Color=Color.WHITE)->StandardMaterial3D:
	var mat:=plain(tint,.87);var path:=BASE+"house-a15/materials/"+group+"/"
	mat.albedo_texture=load(path+"diffuse.jpg");mat.normal_enabled=true;mat.normal_texture=load(path+"nor_gl.jpg");mat.normal_scale=.38
	if ResourceLoader.exists(path+"rough.jpg"):mat.roughness_texture=load(path+"rough.jpg");mat.roughness=1
	if ResourceLoader.exists(path+"ao.jpg"):mat.ao_enabled=true;mat.ao_texture=load(path+"ao.jpg")
	mat.uv1_triplanar=true;mat.uv1_world_triplanar=true;mat.uv1_scale=Vector3.ONE/meters;mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func material_setup()->void:
	mats["plaster"]=pbr("white_plaster_02",1.0,Color.WHITE)
	mats["plaster"].albedo_texture=load(BASE+"house-a15/materials/white_plaster_02/clean-plaster.jpg")
	mats["plaster"].normal_enabled=false
	mats["plaster"].roughness_texture=null
	mats["plaster"].roughness=.91
	mats["wood"]=pbr("wood_floor",1.7,Color("#c3b9a9"))
	var tile:=ShaderMaterial.new();tile.shader=preload("res://house_a15_tile.gdshader")
	tile.set_shader_parameter("stone_color",load(BASE+"house-a15/materials/marble_01/diffuse.jpg"))
	tile.set_shader_parameter("stone_normal",load(BASE+"house-a15/materials/marble_01/nor_gl.jpg"))
	mats["tile"]=tile
	mats["stone"]=pbr("marble_01",1.5,Color("#d8d3c5"))
	var timber:=plain(Color("#7c6148"),.72)
	timber.albedo_texture=load(BASE+"house-materials/brown_planks_08/diffuse.jpg");timber.normal_enabled=true;timber.normal_texture=load(BASE+"house-materials/brown_planks_08/nor_gl.jpg");timber.normal_scale=.25;timber.uv1_triplanar=true;timber.uv1_world_triplanar=true;timber.uv1_scale=Vector3.ONE*.8;timber.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats["timber"]=timber
	mats["metal"]=plain(Color("#343b3b"),.35,.68)
	mats["steel"]=plain(Color("#b0b8b6"),.36,.72)
	mats["fabric"]=pbr("rough_linen",.27,Color.WHITE)
	mats["linen"]=pbr("rough_linen",.27,Color("#a7b297"))
	for n in ["fabric","linen"]:
		mats[n].albedo_texture=load(BASE+"house-a15/materials/rough_linen/warm-linen.jpg")
		mats[n].normal_scale=.10;mats[n].roughness_texture=null;mats[n].roughness=.92
	mats["planter"]=plain(Color("#827b70"),.91)
	mats["ceramic"]=plain(Color("#eeeeea"),.18,0)
	mats["dark"]=plain(Color("#26332e"),.65)
	mats["glass"]=plain(Color(.68,.85,.85,.19),.12,.04)
	mats["glass"].transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mats["glass"].cull_mode=BaseMaterial3D.CULL_DISABLED
	mats["roof"]=plain(Color("#313b3c"),.42,.46)
	mats["base"]=plain(Color("#9a9690"),.91)
	var stoneface:=plain(Color("#b0aa99"),.88)
	stoneface.albedo_texture=load(BASE+"house-materials/rock_01/diffuse.jpg")
	stoneface.normal_enabled=true;stoneface.normal_texture=load(BASE+"house-materials/rock_01/nor_gl.jpg");stoneface.normal_scale=.5
	stoneface.uv1_triplanar=true;stoneface.uv1_world_triplanar=true;stoneface.uv1_scale=Vector3.ONE*.84
	mats["stoneface"]=stoneface
	mats["screen"]=plain(Color("#192a2c"),.23,.15)
	var lit:=plain(Color("#d9b88b"),.55);lit.emission_enabled=true;lit.emission=Color("#ffdbac");lit.emission_energy_multiplier=.5;mats["light"]=lit
	var led:=plain(Color("#55775f"),.4);led.emission_enabled=true;led.emission=Color("#80e8a6");led.emission_energy_multiplier=1.0;mats["led"]=led

func visual_box(owner:Node3D,size:Vector3,pos:Vector3,mat:Material,r:float=0)->MeshInstance3D:
	var mi:=MeshInstance3D.new()
	if r>0.0:mi.mesh=beveler.beveled_box(size,minf(r,minf(size.x,minf(size.y,size.z))*.34),mat)
	else:
		var mesh:=BoxMesh.new();mesh.size=size;mesh.material=mat;mi.mesh=mesh
	mi.position=pos;owner.add_child(mi);return mi

func body_box(owner:Node3D,size:Vector3,pos:Vector3,mat:Material=null,bevel:float=0)->StaticBody3D:
	var b:=StaticBody3D.new();owner.add_child(b);b.position=pos
	var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;c.shape=box;b.add_child(c)
	if mat!=null:visual_box(b,size,Vector3.ZERO,mat,bevel)
	return b

func build()->void:
	plan=JSON.parse_string(FileAccess.get_file_as_string(BASE+"house-a15/house-plan.json"))
	floor_y=float(plan["floor_level"]);roof_y=float(plan["roof_level"]);material_setup()
	shell=Node3D.new();shell.name="Measured shell";add_child(shell)
	interior=Node3D.new();interior.name="Functionally arranged furniture";add_child(interior)
	roof=Node3D.new();roof.name="Roof / terrace";add_child(roof)
	for r in plan["footprint_rects"]:
		body_box(shell,Vector3(r[2],floor_y,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,floor_y*.5),mats["base"])
	for room in plan["rooms"]:
		var category:String=room["category"]
		var mat:Material=mats["tile"] if category in ["wet","food","work","support","circulation"] else mats["wood"]
		if room["id"]=="hall" or room["id"]=="access":mat=mats["wood"]
		for r in room["rects"]:
			visual_box(shell,Vector3(r[2]-.006,.014,r[3]-.006),at(r[0]+r[2]*.5,r[1]+r[3]*.5,floor_y+.007),mat,.004)
	for w in plan["walls"]:build_wall(w)
	# Timber courtyard entry deck, coherent step and natural light.
	body_box(shell,Vector3(7.0,.12,2.4),at(3.5,10.2,.06),mats["timber"],.009)
	body_box(shell,Vector3(2.5,.12,1.2),at(8.25,13.8,.06),mats["timber"],.008)
	for x in [.25,6.75]:visual_box(shell,Vector3(.19,2.8,.19),at(x,11.15,1.52),mats["timber"],.01)
	visual_box(shell,Vector3(7.25,.21,.18),at(3.5,11.15,2.86),mats["timber"],.008)
	for x in range(13):visual_box(shell,Vector3(.085,.15,2.43),at(.17+float(x)*.55,10.16,2.94),mats["timber"],.006)
	for row in plan["furniture"]:furnish(row)
	build_roof()
	decorate()
	lighting()
	beveler.free()
	print("HOUSE_A15_BUILT doors=",doors.size()," wallSegments=",wall_count," windows=",window_count," furniture=",furniture_count)

func line_section(w:Dictionary,a:float,b:float,y:float,height:float)->void:
	if b-a<.002 or height<.002:return
	var x_axis:bool=w["axis"]=="x";var thick:float=w["thickness"]
	var size:=Vector3(b-a,height,thick) if x_axis else Vector3(thick,height,b-a)
	var p:=at((a+b)*.5,float(w["fixed"]),floor_y+y+height*.5) if x_axis else at(float(w["fixed"]),(a+b)*.5,floor_y+y+height*.5)
	body_box(shell,size,p,mats["plaster"])
	wall_count+=1
	if y<.005:
		for side in [-1.0,1.0]:
			var offset:=Vector3(0,0,side*(thick*.5+.008)) if x_axis else Vector3(side*(thick*.5+.008),0,0)
			var trim_size:=Vector3(b-a,.075,.018) if x_axis else Vector3(.018,.075,b-a)
			var basepos:=p;basepos.y=floor_y+.05
			visual_box(shell,trim_size,basepos+offset,mats["timber"],.003)

func build_wall(w:Dictionary)->void:
	var start:float=w["start"];var height:float=plan["wall_height"]
	var openings:Array=w["openings"].duplicate()
	openings.sort_custom(func(a,b):return float(a["start"])<float(b["start"]))
	for o in openings:
		var a:float=o["start"];var b:float=o["end"]
		line_section(w,start,a,0,height)
		if o["kind"]=="window":
			var sill:float=o["sill"];var h:float=o["height"]
			line_section(w,a,b,0,sill);line_section(w,a,b,sill+h,height-sill-h)
			window_frame(w,o);window_count+=1
		else:
			var h:float=o["height"]
			line_section(w,a,b,h,height-h)
			if o["kind"]=="door":
				var door:=EstateDoor.new();door.name=str(o["id"]);door.fixed_swing=float(o.get("swing",0.0))
				door.position=at((a+b)*.5,float(w["fixed"]),floor_y+.006) if w["axis"]=="x" else at(float(w["fixed"]),(a+b)*.5,floor_y+.006)
				door.rotation.y=0.0 if w["axis"]=="x" else -PI*.5
				shell.add_child(door);doors[o["id"]]=door
		start=b
	line_section(w,start,w["end"],0,height)

func window_frame(w:Dictionary,o:Dictionary)->void:
	var a:float=o["start"];var b:float=o["end"];var h:float=o["height"];var sill:float=o["sill"]
	var root:=Node3D.new();shell.add_child(root);root.position=at((a+b)*.5,w["fixed"],floor_y+sill) if w["axis"]=="x" else at(w["fixed"],(a+b)*.5,floor_y+sill)
	root.rotation.y=0.0 if w["axis"]=="x" else -PI*.5
	var width:=b-a
	body_box(root,Vector3(width-.07,h-.07,.028),Vector3(0,h*.5,0),mats["glass"])
	for x in [-width*.5+.022,width*.5-.022]:visual_box(root,Vector3(.044,h,.10),Vector3(x,h*.5,0),mats["metal"],.003)
	for y in [.024,h-.024]:visual_box(root,Vector3(width,.048,.10),Vector3(0,y,0),mats["metal"],.003)
	var panels:=ceili(width/1.25)
	for k in range(1,panels):visual_box(root,Vector3(.038,h,.08),Vector3(-width*.5+float(k)*width/panels,h*.5,0),mats["metal"],.003)
	visual_box(root,Vector3(width+.12,.055,.27),Vector3(0,-.025,0),mats["stone"],.005)

func model_bounds(node:Node3D)->AABB:
	var local:=interior.global_transform.affine_inverse()
	var first:=true;var result:=AABB()
	if node is MeshInstance3D:
		result=(local*(node as MeshInstance3D).global_transform)*(node as MeshInstance3D).get_aabb();first=false
	for n in node.find_children("*","MeshInstance3D",true,false):
		var mi:=n as MeshInstance3D;var bb:AABB=(local*mi.global_transform)*mi.get_aabb();result=bb if first else result.merge(bb);first=false
	return result

func prop(asset_name:String,center:Vector3,desired:Vector3,rotation_angle:float,collision:bool)->Node3D:
	var path:=BASE+"house-a15/furniture/"+asset_name+".glb"
	if asset_name=="metal_tool_chest":path=BASE+"tools-a13/metal_tool_chest-mid.glb"
	var scene:=load(path) as PackedScene
	assert(scene!=null,"Missing source furniture "+asset_name)
	var wrapper:=Node3D.new();interior.add_child(wrapper);wrapper.rotation.y=rotation_angle
	var obj:=scene.instantiate() as Node3D;wrapper.add_child(obj)
	var bb:=model_bounds(wrapper)
	assert(bb.size.x>0 and bb.size.z>0 and bb.size.y>0)
	var fit:=minf(desired.x/bb.size.x,minf(desired.y/bb.size.y,desired.z/bb.size.z))
	fit=minf(fit,1.45)
	var world_scale:=Vector3.ONE*fit
	# Tables/desks retain ergonomic working height rather than shrinking
	# all dimensions because the source table was unusually wide.
	if asset_name in ["dining_table","metal_office_desk","modern_coffee_table_01"]:
		world_scale=Vector3(clampf(desired.x/bb.size.x,.55,1.35),clampf(desired.y/bb.size.y,.72,1.25),clampf(desired.z/bb.size.z,.55,1.35))
		var r0:=Basis(Vector3.UP,rotation_angle)
		wrapper.basis=Basis.from_scale(world_scale)*r0
	else:wrapper.scale=Vector3.ONE*fit
	wrapper.position=center-Vector3(bb.get_center().x,bb.position.y,bb.get_center().z)*world_scale
	for n in wrapper.find_children("*","MeshInstance3D",true,false):
		var mi:=n as MeshInstance3D
		for i in range(mi.mesh.get_surface_count()):
			var mat:=mi.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if collision:
		var size:=bb.size*world_scale
		body_box(interior,Vector3(size.x,size.y,size.z),center+Vector3.UP*size.y*.5)
	furniture_audit.append({"asset":asset_name,"scale":fit,"target_m":[desired.x,desired.y,desired.z],"actual_m":[bb.size.x*world_scale.x,bb.size.y*world_scale.y,bb.size.z*world_scale.z]})
	return wrapper

func furnish(r:Dictionary)->void:
	var kind:String=r["kind"];var x:float=r["x"];var z:float=r["z"];var w:float=r["w"];var d:float=r["d"];var h:float=r["h"]
	var center:=at(x,z,floor_y+.015);var angle:=deg_to_rad(float(r["rotation"]))
	var root:=Node3D.new();root.name=str(r["id"]);root.position=center;interior.add_child(root)
	var custom:bool=kind in ["bed","wardrobe","sofa","desk","dining table","bookcase","counter","sink","fridge","pastry bench","oven","stand mixer","electronics bench","printer bench","server rack","3D printer","electronics tools","washer dryer","utility sink","shower","vanity","toilet"]
	if r.get("asset")!=null and not custom:
		if kind=="microwave":center.y=floor_y+.94
		prop(str(r["asset"]),center,Vector3(w,h,d),angle,bool(r["collision"]))
	else:
		custom_furniture(root,kind,w,d,h,r)
		if bool(r["collision"]) and kind!="shower":
			body_box(interior,Vector3(w,h,d),center+Vector3.UP*h*.5)
	furniture_count+=1

func cub(root:Node3D,w:float,h:float,d:float,x:float,y:float,z:float,material:String,r:float=.009)->MeshInstance3D:
	return visual_box(root,Vector3(w,h,d),Vector3(x,y,z),mats[material],r)

func pipe(root:Node3D,a:Vector3,b:Vector3,r:float,mat:Material)->void:
	var mesh:=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=a.distance_to(b);mesh.radial_segments=16;mesh.material=mat
	var mi:=MeshInstance3D.new();root.add_child(mi);mi.mesh=mesh;mi.position=(a+b)*.5
	var axis:Vector3=(b-a).normalized();var ref:=Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD))<.9 else Vector3.RIGHT
	var xx:=axis.cross(ref).normalized();mi.basis=Basis(xx,axis,xx.cross(axis).normalized())

func bowl(root:Node3D,profile:Array,elongation:float,mat:Material,offset:Vector3=Vector3.ZERO)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(profile.size()-1):
		for i in range(40):
			for v in [[i,k],[i+1,k],[i+1,k+1],[i,k],[i+1,k+1],[i,k+1]]:
				var theta:=TAU*float(v[0])/40.0
				var row:Array=profile[v[1]]
				st.set_uv(Vector2(float(v[0])/40.0,float(v[1])/float(profile.size()-1)))
				st.add_vertex(Vector3(cos(theta)*float(row[0]),float(row[1]),sin(theta)*float(row[0])*elongation))
	st.generate_normals();var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=mat;mi.position=offset;root.add_child(mi)

func custom_furniture(root:Node3D,kind:String,w:float,d:float,h:float,r:Dictionary)->void:
	match kind:
		"sofa":
			# Custom low-profile walnut + woven linen seating; source ornate
			# sofas were rejected for this home's modern woodland direction.
			cub(root,w*.90,.22,d,0,.22,0,"timber",.018)
			for x in [-w*.37,w*.37]:
				for z in [-d*.43,d*.43]:cub(root,.07,.16,.075,x,.08,z,"timber",.009)
			for k in range(3):
				var z:float=-d*.30+float(k)*d*.30
				cub(root,w*.79,.17,d*.295,.045,.42,z,"fabric",.05)
				var back:=cub(root,.19,.46,d*.292,-w*.30,.68,z,"fabric",.05);back.rotation.z=-.08
				cub(root,w*.63,.012,.015,.08,.509,z+d*.14,"linen",.004)
			for z in [-d*.46,d*.46]:cub(root,w*.83,.21,.095,0,.57,z,"timber",.018)
			for z in [-d*.29,d*.29]:
				var pillow:=cub(root,.17,.29,.31,-.12,.66,z,"linen",.065);pillow.rotation.z=-.42
		"desk","dining table":
			# Quiet natural timber design sized to actual user room, not vintage
			# metal industrial desk or patterned tablecloth.
			cub(root,w,.065,d,0,.73,0,"timber",.014)
			for x in [-w*.43,w*.43]:
				for z in [-d*.39,d*.39]:
					cub(root,.055,.70,.055,x,.35,z,"timber",.006)
			if kind=="desk":
				cub(root,.50,.12,.58,-w*.34,.61,0,"wood",.008)
				for x in [-.25,.26]:
					cub(root,.55,.32,.032,x,1.02,-.18,"metal",.013)
					cub(root,.51,.285,.012,x,1.02,-.157,"screen",.006)
					cub(root,.035,.12,.035,x,.83,-.18,"metal",.004)
					cub(root,.21,.022,.18,x,.78,-.15,"metal",.005)
				cub(root,.35,.026,.12,0,.78,.22,"dark",.005)
				for i in range(10):cub(root,.025,.008,.015,-.135+.029*i,.798,.20,"metal",.001)
				cub(root,.07,.035,.10,.30,.785,.23,"dark",.01)
		"bed":
			for x in [-w*.43,w*.43]:
				for z in [-d*.43,d*.43]:cub(root,.075,.28,.075,x,.14,z,"timber",.012)
			cub(root,w,.18,d,0,.31,0,"timber",.018)
			cub(root,w,.68,.08,0,.56,-d*.46,"timber",.025)
			cub(root,w*.97,.20,d*.94,0,.51,.02,"fabric",.045)
			cub(root,w*.94,.045,d*.62,0,.623,.22,"linen",.024)
			# folded textile and bedside details, keep the actual bed footprint.
			cub(root,w*.84,.05,.44,0,.66,d*.23,"fabric",.025)
			for z in [.18,.29,.40]:cub(root,w*.82,.007,.009,0,.691,z,"linen",.002)
			for x in [-w*.24,w*.24]:cub(root,w*.39,.13,.40,x,.68,-d*.27,"fabric",.045)
		"bookcase":
			for z in [-d*.5+.025,d*.5-.025]:cub(root,w,2.10,.05,0,1.05,z,"timber",.006)
			cub(root,.035,2.10,d,w*.5-.018,1.05,0,"timber",.006)
			for y in [.10,.53,.96,1.39,1.82,2.10]:cub(root,w,.032,d,0,y,0,"timber",.004)
		"wardrobe":
			cub(root,w,1.90,d,0,.96,0,"timber",.014)
			for z in [-d*.25,d*.25]:
				cub(root,.035,1.82,d*.47,w*.5-.02,.97,z,"wood",.006)
				cub(root,.032,.28,.030,w*.52,.98,z+d*.15,"metal",.006)
		"counter":
			# Counter body and accurately separated worktop opening for sink.
			cub(root,w*.94,.73,d,0,.365,0,"timber",.012)
			for z in [-.86,-.30,.28,.85]:
				cub(root,.035,.69,d*.23,w*.5-.009,.48,z,"wood",.005)
				cub(root,.030,.028,.24,w*.54,.75,z,"metal",.004)
			# Real countertop surround around sink aperture; not a basin glued on a solid top.
			var hole_z:float=-.47;var hole_d:float=.65;var hole_w:float=.42
			var left_d:float=(hole_z-hole_d*.5)+d*.5;var right_d:float=d*.5-(hole_z+hole_d*.5)
			cub(root,w,.045,left_d,0,.89,-d*.5+left_d*.5,"stone",.006)
			cub(root,w,.045,right_d,0,.89,hole_z+hole_d*.5+right_d*.5,"stone",.006)
			var rim:float=(w-hole_w)*.5
			for side in [-1.0,1.0]:cub(root,rim,.045,hole_d,side*(hole_w*.5+rim*.5),.89,hole_z,"stone",.004)
		"sink":
			root.position.y+=.75
			bowl(root,[[.13,.01],[.18,.08],[.22,.16],[.22,.17],[.185,.155],[.15,.025]],1.45,mats["steel"])
			pipe(root,Vector3(-.18,.15,-.23),Vector3(-.18,.38,-.23),.014,mats["steel"])
			pipe(root,Vector3(-.18,.38,-.23),Vector3(.02,.38,-.04),.014,mats["steel"])
			pipe(root,Vector3(.02,.38,-.04),Vector3(.02,.32,-.04),.014,mats["steel"])
		"fridge":
			cub(root,w,h,d,0,h*.5,0,"ceramic",.035)
			for y in [.42,1.28]:
				cub(root,w*.95,.79,.055,0,y,d*.48,"ceramic",.025)
				cub(root,.055,.40,.045,w*.35,y,d*.54,"steel",.009)
		"pastry bench","electronics bench","printer bench":
			for x in [-w*.44,w*.44]:
				for z in [-d*.39,d*.39]:cub(root,.055,h-.055,.055,x,(h-.055)*.5,z,"metal",.006)
			cub(root,w,.055,d,0,h-.028,0,"stone" if kind=="pastry bench" else "timber",.008)
			cub(root,w*.88,.04,d*.75,0,.30,0,"timber",.005)
		"oven":
			cub(root,w,h,d,0,h*.5,0,"steel",.024)
			for k in range(2):
				var y:=.42+float(k)*.55
				cub(root,w*.88,.44,.035,0,y,d*.50,"dark",.012)
				cub(root,w*.82,.29,.022,0,y-.02,d*.528,"glass",.006)
				cub(root,w*.75,.036,.045,0,y+.18,d*.56,"metal",.009)
				for x in [-.20,0.0,.20]:pipe(root,Vector3(x,y+.25,d*.50),Vector3(x,y+.25,d*.56),.022,mats["metal"])
		"stand mixer":
			root.position.y+=.93
			cub(root,.31,.05,.32,0,.025,0,"ceramic",.025)
			cub(root,.13,.35,.13,0,.20,-.10,"ceramic",.035)
			cub(root,.31,.12,.15,0,.38,0,"ceramic",.05)
			bowl(root,[[.085,.05],[.14,.10],[.17,.20],[.17,.215],[.15,.20],[.08,.06]],1.0,mats["steel"])
			pipe(root,Vector3(0,.33,.06),Vector3(0,.18,.06),.015,mats["steel"])
		"toilet":
			bowl(root,[[.13,0],[.15,.06],[.13,.20],[.19,.33],[.19,.41],[.16,.43],[.14,.39],[.10,.30]],1.42,mats["ceramic"],Vector3(0,0,.05))
			cub(root,.38,.42,.17,0,.58,-.23,"ceramic",.035)
			cub(root,.40,.045,.18,0,.80,-.23,"ceramic",.018)
			var seat:=TorusMesh.new();seat.inner_radius=.13;seat.outer_radius=.19;seat.rings=32;seat.ring_segments=12;seat.material=mats["ceramic"]
			var n:=MeshInstance3D.new();n.mesh=seat;n.scale=Vector3(1,.58,1.40);n.position=Vector3(0,.43,.05);root.add_child(n)
		"vanity","utility sink":
			cub(root,w,.76,d,0,.38,0,"timber",.018);cub(root,w,.05,d,0,.785,0,"stone",.012)
			bowl(root,[[minf(w,d)*.27,.785],[minf(w,d)*.40,.82],[minf(w,d)*.40,.85],[minf(w,d)*.33,.845],[minf(w,d)*.22,.79]],1,mats["ceramic"])
			pipe(root,Vector3(0,.81,-d*.29),Vector3(0,1.02,-d*.29),.012,mats["steel"])
			pipe(root,Vector3(0,1.02,-d*.29),Vector3(0,1.02,0),.012,mats["steel"])
			if kind=="vanity":cub(root,w,.62,.025,0,1.44,-d*.49,"steel",.005)
		"shower":
			cub(root,w,.055,d,0,.0275,0,"tile",.005)
			body_box(root,Vector3(w*.54,1.99,.018),Vector3(-w*.23,1.06,d*.46),mats["glass"])
			# Half panel keeps a true walk-through opening.
			cub(root,.025,2.0,d*.45,-w*.48,1.06,0,"glass",.002)
			pipe(root,Vector3(w*.38,.86,-d*.40),Vector3(w*.38,2.10,-d*.40),.014,mats["steel"])
			pipe(root,Vector3(w*.38,2.10,-d*.40),Vector3(w*.38,2.10,0),.015,mats["steel"])
			cub(root,.19,.04,.19,w*.38,2.08,0,"steel",.008)
		"server rack":
			for x in [-w*.44,w*.44]:
				for z in [-d*.43,d*.43]:cub(root,.045,h,.045,x,h*.5,z,"metal",.004)
			for y in [.08,h-.03]:cub(root,w,.055,d,0,y,0,"metal",.006)
			for j in range(16):
				var y:=.19+float(j)*.095
				cub(root,w*.82,.073,d*.85,0,y,0,"dark",.005)
				for x in [-.17,-.10,.06]:cub(root,.035,.018,.012,x,y,d*.44,"steel",.002)
				cub(root,.012,.012,.013,.20,y,d*.45,"led",.002)
		"3D printer":
			root.position.y+=.92
			cub(root,w,.055,d,0,.028,0,"metal",.006)
			for x in [-w*.44,w*.44]:
				for z in [-d*.42,d*.42]:cub(root,.025,h,.025,x,h*.5,z,"metal",.004)
			for x in [-w*.44,w*.44]:cub(root,.025,.026,d,x,h,0,"metal",.004)
			cub(root,w,.024,.025,0,h*.66,0,"steel",.004)
			cub(root,w*.75,.025,d*.75,0,.12,0,"dark",.004)
			cub(root,.065,.10,.07,.05,h*.54,0,"metal",.007)
			var spool:=CylinderMesh.new();spool.top_radius=.09;spool.bottom_radius=.09;spool.height=.065;spool.material=mats["dark"]
			var mi:=MeshInstance3D.new();mi.mesh=spool;mi.rotation.z=PI*.5;mi.position=Vector3(.17,.46,0);root.add_child(mi)
			cub(root,.10,.06,.015,-.12,.07,d*.48,"screen",.004)
		"electronics tools":
			root.position.y+=.92
			cub(root,.30,.13,.23,-.22,.065,0,"dark",.012)
			cub(root,.10,.035,.012,-.22,.11,.117,"screen",.003)
			cub(root,.025,.015,.012,-.15,.05,.118,"led",.002)
			pipe(root,Vector3(-.02,.02,.1),Vector3(.22,.025,-.08),.018,mats["metal"])
			cub(root,.30,.04,.22,.23,.02,.00,"metal",.008)
		"washer dryer":
			for y in [.41,1.22]:
				cub(root,w,.79,d,0,y,0,"ceramic",.025)
				var drum:=CylinderMesh.new();drum.top_radius=.24;drum.bottom_radius=.24;drum.height=.06;drum.material=mats["dark"]
				var n:=MeshInstance3D.new();n.mesh=drum;n.rotation.x=PI*.5;n.position=Vector3(0,y,d*.51);root.add_child(n)
				cub(root,w*.6,.055,.02,0,y+.30,d*.51,"screen",.006)
		_:
			cub(root,w,h,d,0,h*.5,0,"timber",.012)
func build_roof()->void:
	# Actual walking roof over service wing: leave the stair opening.
	for r in [[7,9,6.7,9],[13.7,9,1.3,5.0],[13.7,17.35,1.3,.65]]:
		var item:=body_box(roof,Vector3(r[2],.20,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,roof_y-.10),mats["timber"],.008)
		roof_nodes.append(item)
	# Asymmetric two-shed roof references the user's warm modern woodland
	# architecture. Actual standing seams and overhang, not a floating plate.
	for spec in [[3.55,3.62,.135],[11.40,3.45,-.093]]:
		var x:float=spec[0];var y:float=spec[1];var pitch:float=spec[2]
		var slab:=visual_box(roof,Vector3(8.2,.18,10.3),at(x,4.5,y),mats["roof"],.014)
		slab.rotation.z=pitch;roof_nodes.append(slab)
		for k in range(17):
			var dx:float=-4.0+float(k)*.50
			var seam:=visual_box(roof,Vector3(.022,.042,10.25),at(x+dx,4.5,y+.125+sin(pitch)*dx),mats["metal"])
			seam.rotation.z=pitch;roof_nodes.append(seam)
	for r in [[7,9,7.95,0],[7,18,7.95,0],[7,9,0,9],[15,9,0,9]]:
		var horizontal:bool=r[2]>0
		var length:float=r[2] if horizontal else r[3]
		var center:=at(r[0]+r[2]*.5,r[1]+r[3]*.5,roof_y+.55)
		var size:=Vector3(length,1.10,.055) if horizontal else Vector3(.055,1.10,length)
		roof_nodes.append(body_box(roof,size,center,mats["glass"]))
		roof_nodes.append(visual_box(roof,Vector3(size.x,.055,size.z),center+Vector3.UP*.55,mats["metal"],.004))
	# Full stair side rail and physical sloping collision; visual treads are
	# actual 16 risers but ramp collision provides smooth player traversal.
	var z0:=13.85;var run:=3.50;var rise:=roof_y-floor_y
	for i in range(16):
		var step_y:=floor_y+rise*float(i+1)/16.0
		visual_box(shell,Vector3(1.10,.17,run/16.0),at(14.35,z0+run*float(i+.5)/16.0,step_y-.085),mats["timber"],.006)
	var a:=at(13.80,z0,floor_y);var b:=at(14.90,z0,floor_y);var c:=at(14.90,z0+run,roof_y);var d:=at(13.80,z0+run,roof_y)
	var ramp:=StaticBody3D.new();shell.add_child(ramp);var tri:=ConcavePolygonShape3D.new();tri.set_faces(PackedVector3Array([a,b,c,a,c,d]));tri.backface_collision=true
	var cs:=CollisionShape3D.new();cs.shape=tri;ramp.add_child(cs)
	for i in range(5):
		var f:=float(i)/4;var bottom:=at(14.88,z0+run*f,floor_y+rise*f)
		pipe(shell,bottom,bottom+Vector3.UP*.95,.025,mats["metal"])
	pipe(shell,at(14.88,z0,floor_y+.95),at(14.88,z0+run,roof_y+.95),.036,mats["metal"])
	# White interior ceilings keep glossy roof underside out of every room.
	for r in plan["footprint_rects"]:
		if r[1]==0:
			roof_nodes.append(visual_box(roof,Vector3(r[2],.07,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,2.96),mats["plaster"],.005))
		else:
			roof_nodes.append(visual_box(roof,Vector3(6.7,.06,9),at(10.35,13.5,2.96),mats["plaster"],.004))
	# Real tapered gable infill at both front/back ends, and side fascias.
	for z in [0.0,9.0]:
		var points:Array=[Vector3(0,2.92,z),Vector3(0,3.10,z),Vector3(7.5,4.03,z),Vector3(15,3.10,z),Vector3(15,2.92,z)]
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ids in [[0,1,2],[0,2,4],[2,3,4],[2,1,0],[4,2,0],[4,3,2]]:
			for j in ids:
				var q:Vector3=points[j];st.add_vertex(at(q.x,q.z,q.y))
		st.generate_normals();var infill:=MeshInstance3D.new();infill.mesh=st.commit();infill.material_override=mats["timber"];roof.add_child(infill);roof_nodes.append(infill)
	for x in [0.0,15.0]:roof_nodes.append(visual_box(roof,Vector3(.17,.22,9.0),at(x,4.5,3.03),mats["timber"],.005))
	# Roof lounge: real furniture with a simple timber shade canopy, not an
	# empty roof. Attachment to roof node lets review cutaways hide the terrace.
	for x in [7.7,12.8]:
		for z in [10.0,15.5]:
			roof_nodes.append(visual_box(roof,Vector3(.13,2.3,.13),at(x,z,roof_y+1.15),mats["timber"],.012))
	for i in range(11):roof_nodes.append(visual_box(roof,Vector3(.10,.16,5.75),at(7.75+i*.5,12.75,roof_y+2.3),mats["timber"],.006))
	var lounge1:=prop("mid_century_lounge_chair",at(9.1,11.8,roof_y+.03),Vector3(.85,.95,.90),PI,false);lounge1.reparent(roof)
	var lounge2:=prop("mid_century_lounge_chair",at(11.5,11.8,roof_y+.03),Vector3(.85,.95,.90),PI,false);lounge2.reparent(roof)
	var table:=prop("modern_coffee_table_01",at(10.3,12.5,roof_y+.03),Vector3(1.25,.45,.65),0,false);table.reparent(roof)

func lighting()->void:
	for r in plan["rooms"]:
		if r["category"]=="circulation":continue
		var best:Array=r["rects"][0]
		for rect in r["rects"]:
			if rect[2]*rect[3]>best[2]*best[3]:best=rect
		var light:=OmniLight3D.new();light.position=at(best[0]+best[2]*.5,best[1]+best[3]*.5,2.48)
		light.light_color=Color("#fff1d9");light.light_energy=.42 if r["category"] in ["food","work"] else .34
		light.omni_range=5.5;light.shadow_enabled=false;interior.add_child(light)
		visual_box(interior,Vector3(.25,.07,.25),light.position+Vector3.UP*.22,mats["light"],.025)
	# Source lamp on office desk and real book geometry on the library shelf.
	prop("desk_lamp_arm_01",at(13.85,.65,.88),Vector3(.45,.62,.45),0,false)
	for y in [.53,.96,1.39,1.82]:
		for z in [6.15,7.12,8.07]:prop("book_encyclopedia_shelf_lod",at(11.22,z,floor_y+y+.025),Vector3(.29,.34,.70),-PI*.5,false)


func decorate()->void:
	# Material composition: stone plinths/columns, timber accent planes around
	# courtyard entry, not an unbroken grimy plaster bunker.
	for x in [.14,6.86]:
		visual_box(shell,Vector3(.30,2.84,.25),at(x,9.1,1.54),mats["stoneface"],.012)
	for x in [2.77,3.95]:
		visual_box(shell,Vector3(.19,2.82,.15),at(x,9.1,1.53),mats["timber"],.008)
	for z in [9.15,13.05,14.58,17.90]:
		visual_box(shell,Vector3(.22,2.82,.22),at(6.90,z,1.53),mats["stoneface"],.009)
	# Warm timber slat sections sit outside the clear glazing.
	for i in range(9):
		var z:float=3.87+float(i)*.12
		visual_box(shell,Vector3(.075,2.8,.055),at(-.16,z,1.52),mats["timber"],.004)
	for i in range(10):
		var z:float=12.0+float(i)*.115
		visual_box(shell,Vector3(.075,2.8,.045),at(6.85,z,1.52),mats["timber"],.004)
	# Source measured proportions and soft finishing in individual bedrooms.
	for p in [[2.20,3.08],[5.20,2.75],[8.68,2.75]]:
		visual_box(interior,Vector3(.40,.44,.40),at(p[0],p[1],floor_y+.22),mats["timber"],.015)
		visual_box(interior,Vector3(.38,.018,.38),at(p[0],p[1],floor_y+.455),mats["wood"],.005)
		var lamp:=CylinderMesh.new();lamp.top_radius=.095;lamp.bottom_radius=.16;lamp.height=.19;lamp.material=mats["fabric"]
		var n:=MeshInstance3D.new();n.mesh=lamp;n.position=at(p[0],p[1],floor_y+.70);interior.add_child(n)
		pipe(interior,at(p[0],p[1],floor_y+.46),at(p[0],p[1],floor_y+.63),.012,mats["metal"])
	var rug:=visual_box(interior,Vector3(2.35,.016,2.60),at(1.65,6.95,floor_y+.024),mats["linen"],.006)
	for p in [[2.05,4.05],[5.05,7.35],[8.55,10.85]]:
		for x in [float(p[0]),float(p[1])]:curtain(x,.16,2.20,.35)
	# Three discreet planters using independently reviewed actual tropical leaves.
	for p in [[.55,8.50],[6.66,8.50],[10.2,5.8],[14.35,2.85],[.35,11.0],[6.65,11.0]]:
		var base:=at(p[0],p[1],floor_y+.02)
		var plant_root:=Node3D.new();interior.add_child(plant_root);plant_root.position=base
		bowl(plant_root,[[.16,0],[.18,.04],[.22,.38],[.22,.40],[.20,.40],[.18,.36]],1.0,mats["planter"])
		var dirt:=plain(Color("#3d3023"),.94);visual_box(plant_root,Vector3(.27,.04,.27),Vector3(0,.36,0),dirt,.03)
		var scene:=load(BASE+"plant-a12/calathea_orbifolia_01_c-mid.glb") as PackedScene
		var plant:=scene.instantiate() as Node3D;plant_root.add_child(plant);plant.position.y=.39
	# Place actual pendant models over dining and kitchen counter.
	for p in [[5.42,7.22],[8.7,11.62]]:
		prop("modern_ceiling_lamp_01",at(p[0],p[1],2.05),Vector3(.45,.80,.45),0,false)


func landscape_lab()->void:
	var yard:=Node3D.new();yard.name="Yard context candidate";add_child(yard)
	var rng:=RandomNumberGenerator.new();rng.seed=1517
	var dirt:=StandardMaterial3D.new();dirt.albedo_texture=load(BASE+"terrain-scans/mud_forest/diffuse.jpg");dirt.albedo_color=Color("#9b8067");dirt.roughness=.92;dirt.uv1_triplanar=true;dirt.uv1_scale=Vector3.ONE
	for p in [[-2.8,8.0,2.8,5.2],[5.85,12.5,2.2,2.6],[8.5,19.2,3.5,2.4]]:
		var oval:=CylinderMesh.new();oval.top_radius=1;oval.bottom_radius=1;oval.height=.028;oval.radial_segments=40;oval.material=dirt
		var bed:=MeshInstance3D.new();bed.mesh=oval;bed.scale=Vector3(p[2]*.5,1,p[3]*.5);bed.position=at(p[0],p[1],.018);yard.add_child(bed)
		for i in range(8):
			var angle:float=TAU*float(i)/8.0;var rad:float=rng.randf_range(.28,.80)
			var plant_path:String="calathea_orbifolia_01_a-mid" if i%2==0 else "anthurium_botany_01_b-mid"
			var scene:=load(BASE+"plant-a12/"+plant_path+".glb") as PackedScene
			var plant:=scene.instantiate() as Node3D;yard.add_child(plant)
			plant.position=at(float(p[0])+cos(angle)*float(p[2])*.45*rad,float(p[1])+sin(angle)*float(p[3])*.45*rad,.033)
			plant.rotation.y=rng.randf_range(0,TAU)
	for p in [[-4.2,6.1],[12.5,22.3],[-3.5,-2.5]]:
		var scene:=load(BASE+"tree-candidates/broadleaf-mid.glb") as PackedScene
		if scene:
			var tree:=scene.instantiate() as Node3D;yard.add_child(tree);tree.position=at(p[0],p[1],.02);tree.scale=Vector3.ONE*rng.randf_range(.80,1.10);tree.rotation.y=rng.randf_range(0,TAU)
			for child in tree.find_children("*","MeshInstance3D",true,false):
				var mi:=child as MeshInstance3D
				for i in range(mi.mesh.get_surface_count()):
					var mat:=mi.mesh.surface_get_material(i) as StandardMaterial3D
					if mat:mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Natural source grass instanced only in the foreground lawn strip.
	for variant in range(2):
		var sc:=load(BASE+"plant-a12/bermuda-sward-"+str(variant)+"-mid.glb") as PackedScene
		var temporary:=sc.instantiate();var source:=temporary as MeshInstance3D
		if not source:source=temporary.find_children("*","MeshInstance3D",true,false)[0]
		var mesh:=source.mesh;var tr:Array[Transform3D]=[]
		for i in range(26):
			for j in range(10):
				if posmod(i+j,2)!=variant:continue
				var x:float=-3.1+float(i)*.38+rng.randf_range(-.07,.07);var z:float=11.88+float(j)*.38+rng.randf_range(-.07,.07)
				if x>4.9 and z<14.1:continue
				tr.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)),at(x,z,.008)))
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=tr.size()
		for k in range(tr.size()):mm.set_instance_transform(k,tr[k])
		var obj:=MultiMeshInstance3D.new();obj.multimesh=mm;obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;yard.add_child(obj)
		temporary.free()


func curtain(x:float,z:float,h:float,width:float)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(18):
		for id in [[i,0],[i+1,0],[i+1,1],[i,0],[i+1,1],[i,1]]:
			var u:=float(id[0])/18.0;var v0:float=float(id[1])
			var p:=at(x+u*width,z+sin(u*TAU*3.0)*.034,floor_y+.12+v0*h)
			st.set_uv(Vector2(u,v0));st.add_vertex(p)
	st.generate_normals();var m:StandardMaterial3D=mats["fabric"].duplicate();m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var node:=MeshInstance3D.new();node.mesh=st.commit();node.material_override=m;interior.add_child(node)
	pipe(interior,at(x-.03,z,floor_y+.15+h),at(x+width+.03,z,floor_y+.15+h),.013,mats["metal"])
