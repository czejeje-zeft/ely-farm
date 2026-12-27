extends EstateInteractable
class_name GreenhouseA16Harvest
## One independently owned harvestable crop. Basket state cannot duplicate yield.
var harvested:bool=false
var basket_count:int=0
var visual:Node3D
var shape:CollisionShape3D
var with_visual:bool=false
func _ready()->void:
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 shape=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=Vector3(.34,.24,.34);shape.shape=s;shape.position.y=.12;body.add_child(shape)
 if with_visual:
  var asset:=load("res://assets/generated/crop-a16/lettuce-alpha-1-near.glb") as PackedScene
  if asset!=null:visual=asset.instantiate() as Node3D;add_child(visual)
func prompt()->String:return "Harvest lettuce" if not harvested else "Harvested"
func interaction_animation()->String:return "Pickup"
func interaction_audio()->String:return "grass"
func toggle(actor_world:Vector3)->bool:
 if harvested:last_message="Already harvested";return false
 if actor_world.distance_to(global_position)>2.2:last_message="Too far";return false
 harvested=true;basket_count=1;apply_state();return true
func apply_state()->void:
 shape.set_deferred("disabled",harvested)
 if is_instance_valid(visual):visual.visible=not harvested
func state()->Dictionary:return {"version":1,"harvested":harvested,"basket_lettuce":basket_count}
func restore(data:Dictionary)->bool:
 if data.get("version")!=1 or typeof(data.get("harvested"))!=TYPE_BOOL:return false
 if data.get("basket_lettuce")!=(1 if data.harvested else 0):return false
 harvested=data.harvested;basket_count=1 if harvested else 0;apply_state();return true
