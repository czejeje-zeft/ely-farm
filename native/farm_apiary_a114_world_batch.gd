extends FarmApiaryA114
class_name FarmApiaryA114WorldBatch
## Exact source triangle expansion, preserves original source normals/UV and
## transformed tangent. No SurfaceTool.append_from mixed-index ambiguity.
var batches:Array[MultiMeshInstance3D]=[]
var mesh_budget:Dictionary={}
func template_mesh(species:String)->ArrayMesh:
 var dummy:=Node3D.new()
 if species=="Apis cerana":apis(dummy)
 else:kelulut(dummy)
 var by_material:Dictionary={}
 var input_surfaces:int=0
 var input_triangles:int=0
 for child in dummy.get_children():
  if not child is MeshInstance3D:continue
  var n:=child as MeshInstance3D
  for i in range(n.mesh.get_surface_count()):
   var m:Material=n.material_override if n.material_override!=null else n.mesh.surface_get_material(i)
   if not by_material.has(m):
    by_material[m]={"vertices":PackedVector3Array(),"normals":PackedVector3Array(),"uv":PackedVector2Array(),"tangents":PackedFloat32Array(),"tangent_complete":true}
   var group:Dictionary=by_material[m]
   var a:=n.mesh.surface_get_arrays(i)
   var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var ns:PackedVector3Array=a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
   var uvs:PackedVector2Array=a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
   var ts:PackedFloat32Array=a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
   var count:int=ids.size() if not ids.is_empty() else vs.size()
   assert(count%3==0 and ns.size()==vs.size() and uvs.size()==vs.size())
   var normal_basis:=n.transform.basis.inverse().transposed()
   var gv:PackedVector3Array=group.vertices
   var gn:PackedVector3Array=group.normals
   var gu:PackedVector2Array=group.uv
   var gt:PackedFloat32Array=group.tangents
   for j in range(count):
    var k:int=ids[j] if not ids.is_empty() else j
    gv.append(n.transform*vs[k]);gn.append((normal_basis*ns[k]).normalized());gu.append(uvs[k])
    if ts.size()==vs.size()*4:
     var tangent:Vector3=(n.transform.basis*Vector3(ts[k*4],ts[k*4+1],ts[k*4+2])).normalized()
     gt.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,ts[k*4+3]]))
    else:group.tangent_complete=false
   group.vertices=gv;group.normals=gn;group.uv=gu;group.tangents=gt
   by_material[m]=group
   input_surfaces+=1;input_triangles+=int(float(count)/3.)
 var out:=ArrayMesh.new();var final_triangles:int=0
 for material in by_material:
  var group:Dictionary=by_material[material]
  var arr:Array=[];arr.resize(Mesh.ARRAY_MAX)
  arr[Mesh.ARRAY_VERTEX]=group.vertices;arr[Mesh.ARRAY_NORMAL]=group.normals;arr[Mesh.ARRAY_TEX_UV]=group.uv
  if group.tangent_complete:arr[Mesh.ARRAY_TANGENT]=group.tangents
  out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);out.surface_set_material(out.get_surface_count()-1,material)
  final_triangles+=int(float(group.vertices.size())/3.)
 assert(final_triangles==input_triangles,"Source triangle parity failed %d / %d"%[input_triangles,final_triangles])
 mesh_budget[species]={"input_surfaces":input_surfaces,"batched_surfaces":out.get_surface_count(),"triangles_exact":final_triangles}
 dummy.free();return out
func build(sites:Array)->void:
 prepare()
 var groups:Dictionary={"Apis cerana":[],"Kelulut Heterotrigona itama":[]}
 for p in sites:
  var species:String=p.species;assert(groups.has(species))
  var root:=Node3D.new();root.name="ApisCeranaEmptyHive" if species=="Apis cerana" else "KelulutEmptyLogHive"
  root.position=Vector3(float(p.x)-200.,.04,float(p.y)-125.)
  root.rotation.y=-PI*.5 if species=="Apis cerana" else PI
  add_child(root);groups[species].append(root.transform)
  placements.append({"species":species,"x":p.x,"z":p.y,"empty_hive":true})
 for species in groups:
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=template_mesh(species);mm.instance_count=groups[species].size()
  for i in range(mm.instance_count):mm.set_instance_transform(i,groups[species][i]);assert(mm.get_instance_transform(i).origin.distance_to(groups[species][i].origin)<.00001)
  var node:=MultiMeshInstance3D.new();node.multimesh=mm;add_child(node);batches.append(node)
 assert(placements.size()==18 and batches.size()==2)
