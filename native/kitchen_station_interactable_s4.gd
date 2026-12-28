extends EstateInteractable
## Thin actual raycast target aligned to an existing appliance/handle/worktop.
## No replacement of existing house furniture or collision geometry.
var station_id:String=""
var title:String=""
var activate:Callable
var target_body:StaticBody3D
func configure(id:String,caption:String,size:Vector3,callback:Callable)->void:
 station_id=id;title=caption;activate=callback
 target_body=StaticBody3D.new();target_body.collision_layer=1;target_body.collision_mask=0;target_body.add_to_group("estate_interactable");add_child(target_body)
 var n:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;n.shape=shape;target_body.add_child(n)
func prompt()->String:return "Use "+title
func interaction_audio()->String:return ""
func toggle(actor_world:Vector3)->bool:
 if not activate.is_valid():last_message="Station unavailable";return false
 if actor_world.distance_to(global_position)>4.0:last_message="Move closer";return false
 activate.call(station_id);return true
