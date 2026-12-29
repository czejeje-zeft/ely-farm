extends RefCounted
## A111 R2: only verified original cab glass surfaces. Transmission metadata is preserved
## in source GLBs; Compatibility lacks transmission. Local alpha material is a fallback
## approximation, not physically exact refraction. Do not touch opaque lamps or mystery box.
static func cab_material(old:BaseMaterial3D)->StandardMaterial3D:
 var glass:=StandardMaterial3D.new()
 glass.resource_name="a111_cab_glass_compat_local"
 glass.albedo_color=Color(0.15,0.18,0.18,0.20)
 glass.roughness=0.065
 glass.metallic=0.0
 glass.metallic_specular=0.5
 glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glass.cull_mode=old.cull_mode
 glass.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
 glass.render_priority=1
 return glass

static func triangles(mesh:Mesh,s:int)->int:
 var a:Array=mesh.surface_get_arrays(s)
 var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
 var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 return int((idx.size() if not idx.is_empty() else verts.size())/3)

static func apply(model:Node3D,id:String)->Dictionary:
 if not model.is_inside_tree():return {"ok":false,"reason":"model must be in tree"}
 var direct_names:Array[String]=[]
 var direct_counts:Array[int]=[]
 match id:
  "combine-harvester":
   direct_names=["door_glass"]
   direct_counts=[2]
  "tractor":
   direct_names=["cab_glass"]
   direct_counts=[52]
  _: return {"ok":false,"reason":"not verified source"}
 var patches:Array=[]
 # Plan every change and validate exact source geometry before mutating instance surfaces.
 for i:int in direct_names.size():
  var nodes:=model.find_children(direct_names[i],"MeshInstance3D",true,false)
  if nodes.size()!=1:return {"ok":false,"reason":"missing glass node "+direct_names[i]}
  var n:=nodes[0] as MeshInstance3D
  if n.mesh.get_surface_count()!=1 or triangles(n.mesh,0)!=direct_counts[i]:return {"ok":false,"reason":"glass triangle count mismatch"}
  var old:=n.get_active_material(0) as BaseMaterial3D
  if old==null or not String(old.resource_name).to_lower().contains("glass"):return {"ok":false,"reason":"glass material source mismatch"}
  patches.append({"node":n,"material":cab_material(old),"count":direct_counts[i]})
 var mixed:MeshInstance3D
 var split:ArrayMesh
 var old_mixed_total:int=0
 var retained:int=0
 if id=="combine-harvester":
  var nodes:=model.find_children("glass_lamps","MeshInstance3D",true,false)
  if nodes.size()!=1:return {"ok":false,"reason":"mixed source node missing"}
  mixed=nodes[0] as MeshInstance3D
  if not mixed.mesh is ArrayMesh or mixed.mesh.get_blend_shape_count()!=0:return {"ok":false,"reason":"mixed source type"}
  split=ArrayMesh.new()
  var hit:int=0
  for s:int in range(mixed.mesh.get_surface_count()):
   var arrays:Array=mixed.mesh.surface_get_arrays(s)
   var mat:=mixed.get_active_material(s)
   var primitive:Mesh.PrimitiveType=(mixed.mesh as ArrayMesh).surface_get_primitive_type(s)
   old_mixed_total+=triangles(mixed.mesh,s)
   if mat!=null and String(mat.resource_name).to_lower()=="glass":
    hit+=1
    if primitive!=Mesh.PRIMITIVE_TRIANGLES or triangles(mixed.mesh,s)!=22:return {"ok":false,"reason":"mixed source glass mismatch"}
    var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
    var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    if idx.size()!=66:return {"ok":false,"reason":"mixed source not indexed"}
    var selected:=PackedInt32Array()
    var untouched:=PackedInt32Array()
    var relative:Transform3D=model.global_transform.affine_inverse()*mixed.global_transform
    for j:int in range(0,idx.size(),3):
     var a:Vector3=relative*verts[idx[j]]
     var b:Vector3=relative*verts[idx[j+1]]
     var c:Vector3=relative*verts[idx[j+2]]
     # Actual source connected cab panes y2.430..3.670 and z+.109..+2.09;
     # separate closed 12-triangle unknown box z-.060..-.040 deliberately retained.
     if minf(a.z,minf(b.z,c.z))>0.10 and maxf(a.z,maxf(b.z,c.z))<2.10 and minf(a.y,minf(b.y,c.y))>2.42 and maxf(a.y,maxf(b.y,c.y))<3.68:
      selected.append_array(PackedInt32Array([idx[j],idx[j+1],idx[j+2]]))
     else:
      untouched.append_array(PackedInt32Array([idx[j],idx[j+1],idx[j+2]]))
    if selected.size()!=30 or untouched.size()!=36:return {"ok":false,"reason":"source cabin split not exact","selected":selected.size()/3,"retained":untouched.size()/3}
    var sa:Array=arrays.duplicate()
    sa[Mesh.ARRAY_INDEX]=selected
    split.add_surface_from_arrays(primitive,sa)
    split.surface_set_material(split.get_surface_count()-1,cab_material(mat as BaseMaterial3D))
    var ua:Array=arrays.duplicate()
    ua[Mesh.ARRAY_INDEX]=untouched
    split.add_surface_from_arrays(primitive,ua)
    split.surface_set_material(split.get_surface_count()-1,mat)
    retained=12
   else:
    split.add_surface_from_arrays(primitive,arrays)
    split.surface_set_material(split.get_surface_count()-1,mat)
  if hit!=1:return {"ok":false,"reason":"mixed glass material not uniquely found"}
  var new_total:int=0
  for s:int in split.get_surface_count():new_total+=triangles(split,s)
  if new_total!=old_mixed_total:return {"ok":false,"reason":"triangle parity failed"}
 for patch:Dictionary in patches:
  patch.node.set_surface_override_material(0,patch.material)
 if mixed!=null:mixed.mesh=split
 return {"ok":true,"id":id,"cab_triangles":12 if id=="combine-harvester" else 52,"preserved_non_cab_glass_triangles":retained,"mixed_total_triangles":old_mixed_total,"source_assets_unchanged":true,"renderer_fallback":"alpha surface with dielectric reflectance, no true refraction"}
