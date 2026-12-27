extends EstateInteractable
class_name EstatePickup
var inventory:EstateInventory
var item_id:String
var item_kind:String
var mesh_model:Node3D
var collider_shape:CollisionShape3D
var bounds:AABB

func setup(inv:EstateInventory,id:String,kind:String,pos:Vector3)->void:
	inventory=inv;item_id=id;item_kind=kind
	assert(inventory.register_item(id,kind,pos))
	position=pos

func _ready()->void:
	assert(inventory!=null)
	var asset:=load("res://assets/generated/tools-a13/"+item_kind+"-mid.glb") as PackedScene
	assert(asset!=null,"licensed tool specimen missing")
	mesh_model=asset.instantiate() as Node3D;add_child(mesh_model)
	var first:bool=true
	var inv_transform:=global_transform.affine_inverse()
	for child in mesh_model.find_children("*","MeshInstance3D",true,false):
		var mi:=child as MeshInstance3D
		var aabb:AABB=(inv_transform*mi.global_transform)*mi.get_aabb()
		bounds=aabb if first else bounds.merge(aabb);first=false
	if mesh_model is MeshInstance3D:
		var mi:=mesh_model as MeshInstance3D
		bounds=mi.get_aabb();first=false
	assert(not first)
	mesh_model.position.y=-bounds.position.y
	var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
	collider_shape=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(maxf(.09,bounds.size.x),maxf(.10,bounds.size.y),maxf(.09,bounds.size.z))
	collider_shape.shape=box
	collider_shape.position=Vector3(bounds.get_center().x,bounds.size.y*.5,bounds.get_center().z)
	body.add_child(collider_shape)
	inventory.changed.connect(sync_world)
	sync_world()

func prompt()->String:
	return "Pick up "+item_kind.replace("_"," ").replace(" 01","") if inventory.items[item_id]["location"]=="world" else ""

func interaction_animation()->String:
	return "Pickup"

func toggle(actor_world:Vector3)->bool:
	last_message=""
	var result:=inventory.pickup(item_id,actor_world)
	if not result:last_message=inventory.last_error
	return result

func sync_world()->void:
	var available:bool=inventory.items[item_id]["location"]=="world"
	mesh_model.visible=available
	collider_shape.set_deferred("disabled",not available)
	if available:global_position=inventory.world_position(item_id)

func interaction_audio()->String:
	return "metal"
