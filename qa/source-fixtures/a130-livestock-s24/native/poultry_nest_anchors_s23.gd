extends RefCounted
class_name PoultryNestAnchorsS23
## R5 PenA46Builder source geometry verification, not a new shelter or prop.
## Exact A46 shelter rectangles: x,z,w,d, canonical pen key.
const SHELTERS:Dictionary={
 "hen":[267.,137.,10.,6.,"ayam"],
 "turkey":[242.,190.,5.,3.,"kalkun"],
 "duck":[287.,192.,8.,6.,"itik"],
 "goose":[327.,192.,6.,5.,"angsa"]
}
static func has_box(pen:Node3D,center:Vector3,size:Vector3)->bool:
 for node in pen.get_children():
  if not node is MultiMeshInstance3D or node.multimesh==null or not node.multimesh.mesh is BoxMesh:continue
  if node.multimesh.mesh.size.distance_to(Vector3.ONE)>.0001:continue
  for i in range(node.multimesh.instance_count):
   var t:Transform3D=node.transform*node.multimesh.get_instance_transform(i)
   if t.origin.distance_to(center)<.0001 and t.basis.get_scale().distance_to(size)<.0001:return true
 return false
static func verified(pen:Node3D,species:String,shelter_center:Vector3)->Dictionary:
 if not is_instance_valid(pen) or not SHELTERS.has(species):return {}
 var spec:Array=SHELTERS[species];var w:float=float(spec[2]);var d:float=float(spec[3])
 var floor:float=shelter_center.y+.11;var back:float=shelter_center.z-d*.5+.06;var n:=maxi(2,floori(w/.7));var j:=floori(float(n)/2.)
 var x:float=shelter_center.x-w*.5+.40+float(j)*.64
 var lower:=Vector3(x,floor+.43,back+.40)
 var side:=Vector3(x-.28,floor+.61,back+.40)
 var upper:=Vector3(x,floor+.82,back+.40)
 # Authoritative geometry receipt is captured from the actual three box()
 # submissions; no separately reconstructed nest or collision. A real renderer
 # must also return those exact MultiMesh transforms. Dummy headless cannot.
 if not pen is PenA46Builder:return {}
 var receipt:Dictionary=(pen as PenA46Builder).nest_source_receipts.get(str(spec[4]),{})
 var boards:Array=receipt.get(j,[])
 if boards.size()!=3:return {}
 var points:Array=[lower,side,upper];var sizes:Array=[Vector3(.58,.07,.63),Vector3(.055,.40,.63),Vector3(.58,.07,.63)]
 for i in range(3):
  var t:Transform3D=boards[i]
  if t.origin.distance_to(points[i])>=.0001 or t.basis.get_scale().distance_to(sizes[i])>=.0001:return {}
 var rendered:bool=DisplayServer.get_name()!="headless"
 if rendered and (not has_box(pen,lower,sizes[0]) or not has_box(pen,side,sizes[1]) or not has_box(pen,upper,sizes[2])):return {}
 return {"species":species,"rendered_multimesh_verified":rendered,"source_nest_index":j,"source_nest_count":n,"target_local":Vector3(x,floor+.61,back+.40+.315+.065),"source_face_local_z":back+.40+.315,"source_box_count":3,"target_size":Vector3(.28,.18,.05)}
