extends EstateInteractable
class_name EstateDoor
## One-leaf 0.90 x 2.10m interior hinged timber door; same interaction contract.
const WIDTH:=.90
const HEIGHT:=2.10
const MAX_SWING:=PI*.5
var panel:AnimatableBody3D
var opened:bool=false
var direction_sign:float=1.0
var fixed_swing:float=0.0
var angle:float=0.0
var moving:bool=false
var blocked:bool=false
var wooden:StandardMaterial3D
var frame_mat:StandardMaterial3D
var metal:StandardMaterial3D

func _ready()->void:
	wooden=StandardMaterial3D.new()
	wooden.albedo_color=Color("#705039");wooden.roughness=.66
	var texture_path:="res://assets/generated/door-lab/oak_diff.jpg"
	if ResourceLoader.exists(texture_path):
		wooden.albedo_texture=load(texture_path);wooden.albedo_color=Color(.55,.50,.43);wooden.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		wooden.normal_enabled=true;wooden.normal_texture=load("res://assets/generated/door-lab/oak_nor_gl.jpg")
		wooden.normal_scale=.35;wooden.uv1_triplanar=true;wooden.uv1_scale=Vector3(.8,.8,.8)
	frame_mat=StandardMaterial3D.new();frame_mat.albedo_color=Color("#504236");frame_mat.roughness=.76
	metal=StandardMaterial3D.new();metal.albedo_color=Color("#525a5a");metal.metallic=.7;metal.roughness=.32
	panel=AnimatableBody3D.new();panel.position=Vector3(-WIDTH*.5,0,0);panel.collision_layer=1;panel.collision_mask=0;panel.sync_to_physics=false
	panel.add_to_group("estate_interactable");add_child(panel)
	visual_box(panel,Vector3(WIDTH-.025,HEIGHT-.025,.045),Vector3(WIDTH*.5,HEIGHT*.5,0),wooden)
	collider(panel,Vector3(WIDTH-.025,HEIGHT-.025,.05),Vector3(WIDTH*.5,HEIGHT*.5,0))
	# Inset face joints, trim and hardware with true dimensions.
	for z in [-.026,.026]:
		for y in [.12,HEIGHT-.12]:
			visual_box(panel,Vector3(WIDTH-.10,.024,.009),Vector3(WIDTH*.5,y,z),frame_mat)
		for x in [.07,WIDTH-.07]:
			visual_box(panel,Vector3(.024,HEIGHT-.20,.009),Vector3(x,HEIGHT*.5,z),frame_mat)
		var direction:=1.0 if z>0 else -1.0
		rod(panel,Vector3(.76,1.04,z),Vector3(.76,1.04,z+direction*.055),.026,metal)
		rod(panel,Vector3(.76,1.04,z+direction*.055),Vector3(.61,1.04,z+direction*.055),.011,metal)
		rod(panel,Vector3(.76,.96,z),Vector3(.76,.96,z+direction*.02),.018,metal)
	for y in [.28,1.82]:rod(panel,Vector3(.005,y-.065,0),Vector3(.005,y+.065,0),.014,metal)
	for side in [-1.0,1.0]:
		var jamb:=StaticBody3D.new();jamb.collision_layer=1;jamb.collision_mask=0;jamb.add_to_group("estate_interactable");add_child(jamb)
		var pos:=Vector3(side*(WIDTH*.5+.045),HEIGHT*.5,0)
		visual_box(jamb,Vector3(.09,HEIGHT+.09,.20),pos,frame_mat)
		collider(jamb,Vector3(.09,HEIGHT+.09,.20),pos)
	visual_box(self,Vector3(WIDTH+.18,.09,.20),Vector3(0,HEIGHT+.045,0),frame_mat)
	apply_angle()

func visual_box(owner:Node3D,size:Vector3,pos:Vector3,mat:Material)->void:
	var m:=beveled_box(size,minf(.004,minf(size.x,minf(size.y,size.z))*.12),mat)
	var n:=MeshInstance3D.new();n.mesh=m;n.position=pos;owner.add_child(n)

