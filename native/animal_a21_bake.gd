extends RefCounted
class_name AnimalA21Bake
## Actual skin pose -> static mesh. Used only for distant animal animation batching.
static func make_pose(n:Node3D,clip:String,fraction:float)->ArrayMesh:
 var ap:AnimationPlayer=n.find_children("*","AnimationPlayer",true,false)[0]
 var sk:Skeleton3D=n.find_children("*","Skeleton3D",true,false)[0]
 var mi:MeshInstance3D=n.find_children("*","MeshInstance3D",true,false)[0]
 ap.play(clip);ap.speed_scale=0.;ap.seek(ap.get_animation(clip).length*fraction,true);ap.advance(0.);sk.force_update_all_bone_transforms()
 var skin:Skin=mi.skin;assert(skin!=null)
 var transforms:Array[Transform3D]=[]
 for i in range(skin.get_bind_count()):
  var bone:int=skin.get_bind_bone(i)
  if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
  assert(bone>=0);transforms.append(sk.get_bone_global_pose(bone)*skin.get_bind_pose(i))
 var result:=ArrayMesh.new()
 for i in range(mi.mesh.get_surface_count()):
  var arr:Array=mi.mesh.surface_get_arrays(i);var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL];var bones:PackedInt32Array=arr[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
  var tangents:PackedFloat32Array=arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
  var new_tangent:=PackedFloat32Array();new_tangent.resize(tangents.size())
  var nweights:int=bones.size()/vertices.size();assert(nweights in [4,8] and bones.size()==weights.size())
  var pp:=PackedVector3Array();pp.resize(vertices.size());var nn:=PackedVector3Array();nn.resize(normals.size())
  for j in range(vertices.size()):
   var v:=Vector3.ZERO;var norm:=Vector3.ZERO;var tangent:=Vector3.ZERO
   for k in range(nweights):
    var ii:int=j*nweights+k;var weight:float=weights[ii]
    if weight<=0.00001:continue
    var tr:Transform3D=transforms[bones[ii]];v+=(tr*vertices[j])*weight
    if j<normals.size():norm+=(tr.basis*normals[j])*weight
    if j*4+3<tangents.size():tangent+=(tr.basis*Vector3(tangents[j*4],tangents[j*4+1],tangents[j*4+2]))*weight
   pp[j]=v
   if j<normals.size():nn[j]=norm.normalized()
   if j*4+3<tangents.size():
    tangent=tangent.normalized();new_tangent[j*4]=tangent.x;new_tangent[j*4+1]=tangent.y;new_tangent[j*4+2]=tangent.z;new_tangent[j*4+3]=tangents[j*4+3]
  arr[Mesh.ARRAY_VERTEX]=pp;arr[Mesh.ARRAY_NORMAL]=nn;arr[Mesh.ARRAY_BONES]=null;arr[Mesh.ARRAY_WEIGHTS]=null
  arr[Mesh.ARRAY_TANGENT]=new_tangent if not new_tangent.is_empty() else null
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);result.surface_set_material(i,mi.mesh.surface_get_material(i))
 return result
