extends EstateInteractable
class_name ToolStorePortS8
## Adapter for an actual physical store control. No second inventory owner.
## Future estate installs at a measured tool-store shelf with an existing
## source control collider; this fixture supplies its own small test control.
const Custody=preload("res://tool_custody_s8.gd")
var custody:Custody
var actor:Node3D
var eye:Node3D
var source_body:StaticBody3D
var guard:Callable
signal opened(port:Node)
func bind(c:Custody,p:Node3D,e:Node3D,body:StaticBody3D,allowed:Callable)->bool:
 if not is_instance_valid(c) or not is_instance_valid(p) or not is_instance_valid(e) or not is_instance_valid(body) or body.get_parent()!=self or not allowed.is_valid() or body.collision_layer&1==0:return false
 custody=c;actor=p;eye=e;source_body=body;guard=allowed;body.add_to_group("estate_interactable");return true
func actual_reach()->bool:
 if not is_instance_valid(actor) or not is_instance_valid(source_body) or not guard.is_valid() or not guard.call() or actor.global_position.distance_to(source_body.global_position)>2.2:return false
 var excludes:Array[RID]=[]
 if actor is CollisionObject3D:excludes.append(actor.get_rid())
 var query:=PhysicsRayQueryParameters3D.create(eye.global_position,source_body.global_position,1,excludes);query.collide_with_areas=false
 var hit:Dictionary=actor.get_world_3d().direct_space_state.intersect_ray(query)
 return not hit.is_empty() and hit.collider==source_body
func prompt()->String:return "Tool store • issue or return purchased tools"
func toggle(_who:Vector3)->bool:
 if not actual_reach():last_message="Reach actual tool-store control";return false
 opened.emit(self);return true
func issue_selected(uid:String,request:String)->Dictionary:
 return custody.issue(uid,request,actor.global_position,actual_reach())
func return_selected(uid:String,request:String)->Dictionary:
 return custody.return_tool(uid,request,actual_reach())
func rows()->Array[Dictionary]:
 var result:Array[Dictionary]=[];var ids:Array=custody.records.keys();ids.sort()
 for id in ids:
  var rec:Dictionary=custody.records[id];var carried:bool=rec.location=="issued" and custody.inventory.items.get(id,{}).get("location")=="inventory"
  result.append({"uid":id,"item":rec.shop_item,"kind":rec.kind,"location":custody.inventory.items.get(id,{}).get("location","storage"),"can_issue":rec.location=="storage" and custody.inventory.slots().size()<EstateInventory.CAPACITY,"can_return":carried})
 return result
