extends EstateInteractable
class_name TractorA18Mount
var vehicle:Node3D
var body:AnimatableBody3D
func _ready()->void:
 body=AnimatableBody3D.new();body.sync_to_physics=false;body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.34,1.34,.54);shape.shape=box;shape.position.y=1.0;body.add_child(shape)
func prompt()->String:return "Enter tractor" if not vehicle.has_driver() else "Occupied"
func interaction_audio()->String:return "metal"
func toggle(actor_world:Vector3)->bool:
 for p in get_tree().get_nodes_in_group("estate_player"):
  if p is EstatePlayer and p.global_position.distance_to(actor_world)<.12 and p.global_position.distance_to(global_position)<2.2:
   if vehicle.mount(p):return true
 last_message="Cannot enter tractor";return false
