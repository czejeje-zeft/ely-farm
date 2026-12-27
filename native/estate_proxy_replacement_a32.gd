extends RefCounted
class_name EstateProxyReplacementA32
# Filters the previous imported, GPU-instanced and merged proxy mesh by
# canonical WORLD coordinates instead of accidentally replacing whole blocks.
# The original model/instance JSON is untouched; visual QA must inspect seams.
var rect:Rect2
var cleared_instances:int=0
var retained_instances:int=0
var cleared_triangles:int=0
var retained_triangles:int=0
var affected_nodes:int=0
var min_height:float=.08
var max_height:float=INF
func _init(r:Rect2)->void:rect=r
func in_region(p:Vector3)->bool:return rect.has_point(Vector2(p.x+200.,p.z+125.))
func in_footprint(box:AABB)->bool:
 var c:=box.get_center();return in_region(c) and box.size.x<rect.size.x+2. and box.size.z<rect.size.y+2.
func apply(root:Node3D,source_groups:Dictionary)->void:
 for n in root.find_children("*","MultiMeshInstance3D",true,false):
  if not n.visible:continue
  var multi:MultiMesh=n.multimesh;var old_mesh:Mesh=multi.mesh;var bound:=old_mesh.get_aabb()
  var retained:Array[Transform3D]=[]
  var source_key:String=str(n.name).trim_suffix("_instances")
  assert(source_groups.has(source_key))
  var records:Array=n.get_meta("retained_source_records",source_groups[source_key]);assert(records.size()==multi.instance_count)
  var retained_records:Array=[]
  # Headless dummy rendering returns identity for get_instance_transform().
  # Reconstruct from the exact source JSON contract used by EstateGeometry.
  for record in records:
   var q:=Quaternion(record[1][0],record[1][1],record[1][2],record[1][3])
   var basis:=Basis(q.normalized()).scaled_local(Vector3(record[2][0],record[2][1],record[2][2]))
   var t:=Transform3D(basis,Vector3(record[0][0],record[0][1],record[0][2]))
   var b:AABB=n.global_transform*t*bound
   if b.end.y>min_height and b.end.y<=max_height and in_footprint(b):cleared_instances+=1
   else:retained.append(t);retained_records.append(record);retained_instances+=1
  if retained.size()==multi.instance_count:continue
  affected_nodes+=1
  if retained.is_empty():n.hide();continue
  var repl:=MultiMesh.new();repl.transform_format=MultiMesh.TRANSFORM_3D;repl.mesh=old_mesh;repl.instance_count=retained.size()
  for i in range(retained.size()):repl.set_instance_transform(i,retained[i])
  n.multimesh=repl;n.set_meta("retained_source_records",retained_records)
 for n in root.find_children("*","MeshInstance3D",true,false):
  # The hidden GPU prototype source is not actual world geometry.
  if not n.visible or not n.mesh is ArrayMesh:continue
  var old:=n.mesh as ArrayMesh
  var world_bounds:AABB=n.global_transform*old.get_aabb()
  var bounds2:=Rect2(world_bounds.position.x+200.,world_bounds.position.z+125.,world_bounds.size.x,world_bounds.size.z)
  if not rect.intersects(bounds2):continue
  var rebuilt:=ArrayMesh.new();var removed_local:int=0
  for i in range(old.get_surface_count()):
   var arrays:=old.surface_get_arrays(i);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   if indices.is_empty():
    indices.resize(vertices.size());for j in range(vertices.size()):indices[j]=j
   var dest:=PackedInt32Array()
   for j in range(0,indices.size(),3):
    var a:Vector3=n.global_transform*vertices[indices[j]];var b:Vector3=n.global_transform*vertices[indices[j+1]];var c:Vector3=n.global_transform*vertices[indices[j+2]]
    var center:Vector3=(a+b+c)/3.;var high:float=maxf(a.y,maxf(b.y,c.y))
    # Preserve the broad terrain/base patch, only replace old structure,
    # furniture, plants, glazed surfaces and local object geometry.
    if high>min_height and high<=max_height and in_region(center):removed_local+=1;cleared_triangles+=1
    else:dest.append(indices[j]);dest.append(indices[j+1]);dest.append(indices[j+2]);retained_triangles+=1
   if dest.is_empty():continue
   arrays[Mesh.ARRAY_INDEX]=dest
   rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   rebuilt.surface_set_material(rebuilt.get_surface_count()-1,old.surface_get_material(i))
  if removed_local>0:
   affected_nodes+=1
   if rebuilt.get_surface_count()>0:n.mesh=rebuilt
   else:n.hide()
func audit()->Dictionary:
 return {"rect":[rect.position.x,rect.position.y,rect.size.x,rect.size.y],"removed_instances":cleared_instances,"retained_instances":retained_instances,"removed_triangles":cleared_triangles,"retained_triangles":retained_triangles,"affected_nodes":affected_nodes}
