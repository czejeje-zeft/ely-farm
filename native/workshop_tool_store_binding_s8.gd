extends "res://tool_store_port_s8.gd"
class_name WorkshopToolStoreBindingS8
## Source-bound adapter for WorkshopA17Builder's actual HAND TOOLS pegboard.
## Existing static body and its BoxShape3D are retained without changing
## world transform, collision layers, dimensions, or visible geometry.
const CENTER:=Vector3(4.62,1.85,1.10)
const SIZE:=Vector3(.07,1.03,3.10)
var source_shape:CollisionShape3D
var proof:Dictionary={}
static func locate_source(workshop:Node3D,interior:Node3D)->CollisionShape3D:
 if not is_instance_valid(workshop) or not is_instance_valid(interior) or interior.get_parent()!=workshop:return null
 var matches:Array[CollisionShape3D]=[]
 for body in interior.get_children():
  if not body is StaticBody3D or body.collision_layer!=1 or body.collision_mask!=0 or body.is_in_group("estate_interactable"):continue
  for child in body.get_children():
   if not child is CollisionShape3D or child.disabled or not child.shape is BoxShape3D:continue
   if child.shape.size.distance_to(SIZE)<.00001 and workshop.to_local(child.global_position).distance_to(CENTER)<.00001:
    matches.append(child)
 return matches[0] if matches.size()==1 else null
func install_source(workshop:Node3D,interior:Node3D,c:Custody,p:Node3D,e:Node3D,allowed:Callable)->bool:
 var found:=locate_source(workshop,interior)
 if found==null or not is_instance_valid(c) or not is_instance_valid(p) or not is_instance_valid(e) or not allowed.is_valid():return false
 var body:=found.get_parent() as StaticBody3D
 var body_transform:=body.global_transform;var shape_transform:=found.global_transform
 # Name and ownership are distinct; the exact existing body is reparented.
 name="PurchasedToolStoreS8";interior.add_child(self);global_position=found.global_position
 body.reparent(self,true)
 if not bind(c,p,e,body,allowed) or not body.global_transform.is_equal_approx(body_transform) or not found.global_transform.is_equal_approx(shape_transform):
  body.reparent(interior,true);queue_free();return false
 source_shape=found
 proof={"source":"WorkshopA17Builder.build/HAND TOOLS pegboard","source_center_local":[CENTER.x,CENTER.y,CENTER.z],"source_size_m":[SIZE.x,SIZE.y,SIZE.z],"body_instance_id":body.get_instance_id(),"same_body_transform":body.global_transform.is_equal_approx(body_transform),"same_shape_transform":found.global_transform.is_equal_approx(shape_transform),"unchanged_collision_layer":body.collision_layer,"source_world_position":[global_position.x,global_position.y,global_position.z]}
 return true
func actual_reach()->bool:
 if not is_instance_valid(actor) or not is_instance_valid(source_shape) or not is_instance_valid(eye) or not guard.is_valid() or not guard.call():return false
 var target:=source_shape.global_position
 if actor.global_position.distance_to(Vector3(target.x,actor.global_position.y,target.z))>2.2:return false
 var excludes:Array[RID]=[]
 if actor is CollisionObject3D:excludes.append(actor.get_rid())
 var q:=PhysicsRayQueryParameters3D.create(eye.global_position,target,1,excludes)
 q.collide_with_areas=false
 var hit:=actor.get_world_3d().direct_space_state.intersect_ray(q)
 return not hit.is_empty() and hit.collider==source_body and eye.global_position.distance_to(hit.position)<=2.35
