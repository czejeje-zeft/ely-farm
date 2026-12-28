extends EstateInteractable
class_name PenGateA46
const WIDTH:=2.30
var height:float=1.35
var poultry:bool=false
var leaf:AnimatableBody3D
var opened:bool=false
var moving:bool=false
var angle:float=0.
var material:Material
var mesh_material:Material
func _ready()->void:
 leaf=AnimatableBody3D.new();leaf.position=Vector3(0,0,-WIDTH*.5);leaf.collision_layer=1;leaf.collision_mask=0;leaf.sync_to_physics=false;leaf.add_to_group("estate_interactable");add_child(leaf)
 var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(.09,height-.06,WIDTH-.08);cs.shape=sh;cs.position=Vector3(0,height*.5,WIDTH*.5);leaf.add_child(cs)
 for y in [.14,height*.50,height-.045]:draw_box(Vector3(.045,.045,WIDTH-.08),Vector3(0,y,WIDTH*.5))
 for z in [.045,WIDTH-.045]:draw_box(Vector3(.06,height-.1,.06),Vector3(0,height*.5,z))
 if poultry and mesh_material:
  var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(WIDTH-.12,height-.20);q.material=mesh_material;n.mesh=q;n.rotation.y=PI*.5;n.position=Vector3(0,height*.5,WIDTH*.5);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;leaf.add_child(n)
 # Fixed latch-side control remains targetable after the moving leaf
 # swings away. Physical post collider is grouped as this gate.
 var post:=StaticBody3D.new();post.position=Vector3(0,0,WIDTH*.5);post.collision_layer=1;post.collision_mask=0;post.add_to_group("estate_interactable");add_child(post)
 var pc:=CollisionShape3D.new();var ps:=BoxShape3D.new();ps.size=Vector3(.18,height+.12,.18);pc.shape=ps;pc.position.y=(height+.12)*.5;post.add_child(pc)
 var pn:=MeshInstance3D.new();var pm:=BoxMesh.new();pm.size=ps.size;pm.material=material;pn.mesh=pm;pn.position=pc.position;post.add_child(pn)
 var latch:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=Vector3(.065,.13,.18);b.material=material;latch.mesh=b;latch.position=Vector3(-.055,height*.62,WIDTH-.09);leaf.add_child(latch)
func draw_box(size:Vector3,pos:Vector3)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;b.material=material;n.mesh=b;n.position=pos;leaf.add_child(n)
func prompt()->String:return "Wait for gate" if moving else ("Close pen gate" if opened else "Open pen gate")
func clear(actor:Vector3)->bool:
 var p:=to_local(actor)
 return not (p.x>-.24 and p.x<WIDTH+.32 and p.z> -WIDTH*.5-.24 and p.z<WIDTH*.5+.24)
func toggle(actor:Vector3)->bool:
 if moving:return false
 if not clear(actor):last_message="Move away from gate sweep";return false
 opened=not opened;moving=true;return true
func _physics_process(dt:float)->void:
 if not moving:return
 for n in get_tree().get_nodes_in_group("estate_player"):
  if not clear(n.global_position):return
 angle=move_toward(angle,PI*.5 if opened else 0.,dt*1.75);leaf.rotation.y=angle
 if is_equal_approx(angle,PI*.5 if opened else 0.):moving=false
func state()->Dictionary:return {"version":1,"open":opened}
func restore(d:Dictionary)->bool:
 if d.get("version")!=1 or typeof(d.get("open"))!=TYPE_BOOL:return false
 opened=d.open;angle=PI*.5 if opened else 0.;leaf.rotation.y=angle;moving=false;return true
