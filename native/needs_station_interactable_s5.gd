extends EstateInteractable
# Thin ray target attached to canonical source furniture; no collision edits.
var station_id:String=""
var caption:String=""
var activate:Callable
var target_body:StaticBody3D
func setup(id:String,title:String,size:Vector3,callback:Callable)->void:
 station_id=id;caption=title;activate=callback
 target_body=StaticBody3D.new();target_body.collision_layer=1;target_body.collision_mask=0;target_body.add_to_group("estate_interactable");add_child(target_body)
 var cs:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;cs.shape=shape;target_body.add_child(cs)
func prompt()->String:return "Use "+caption
func interaction_audio()->String:return ""
func toggle(actor_world:Vector3)->bool:
 if not activate.is_valid():last_message="Station unavailable";return false
 var result:bool=activate.call(station_id);if not result:last_message="Move closer / clear the way"
 return result
