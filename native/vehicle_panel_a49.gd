extends EstateInteractable
class_name VehiclePanelA49
var panel:MeshInstance3D
var base:Quaternion
var axis:Vector3
var degrees:float
var opened:bool=false
var moving:bool=false
var target:Quaternion
var collider:AnimatableBody3D
var center:Vector3
var id:String
func configure(source:MeshInstance3D,definition:Dictionary,which:String)->void:
 panel=source;id=which;base=source.quaternion;axis=Vector3(definition.axis[0],definition.axis[1],definition.axis[2]).normalized();degrees=float(definition.deg);target=base
func _ready()->void:
 var b:=panel.mesh.get_aabb();center=b.get_center();collider=AnimatableBody3D.new();collider.sync_to_physics=false;collider.collision_layer=1;collider.collision_mask=0;collider.add_to_group("estate_interactable");add_child(collider)
 var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(maxf(.08,b.size.x),maxf(.08,b.size.y),maxf(.08,b.size.z));c.shape=sh;c.position=center;collider.add_child(c)
func focus_world()->Vector3:return to_global(center)
func prompt()->String:return "Wait for panel" if moving else (("Close " if opened else "Open ")+id.replace("_"," ").to_lower())
func interaction_audio()->String:return "metal"
func toggle(actor_world:Vector3)->bool:
 if moving or actor_world.distance_to(panel.global_position)<.38:return false
 opened=not opened;target=base*Quaternion(axis,deg_to_rad(degrees)) if opened else base;moving=true;return true
func _physics_process(dt:float)->void:
 if not moving:return
 panel.quaternion=panel.quaternion.slerp(target,minf(1.,dt*6.))
 if panel.quaternion.angle_to(target)<.014:panel.quaternion=target;moving=false
func state()->Dictionary:return {"version":1,"open":opened}
func restore(d:Dictionary)->bool:
 if d.get("version")!=1 or typeof(d.get("open"))!=TYPE_BOOL:return false
 opened=d.open;target=base*Quaternion(axis,deg_to_rad(degrees)) if opened else base;panel.quaternion=target;moving=false;return true