func collider(owner:CollisionObject3D,size:Vector3,pos:Vector3)->void:
	var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;c.shape=box;c.position=pos;owner.add_child(c)

func rod(owner:Node3D,a:Vector3,b:Vector3,r:float,mat:Material)->void:
	var mesh:=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=a.distance_to(b);mesh.radial_segments=16;mesh.rings=1;mesh.material=mat
	var n:=MeshInstance3D.new();n.mesh=mesh;n.position=(a+b)*.5
	var axis:Vector3=(b-a).normalized();var ref:=Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD))<.9 else Vector3.RIGHT
	var xx:=axis.cross(ref).normalized();n.basis=Basis(xx,axis,xx.cross(axis).normalized());owner.add_child(n)

func prompt()->String:
	if blocked:return "Clear door sweep"
	if moving:return "Door moving"
	return "Close door" if opened else "Open door"

func safe(actor:Vector3)->bool:
	var a:=to_local(actor);var side:float=-a.z*direction_sign
	return not (side>-.10 and side<WIDTH+.42 and absf(a.x)<WIDTH*.6)

func toggle(actor_world:Vector3)->bool:
	if moving:last_message="Door moving";return false
	if opened and not safe(actor_world):last_message="Clear door sweep";return false
	if not opened:direction_sign=fixed_swing if fixed_swing!=0.0 else (1.0 if to_local(actor_world).z>=0.0 else -1.0)
	opened=not opened;moving=true;blocked=false;last_message="";return true

func apply_angle()->void:
	panel.rotation.y=angle*direction_sign

func _physics_process(delta:float)->void:
	if not moving:return
	blocked=false
	for actor in get_tree().get_nodes_in_group("estate_player"):
		if actor is Node3D and not safe(actor.global_position):blocked=true;return
	var goal:=MAX_SWING if opened else 0.0
	angle=move_toward(angle,goal,2.4*delta);apply_angle()
	if is_equal_approx(angle,goal):moving=false

func state()->Dictionary:
	return {"version":1,"open":opened,"direction":direction_sign}

func restore(data:Dictionary)->bool:
	if int(data.get("version",0))!=1:return false
	var sign_value:=float(data.get("direction",0))
	if sign_value not in [-1.0,1.0]:return false
	direction_sign=sign_value;opened=bool(data.get("open",false));angle=MAX_SWING if opened else 0.0
	moving=false;blocked=false;apply_angle();return true

func beveled_box(size:Vector3,radius:float,mat:Material)->ArrayMesh:
	# Small true edge bevels rather than painted seams. Shared rounded
	# normals across adjacent faces make handles and jamb catches plausible.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half:=size*.5
	var core:=half-Vector3.ONE*radius
	for face in range(3):
		var u:=(face+1)%3;var v:=(face+2)%3
		var us:=PackedFloat32Array([-half[u],-half[u]+radius*.5,-core[u],core[u],half[u]-radius*.5,half[u]])
		var vs:=PackedFloat32Array([-half[v],-half[v]+radius*.5,-core[v],core[v],half[v]-radius*.5,half[v]])
		for sign_value in [-1.0,1.0]:
			for i in range(us.size()-1):
				for j in range(vs.size()-1):
					var order:=[Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]
					if sign_value>0.0:order=[order[0],order[2],order[1],order[3],order[5],order[4]]
					for index in order:
						var p:=Vector3.ZERO;p[face]=half[face]*sign_value;p[u]=us[index.x];p[v]=vs[index.y]
						var q:=Vector3(clampf(p.x,-core.x,core.x),clampf(p.y,-core.y,core.y),clampf(p.z,-core.z,core.z))
						var normal:Vector3=(p-q).normalized()
						st.set_normal(normal);st.set_uv(Vector2(us[index.x]/size[u]+.5,vs[index.y]/size[v]+.5));st.add_vertex(q+normal*radius)
	st.set_material(mat);return st.commit()

func interaction_audio()->String:
	return "wood"
