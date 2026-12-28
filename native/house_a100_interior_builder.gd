extends HouseA23Builder
## Isolated A100 R2 interior. Exterior shell/roof/openings identical to A55.
## All new furniture station anchors use measured source mesh transforms.
const Pocket=preload("res://estate_pocket_door_a100.gd")
var source_anchors:Dictionary={}
var interior_layout_revision:String="A100-R2"
var privacy_glazing_count:int=0
var pocket_wall_count:int=0
var actual_door_count:int=0

func build()->void:
	source_anchors.clear()
	plan=JSON.parse_string(FileAccess.get_file_as_string(BASE+"house-interior-a100/house-plan-r2.json"))
	floor_y=float(plan["floor_level"]);roof_y=float(plan["roof_level"]);material_setup()
	shell=Node3D.new();shell.name="Measured shell";add_child(shell)
	interior=Node3D.new();interior.name="Functionally arranged furniture";add_child(interior)
	roof=Node3D.new();roof.name="Roof / terrace";add_child(roof)
	for r in plan["footprint_rects"]:
		body_box(shell,Vector3(r[2],floor_y,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,floor_y*.5),mats["base"])
	for room in plan["rooms"]:
		var category:String=room["category"]
		var mat:Material=mats["tile"] if category in ["wet","food","support"] or room["id"] in ["workshop","stairs"] else mats["wood"]
		if room["id"]=="hall" or room["id"]=="access":mat=mats["wood"]
		for r in room["rects"]:
			visual_box(shell,Vector3(r[2],.014,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,floor_y+.007),mat,.004)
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
	print("HOUSE_A100_INTERIOR_BUILT doors=",doors.size()," wallSegments=",wall_count," windows=",window_count," furniture=",furniture_count)


func source_row_a100(id:String)->Dictionary:
	for row in plan.furniture:
		if str(row.id)==id:return row
	return {}
func anchor_a100(id:String)->Dictionary:
	assert(source_anchors.has(id),"missing actual furniture anchor "+id)
	return source_anchors[id]
func record_anchor(id:String,n:Node3D,row:Dictionary)->void:
	var b:=model_bounds(n);var t:=interior.global_transform.affine_inverse()*n.global_transform
	source_anchors[id]={"id":id,"position":t.origin,"basis":t.basis,"aabb":b,"plan_center":Vector2(float(row.x),float(row.z)),"source_asset":str(row.get("asset","")),"actual_mesh_count":n.find_children("*","MeshInstance3D",true,false).size(),"custom_yaw":float(row.get("custom_yaw",0.))}
func furnish(r:Dictionary)->void:
	var kind:String=r.kind;var x:float=r.x;var z:float=r.z;var w:float=r.w;var d:float=r.d;var h:float=r.h
	var center:=at(x,z,floor_y+.015);var angle:=deg_to_rad(float(r.rotation));var yaw:=deg_to_rad(float(r.get("custom_yaw",0.)))
	var root:=Node3D.new();root.name=str(r.id);root.position=center;interior.add_child(root);root.set_meta("room_id",str(r.room))
	var custom:bool=kind in ["bed","wardrobe","sofa","desk","dining table","bookcase","counter","sink","fridge","pastry bench","oven","stand mixer","electronics bench","printer bench","server rack","3D printer","electronics tools","washer dryer","utility sink","shower","vanity","toilet","low storage cabinet","boot bench","solid prep counter","media screen"]
	if r.get("asset")!=null and not custom:
		if kind=="microwave":center.y=floor_y+.94
		var prop_root:=prop(str(r.asset),center,Vector3(w,h,d),angle,bool(r.collision));prop_root.set_meta("room_id",str(r.room));record_anchor(str(r.id),prop_root,r)
	else:
		root.rotation.y=yaw
		if kind=="low storage cabinet" or kind=="solid prep counter":actual_cabinet_a100(root,r)
		elif kind=="boot bench":
			cub(root,w,.065,d,0,.41,0,"timber",.015);for xx in [-w*.4,w*.4]:cub(root,.055,.37,d*.84,xx,.185,0,"metal",.006)
			cub(root,w*.85,.04,d*.85,0,.12,0,"timber",.006)
		elif kind=="media screen":
			var a:=anchor_a100("family-media");root.position.y=a.aabb.end.y
			cub(root,.065,h,d,0,h*.5,0,"dark",.013);cub(root,.009,h*.91,d*.94,-.038,h*.50,0,"screen",.005);cub(root,.18,.03,d*.43,0,.015,0,"metal",.005);cub(root,.045,.15,.045,0,.08,0,"steel",.007)
		else:custom_furniture(root,kind,w,d,h,r)
		if bool(r.collision) and kind!="shower":
			var body:=body_box(interior,Vector3(w,h,d),center+Vector3.UP*h*.5);body.rotation.y=yaw
		record_anchor(str(r.id),root,r)
	furniture_count+=1
