extends RefCounted
class_name CropEdgePlacementS10
## Native geometry candidate. Source anchors fixed; complete original rooted
## source plants derive rigid edge clusters. No biological area/stock authority.
const BASE="res://assets/rooted-edge/"
const PHASE_PATHS={"corn-row":"corn-row-rooted-edge.glb","dry-corn-row":"dry-corn-row-rooted-edge.glb","young-corn-row":"young-corn-row-rooted-edge.glb"}
static func planar(a:AABB)->Rect2:return Rect2(a.position.x,a.position.z,a.size.x,a.size.z)
static func mesh_bounds(root:Node3D,relative:Node3D=null)->AABB:
 var first:=true;var out:=AABB()
 var nodes:Array[Node]=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:nodes.push_front(root)
 for n:MeshInstance3D in nodes:
  var t:=n.global_transform
  if is_instance_valid(relative):t=relative.global_transform.affine_inverse()*t
  var q:=t*n.mesh.get_aabb();out=q if first else out.merge(q);first=false
 return out
static func mesh_tris(root:Node3D)->int:
 var total:int=0;var ns:Array[Node]=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:ns.push_front(root)
 for n:MeshInstance3D in ns:
  for i in range(n.mesh.get_surface_count()):
   var a:Array=n.mesh.surface_get_arrays(i)
   var length:int=a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and a[Mesh.ARRAY_INDEX].size()>0 else a[Mesh.ARRAY_VERTEX].size()
   total+=length/3
 return total
static func make_maize(parent:Node3D,kind:String,part:int,source_anchor:Vector3,yaw:float)->Node3D:
 if not PHASE_PATHS.has(kind) or part not in [0,1]:return null
 var pack=load(BASE+PHASE_PATHS[kind]) as PackedScene
 if pack==null:return null
 var root:=pack.instantiate() as Node3D;parent.add_child(root)
 var kept:Node3D
 for j in range(2):
  var node:Node3D=root.find_child("edge_cluster_"+str(j),true,false)
  if not is_instance_valid(node):root.free();return null
  if j==part:kept=node
  else:node.free()
 kept.position=Vector3.ZERO
 root.global_position=source_anchor;root.rotation.y=yaw
 return root
static func make_forage(parent:Node3D,source_anchor:Vector3,yaw:float)->Node3D:
 var pack=load(BASE+"meadow-grass-rooted-edge.glb") as PackedScene
 if pack==null:return null
 var root:=pack.instantiate() as Node3D;parent.add_child(root)
 root.global_position=source_anchor;root.rotation.y=yaw
 return root
