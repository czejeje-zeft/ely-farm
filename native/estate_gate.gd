extends EstateInteractable
class_name EstateGate
## Reusable native two-leaf farm gate with real hinges/collision and persistent state.
## Canonical opening 8 m, 1.65 m height. Interaction is optional lookdev until reviewed.
signal changed(opened:bool)
const HALF_WIDTH:=3.90
const HEIGHT:=1.65
const MAX_ANGLE:=PI*.5
const SWING_RATE:=1.75
var leaf_a:AnimatableBody3D
var leaf_b:AnimatableBody3D
var target_open:bool=false
var direction_sign:float=1.0
var swing:float=0.0
var moving:bool=false
var motion_blocked:bool=false
var steel:StandardMaterial3D
var zinc:StandardMaterial3D
var concrete:StandardMaterial3D
var latch:StandardMaterial3D

func _ready()->void:
	name="Main Farm Gate"
	steel=material(Color("#354244"),.56,.53)
	zinc=material(Color("#798886"),.72,.49)
	concrete=material(Color("#747870"),0.0,.92)
	latch=material(Color("#515b57"),.65,.36)
	leaf_a=make_leaf(-4.0,1.0);leaf_b=make_leaf(4.0,-1.0)
	for z in [-4.0,4.0]:make_post(float(z))
	apply_swing()

func material(c:Color,metal:float,rough:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metal;m.roughness=rough
	return m

func batch_boxes(owner:Node3D,sizes:Array[Vector3],positions:Array[Vector3],mat:Material)->MultiMeshInstance3D:
	assert(sizes.size()==positions.size())
	var mesh:=BoxMesh.new();mesh.size=Vector3.ONE;mesh.material=mat
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=sizes.size()
	for i in range(sizes.size()):
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(sizes[i]),positions[i]))
	var obj:=MultiMeshInstance3D.new();obj.multimesh=mm;owner.add_child(obj);return obj

func batch_rods(owner:Node3D,segments:Array,mat:Material,radius:float)->void:
	var mesh:=CylinderMesh.new();mesh.top_radius=1;mesh.bottom_radius=1;mesh.height=1;mesh.radial_segments=8;mesh.rings=1;mesh.material=mat
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=segments.size()
	for i in range(segments.size()):
		var a:Vector3=segments[i][0];var b:Vector3=segments[i][1];var axis:Vector3=(b-a).normalized()
		var ref:=Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD))<.9 else Vector3.RIGHT
		var xx:=axis.cross(ref).normalized();var zz:=xx.cross(axis).normalized()
		var basis:=Basis(xx*radius,axis*a.distance_to(b),zz*radius)
		mm.set_instance_transform(i,Transform3D(basis,(a+b)*.5))
	var obj:=MultiMeshInstance3D.new();obj.multimesh=mm;owner.add_child(obj)

func make_leaf(z:float,sign_z:float)->AnimatableBody3D:
	var body:=AnimatableBody3D.new();body.name="FarmGateLeaf";body.position=Vector3(0,0,z)
	body.collision_layer=1;body.collision_mask=0;body.sync_to_physics=false
	body.add_to_group("estate_interactable");body.set_meta("interactable_kind","gate");add_child(body)
	var collision:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=Vector3(.10,HEIGHT-.06,HALF_WIDTH);collision.shape=shape
	collision.position=Vector3(0,HEIGHT*.5,sign_z*HALF_WIDTH*.5);body.add_child(collision)
	var sizes:Array[Vector3]=[];var pos:Array[Vector3]=[]
	for y in [.15,HEIGHT-.05,.85]:
		sizes.append(Vector3(.060,.055,HALF_WIDTH));pos.append(Vector3(0,y,sign_z*HALF_WIDTH*.5))
	for z0 in [.04,HALF_WIDTH-.04]:
		sizes.append(Vector3(.06,HEIGHT-.12,.06));pos.append(Vector3(0,(HEIGHT+.05)*.5,z0*sign_z))
	batch_boxes(body,sizes,pos,steel)
	# Galvanized diamond mesh, genuine 3D wire (not alpha-only texture).
	var wires:Array=[]
	var w:=HALF_WIDTH-.18;var h:=HEIGHT-.31;var step:=.12
	for direction in [-1.0,1.0]:
		for i in range(-ceili(h/step)-1,ceili(w/step)+2):
			var y0:=float(i)*step
			var z_start:=maxf(0.0,minf(y0,y0+direction*h))
			var z_end:=minf(w,maxf(y0,y0+direction*h))
			if z_end-z_start<.015:continue
			var a:=Vector3(.009,.20+(z_start-y0)*direction,sign_z*(.09+z_start))
			var b:=Vector3(.009,.20+(z_end-y0)*direction,sign_z*(.09+z_end))
			wires.append([a,b])
	batch_rods(body,wires,zinc,.0038)
	# Diagonal brace, hinge studs, consistent latch mounted at inner edge.
	batch_rods(body,[[Vector3(0,.19,.05*sign_z),Vector3(0,HEIGHT-.09,(HALF_WIDTH-.06)*sign_z)]],steel,.023)
	var hardware_sizes:Array[Vector3]=[Vector3(.12,.15,.20),Vector3(.07,.075,.28)]
	var hardware_pos:Array[Vector3]=[Vector3(0,.86,sign_z*(HALF_WIDTH-.1)),Vector3(.055,.86,sign_z*(HALF_WIDTH-.13))]
	batch_boxes(body,hardware_sizes,hardware_pos,latch)
	var hinge_segments:Array=[]
	for y in [.31,1.33]:hinge_segments.append([Vector3(0,y-.075,0),Vector3(0,y+.075,0)])
	batch_rods(body,hinge_segments,latch,.043)
	return body