func actual_cabinet_a100(root:Node3D,r:Dictionary)->void:
	var w:float=r.w;var d:float=r.d;var h:float=r.h;var is_prep:bool=r.kind=="solid prep counter";var front_west:bool=str(r.id).ends_with("east")
	cub(root,w*.97,h-.07,d*.96,0,(h-.07)*.5,0,"timber",.012);cub(root,w,.045,d,0,h-.0225,0,"stone" if is_prep else "timber",.008)
	if front_west:
		cub(root,.026,h-.14,d*.88,-w*.495,(h-.06)*.5,0,"wood",.005);cub(root,.036,.024,d*.45,-w*.53,h-.19,0,"steel",.005)
	else:
		var sign:float=-1. if is_prep else 1.;var pieces:int=maxi(1,ceili(w/.55))
		for i in range(pieces):
			var xx:float=-w*.5+(float(i)+.5)*w/float(pieces);cub(root,w/float(pieces)-.012,h-.14,.024,xx,(h-.06)*.5,sign*d*.49,"wood",.005);cub(root,w/float(pieces)*.45,.022,.034,xx,h-.19,sign*d*.53,"steel",.005)
func build_wall(w:Dictionary)->void:
	var pockets:Array=[]
	for o in w.openings:
		if str(o.get("style",""))=="pocket-slide":pockets.append(o)
	if pockets.is_empty():super.build_wall(w);return
	assert(pockets.size()==1 and w.axis=="z")
	var o:Dictionary=pockets[0];var a:float=o.start;var b:float=o.end;var h:float=plan.wall_height;var height:float=o.height;var pocket_start:float=a-.90
	assert(pocket_start>float(w.start)+.05)
	# Two real solid wall skins leave a concealed panel cavity. Exact visible
	# thickness and aligned outer corners; full lintel/closed end preserve wall.
	line_section(w,float(w.start),pocket_start,0,h)
	var thickness:float=w.thickness;var skin:float=.035;var z:float=(a+pocket_start)*.5;var x:float=w.fixed
	for side in [-1.,1.]:
		body_box(shell,Vector3(skin,height,a-pocket_start),at(x+side*(thickness*.5-skin*.5),z,floor_y+height*.5),mats.plaster);wall_count+=1
		visual_box(shell,Vector3(.018,.075,a-pocket_start),at(x+side*(thickness*.5+.008),z,floor_y+.05),mats.timber,.003)
	line_section(w,pocket_start,a,height,h-height);line_section(w,a,b,height,h-height);line_section(w,b,float(w.end),0,h)
	var door:=Pocket.new();door.name=str(o.id);door.fixed_swing=1.;door.position=at(x,(a+b)*.5,floor_y+.006);door.rotation.y=-PI*.5;shell.add_child(door);doors[o.id]=door;pocket_wall_count+=1
