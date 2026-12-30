extends "res://kitchen_finish_s31.gd"
## Scoped visual source replacement, existing station supports/colliders unchanged.
var omit:Array=[]
var sink_nodes:Array=[]
var metal_materials:Dictionary={}
var asset_root:Node3D
const ASSET="res://s32-sink-mixer.glb"
func select(h:Node3D)->bool:
 if not super.select(h):return false
 var old:Node3D=h.interior.get_node_or_null("kitchen-sink") as Node3D
 if not old or not old.find_children("*","CollisionObject3D",true,false).is_empty():return reject("original visual sink must not own physical support")
 for m:MeshInstance3D in old.find_children("*","MeshInstance3D",true,false):
  if not m.mesh or m.is_visible_in_tree():return reject("original exact hidden source sink")
  omit.append(m)
 if omit.size()<12 or omit.size()>25:return reject("unexpected original visual sink mesh count "+str(omit.size()))
 if FileAccess.get_sha256(ASSET)!="28f5015fe6272d131953adcb0ad4e7b4d5b07932f8b165b7a48f660da9eff453":return reject("exact S32 original GLB")
 var scene:=load(ASSET) as PackedScene
 if not scene:return reject("actual authored source GLB import")
 asset_root=scene.instantiate() as Node3D
 if not asset_root:return reject("actual S32 scene")
 asset_root.name="S32 exact original kitchen sink mixer";h.interior.add_child(asset_root)
 # Source aperture top from exact canonical worktop .015+.89+.0225.
 asset_root.position=h.at(7.4,10.58,h.floor_y+.015+.89+.0225)
 var count:int=0;var lo:=Vector3.INF;var hi:=-Vector3.INF
 for m:MeshInstance3D in asset_root.find_children("*","MeshInstance3D",true,false):
  if not m.mesh or not m.is_visible_in_tree():return reject("new imported source visual node")
  var xf:=asset_root.global_transform.affine_inverse()*m.global_transform;var a:AABB=xf*m.mesh.get_aabb();lo=lo.min(a.position);hi=hi.max(a.end);sink_nodes.append(m);added.append(m)
  for i in range(m.mesh.get_surface_count()):
   var mat:=m.get_active_material(i) as StandardMaterial3D
   if not mat:return reject("new exact standard glTF PBR")
   if mat.metallic>.8:metal_materials[mat.get_instance_id()]=mat
   var arr:=m.mesh.surface_get_arrays(i);count+=(arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null and arr[Mesh.ARRAY_INDEX].size()>0 else arr[Mesh.ARRAY_VERTEX].size())/3
 if count!=22084 or sink_nodes.size()!=16 or metal_materials.size()!=3 or lo.distance_to(Vector3(-.28221,-.177,-.34321))>.001 or hi.distance_to(Vector3(.23221,.320998,.34321))>.001 or absf(asset_root.position.y-1.0475)>.001:return reject("source geometry metric "+str([count,lo,hi,sink_nodes.size(),metal_materials.size()]))
 if not asset_root.find_children("*","CollisionObject3D",true,false).is_empty():return reject("source asset contains collision")
 proof["s32"]={"source_sha":FileAccess.get_sha256(ASSET),"old_hidden_source_meshes":omit.size(),"new_visual_meshes":sink_nodes.size(),"triangles":count,"bounds":[str(lo),str(hi)],"mount_world_y":asset_root.position.y,"case_clearance_m":.0055,"source_aperture":[.42,.65],"actual_new_collision_count":0,"source_anchors_unchanged":true}
 return true
func restore()->bool:
 if not super.restore():return false
 if not is_instance_valid(asset_root):return reject("source asset parent lost")
 asset_root.get_parent().remove_child(asset_root);asset_root.free()
 return true
