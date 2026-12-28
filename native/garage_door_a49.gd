extends EstateInteractable
class_name GarageDoorA49
var width:float=3.38
var height:float=2.60
var opened:bool=false
var moving:bool=false
var fraction:float=0.
var leaf:AnimatableBody3D
var shape:CollisionShape3D
var slats:Array[MeshInstance3D]=[]
var motor:AudioStreamPlayer3D
var metal:StandardMaterial3D
func _ready()->void:
 metal=StandardMaterial3D.new();metal.albedo_color=Color("#3a4744");metal.roughness=.52;metal.metallic=.48
 leaf=AnimatableBody3D.new();leaf.sync_to_physics=false;leaf.collision_layer=1;leaf.collision_mask=0;leaf.add_to_group("estate_interactable");add_child(leaf)
 shape=CollisionShape3D.new();shape.shape=BoxShape3D.new();leaf.add_child(shape)
 for i in range(20):
  var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=Vector3(width-.04,height/20.-.002,.048);b.material=metal;n.mesh=b;leaf.add_child(n);slats.append(n)
 var control:=StaticBody3D.new();control.position=Vector3(width*.5+.075,1.1,.14);control.collision_layer=1;control.collision_mask=0;control.add_to_group("estate_interactable");add_child(control)
 var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(.12,.22,.09);cs.shape=sh;control.add_child(cs)
 var panel:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=sh.size;box.material=metal;panel.mesh=box;control.add_child(panel)
 motor=AudioStreamPlayer3D.new();motor.unit_size=1.9;motor.max_distance=20.;motor.volume_db=-14;motor.position=Vector3(0,height,0);add_child(motor);apply_pose()
func prompt()->String:return "Garage door moving" if moving else ("Close garage door" if opened else "Open garage door")
func clear(p:Vector3)->bool:
 var a:=to_local(p);return absf(a.x)>width*.5+.34 or absf(a.z)>.56 or a.y>height
func toggle(p:Vector3)->bool:
 if moving or (opened and not clear(p)):return false
 opened=not opened;moving=true
 var path:="res://assets/generated/workshop-a17/audio/rollup-"+("open" if opened else "close")+".wav"
 if ResourceLoader.exists(path):motor.stream=load(path);motor.play()
 return true
func apply_pose()->void:
 var low:float=height*fraction;var remaining:float=height-low
 for i in range(slats.size()):
  var center:float=low+(i+.5)*height/20.;slats[i].position.y=center;slats[i].visible=center<=height
 var b:=shape.shape as BoxShape3D;b.size=Vector3(width-.04,maxf(.015,remaining),.075);shape.position.y=low+remaining*.5;shape.set_deferred("disabled",remaining<.02)
func _physics_process(dt:float)->void:
 if not moving:return
 if not opened:
  for a in get_tree().get_nodes_in_group("estate_player")+get_tree().get_nodes_in_group("estate_vehicle"):
   if not clear(a.global_position):motor.stream_paused=true;return
 motor.stream_paused=false;fraction=move_toward(fraction,1. if opened else 0.,dt/4.3);apply_pose()
 if is_equal_approx(fraction,1. if opened else 0.):moving=false;motor.stop()
func state()->Dictionary:return {"version":1,"open":opened}
func restore(d:Dictionary)->bool:
 if d.get("version")!=1 or typeof(d.get("open"))!=TYPE_BOOL:return false
 opened=d.open;fraction=1. if opened else 0.;moving=false;motor.stop();apply_pose();return true