func window_frame(w:Dictionary,o:Dictionary)->void:
	super.window_frame(w,o)
	if str(o.id)!="ensuite-frosted":return
	# Privacy layer inside the original A55 frame, no alteration of facade
	# glazing dimensions or exterior frame/stone/plaster.
	var mat:=plain(Color("#dce3de"),.67);mat.metallic=0.;mat.specular_mode=BaseMaterial3D.SPECULAR_SCHLICK_GGX
	var wid:float=float(o.end)-float(o.start);var hei:float=o.height;var zz:float=(float(o.start)+float(o.end))*.5
	visual_box(shell,Vector3(.004,hei-.075,wid-.075),at(.022,zz,floor_y+float(o.sill)+hei*.5),mat);privacy_glazing_count+=1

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
	# Preserve A23 actual exterior masonry models, not a new facade.
	var masonry:=MasonryA23.new();var high:bool="--courtyard-detail" in OS.get_cmdline_user_args()
	var front:=masonry.column(.30,.25,2.84,high);var small:=masonry.column(.22,.22,2.82,high)
	for x in [.14,6.86]:
		var n:=MeshInstance3D.new();n.mesh=front;n.position=at(x,9.1,1.54);shell.add_child(n)
	for z in [9.15,13.05,14.58,17.90]:
		var n:=MeshInstance3D.new();n.mesh=small;n.position=at(6.90,z,1.53);shell.add_child(n)
	# Soft furnishings/functional accessories positioned using source furniture rows.
	visual_box(interior,Vector3(2.65,.016,2.60),at(1.70,6.82,floor_y+.024),mats.linen,.006)
	for w in plan.walls:
		for o in w.openings:
			if str(o.id) in ["master-north","bed2-north","bed3-north"]:
				curtain(float(o.start)+.12,.16,2.20,.32);curtain(float(o.end)-.12,.16,2.20,.32)
	# Actual source book sets on varied shelf levels, measured bookcase center.
	var bc:Dictionary=source_row_a100("library-bookcase")
	for y in [.53,.96,1.39,1.82]:
		for i in range(3):
			var zz:float=float(bc.z)+(float(i)-1.)*.75;var len:float=.54+.11*float((i+roundi(y*3.))%3)
			prop("book_encyclopedia_shelf_lod",at(float(bc.x),zz,floor_y+y+.025),Vector3(.29,.33,len),-PI*.5,false)
	prop("desk_lamp_arm_01",at(13.85,.65,.88),Vector3(.45,.62,.45),0,false)
	for id in ["master-bed","bed2-bed","bed3-bed"]:
		var b:Dictionary=source_row_a100(id);var c:=at(float(b.x)-float(b.w)*.27,float(b.z)-float(b.d)*.38,floor_y+1.02)
		visual_box(interior,Vector3(.19,.05,.12),c,mats.timber,.008);pipe(interior,c,c+Vector3.UP*.16,.015,mats.metal)
		var shade:=CylinderMesh.new();shade.top_radius=.07;shade.bottom_radius=.10;shade.height=.12;shade.material=mats.fabric;var lamp:=MeshInstance3D.new();lamp.mesh=shade;lamp.position=c+Vector3.UP*.19;interior.add_child(lamp)
	# Pendants align with actual new table and worktop, original source models.
	prop("modern_ceiling_lamp_01",at(5.90,6.95,2.05),Vector3(.45,.80,.45),0,false)
	prop("modern_ceiling_lamp_01",at(8.20,11.15,2.05),Vector3(.45,.80,.45),0,false)
	# Warm material composition, actual small plant specimens out of walkways.
	for p in [[.32,8.47],[10.45,8.48],[14.42,3.45]]:
		var n:=Node3D.new();n.position=at(p[0],p[1],floor_y+.02);interior.add_child(n);bowl(n,[[.12,0],[.15,.04],[.18,.34],[.18,.36],[.16,.36],[.15,.32]],1.0,mats.planter)
		var scene:=load(BASE+"plant-a12/calathea_orbifolia_01_c-mid.glb") as PackedScene;var plant:=scene.instantiate() as Node3D;n.add_child(plant);plant.position.y=.35;plant.scale=Vector3.ONE*.70
	# Real stove hood aligned over canonical stove, visual only above reach.
	var stove:=source_row_a100("kitchen-stove");var hx:float=stove.x;var hz:float=stove.z
	visual_box(interior,Vector3(.78,.12,.46),at(hx,hz+.10,2.08),mats.steel,.012);visual_box(interior,Vector3(.31,.63,.23),at(hx,hz+.24,2.46),mats.steel,.008)
	for i in range(9):visual_box(interior,Vector3(.053,.012,.22),at(hx-.24+.06*float(i),hz+.02,2.012),mats.dark,.002)
