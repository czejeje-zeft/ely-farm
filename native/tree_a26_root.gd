extends RefCounted
class_name TreeA26Root
# The root anchor is measured from the actual trunk vertices, not the canopy AABB.
static func measure(root:Node3D,space:Node3D)->Dictionary:
 var first:=true;var bb:=AABB();var trunks:=PackedVector3Array()
 var inv:=space.global_transform.affine_inverse()
 for o in root.find_children("*","MeshInstance3D",true,false):
  var mi:=o as MeshInstance3D;var xf:Transform3D=inv*mi.global_transform;var a:AABB=xf*mi.get_aabb();bb=a if first else bb.merge(a);first=false
  for i in range(mi.mesh.get_surface_count()):
   var mat:Material=mi.mesh.surface_get_material(i);var name:String=mat.resource_name.to_lower() if mat!=null else ""
   if name.contains("leav") or name.contains("branch"):continue
   var ar:=mi.mesh.surface_get_arrays(i);var vertices:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
   for v in vertices:trunks.append(xf*v)
 assert(not first and not trunks.is_empty(),"No source trunk vertices")
 var ymin:float=INF;var ymax:float=-INF
 for v in trunks:ymin=minf(ymin,v.y);ymax=maxf(ymax,v.y)
 var xs:Array[float]=[];var zs:Array[float]=[];var points:Array[Vector3]=[]
 # Use a low trunk slice and a robust coordinate median, not the extreme roots.
 var cutoff:float=ymin+maxf(.08,(ymax-ymin)*.10)
 for v in trunks:
  if v.y<=cutoff:xs.append(v.x);zs.append(v.z);points.append(v)
 assert(not xs.is_empty());xs.sort();zs.sort()
 var anchor:=Vector3(xs[xs.size()/2],bb.position.y,zs[zs.size()/2]);var radii:Array[float]=[]
 for v in points:radii.append(Vector2(v.x-anchor.x,v.z-anchor.z).length())
 radii.sort()
 return {"anchor":anchor,"bounds":bb,"trunk_sample_vertices":points.size(),"root_radius_p90_m":radii[int(radii.size()*.90)],"canopy_center_offset":bb.get_center()-anchor}

static func cached_measure(id:String)->Dictionary:
 var path:="res://assets/generated/tree-a26/root-metrics-native.json"
 if not FileAccess.file_exists(path):return {}
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path));if not data.trees.has(id):return {}
 var m:Dictionary=data.trees[id];var a:Array=m.anchor;var b:Array=m.bounds_position;var sz:Array=m.bounds_size;var c:Array=m.canopy_center_offset
 return {"anchor":Vector3(a[0],a[1],a[2]),"bounds":AABB(Vector3(b[0],b[1],b[2]),Vector3(sz[0],sz[1],sz[2])),"root_radius_p90_m":float(m.root_radius_p90_m),"trunk_sample_vertices":int(m.trunk_sample_vertices),"canopy_center_offset":Vector3(c[0],c[1],c[2])}