func make_post(z:float)->void:
	var body:=StaticBody3D.new();body.name="GatePost";body.position=Vector3(0,0,z)
	body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");body.set_meta("interactable_kind","gate");add_child(body)
	var sizes:Array[Vector3]=[Vector3(.21,1.87,.21),Vector3(.27,.10,.27)]
	var poses:Array[Vector3]=[Vector3(0,.935,0),Vector3(0,1.92,0)]
	batch_boxes(body,sizes,poses,steel)
	var footing_sizes:Array[Vector3]=[Vector3(.48,.10,.48)]
	var footing_pos:Array[Vector3]=[Vector3(0,.05,0)]
	batch_boxes(body,footing_sizes,footing_pos,concrete)
	var col:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(.24,1.9,.24);col.shape=sh;col.position=Vector3(0,.95,0);body.add_child(col)

func prompt()->String:
	if motion_blocked:return "Clear gate sweep"
	if moving:return "Gate moving"
	return "Close gate" if target_open else "Open gate"

func safe_to_close(actor_world:Vector3)->bool:
	var a:=to_local(actor_world)
	# Do not sweep the leaf through a player on the swing side. Conservative
	# occupied zone; future NPC/vehicle collision checks will use the same contract.
	return not (a.x*direction_sign>-.10 and a.x*direction_sign<HALF_WIDTH+.45 and absf(a.z)<4.25)

func toggle(actor_world:Vector3)->bool:
	if moving:
		last_message="Gate moving";return false
	if target_open and not safe_to_close(actor_world):
		last_message="Clear the gate swing area";return false
	if not target_open:
		var a:=to_local(actor_world)
		direction_sign=1.0 if a.x<=0.0 else -1.0 # swing away from user
	target_open=not target_open;moving=true;motion_blocked=false;last_message=""
	return true

func apply_swing()->void:
	leaf_a.rotation.y=swing*direction_sign;leaf_b.rotation.y=-swing*direction_sign

func _physics_process(delta:float)->void:
	if not moving:return
	# Moving leaves must not swing through a player who walks into the path.
	motion_blocked=false
	for actor in get_tree().get_nodes_in_group("estate_player"):
		if actor is Node3D and not safe_to_close(actor.global_position):
			motion_blocked=true;last_message="Clear gate sweep";return
	var goal:=MAX_ANGLE if target_open else 0.0
	swing=move_toward(swing,goal,SWING_RATE*delta)
	apply_swing()
	if is_equal_approx(swing,goal):
		moving=false;changed.emit(target_open)

func state()->Dictionary:
	return {"version":1,"open":target_open,"direction":direction_sign}

func restore(data:Dictionary)->bool:
	if int(data.get("version",0))!=1:return false
	var d:float=float(data.get("direction",0.0))
	if d!=1.0 and d!=-1.0:return false
	direction_sign=d;target_open=bool(data.get("open",false));swing=MAX_ANGLE if target_open else 0.0
	moving=false;motion_blocked=false;apply_swing();return true
