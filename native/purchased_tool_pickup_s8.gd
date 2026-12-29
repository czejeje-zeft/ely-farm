extends EstatePickup
class_name PurchasedToolPickupS8
## Same actual GLB/physics/pickup contract as original tools, but record was
## already authorized by the canonical custody transaction. Never register
## a second world-owned UID or leave a collider behind on storage return.
func setup_existing(inv:EstateInventory,id:String,kind:String,pos:Vector3)->bool:
 if not inv.items.has(id) or inv.items[id].kind!=kind or not id.begins_with("purchased-tool:"):return false
 inventory=inv;item_id=id;item_kind=kind;position=pos;return true
func prompt()->String:
 if not inventory.items.has(item_id):return ""
 return super.prompt()
func toggle(actor_world:Vector3)->bool:
 if not inventory.items.has(item_id):last_message="Tool returned to storage";return false
 return super.toggle(actor_world)
func sync_world()->void:
 if not inventory.items.has(item_id):
  if is_instance_valid(mesh_model):mesh_model.hide()
  if is_instance_valid(collider_shape):collider_shape.set_deferred("disabled",true)
  return
 super.sync_world()
