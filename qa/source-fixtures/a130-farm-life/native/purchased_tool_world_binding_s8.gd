extends Node
class_name PurchasedToolWorldBindingS8
## Physical source projection for dynamic UIDs only. Existing static world
## tool nodes are untouched. Actual mesh/physics stay in EstatePickup.
const Custody=preload("res://tool_custody_s8.gd")
const Pickup=preload("res://purchased_tool_pickup_s8.gd")
var custody:Custody
var owner_root:Node3D
var pickups:Dictionary={}
func install(c:Custody,root:Node3D)->bool:
 if not is_instance_valid(c) or not is_instance_valid(root) or not c.valid():return false
 for kind in Custody.KINDS.values():
  var path:String="res://assets/generated/tools-a13/"+str(kind)+"-mid.glb"
  if not ResourceLoader.exists(path,"PackedScene"):return false
 custody=c;owner_root=root;custody.inventory.changed.connect(sync);sync();return true
func sync()->void:
 if not is_instance_valid(custody):return
 for uid in pickups.keys():
  if not custody.inventory.items.has(uid):
   var node:Node3D=pickups[uid];pickups.erase(uid);node.queue_free()
 for uid in custody.records:
  if not custody.inventory.items.has(uid) or pickups.has(uid):continue
  var n:=Pickup.new();n.name="PurchasedTool_"+str(uid).sha256_text().substr(0,18);var item:Dictionary=custody.inventory.items[uid]
  assert(n.setup_existing(custody.inventory,uid,item.kind,owner_root.to_local(custody.inventory.world_position(uid))));owner_root.add_child(n);pickups[uid]=n
