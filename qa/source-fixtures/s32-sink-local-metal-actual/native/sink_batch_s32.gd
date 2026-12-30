extends RefCounted
## Exact affected A54 interior group derivative, never disable global batching.
const CELL:=3.5
var owner:Node3D
var groups:Dictionary={}
var keys:Array=[]
var baseline:Array=[]
var affected:Array=[]
var old_vis:Dictionary={}
var replacement:Node3D
var proof:Dictionary={}
var sink_groups:Array=[]
var metal_groups:Array=[]
var failure:String=""
func fail(s:String)->bool:failure=s;print("S32_BATCH_REJECT ",s);return false
func digest(v:Variant)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(v));return h.finish().hex_encode()
func tris(a:Array)->int:return (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and a[Mesh.ARRAY_INDEX].size()>0 else a[Mesh.ARRAY_VERTEX].size())/3
func entry(m:MeshInstance3D,i:int)->Dictionary:
 var mat:=m.get_active_material(i)
 if not mat is StandardMaterial3D or (mat.transparency not in [BaseMaterial3D.TRANSPARENCY_DISABLED,BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]) or (mat.uv1_triplanar and not mat.uv1_world_triplanar):return {}
 var a:Array=m.mesh.surface_get_arrays(i)
 if a.is_empty() or a[Mesh.ARRAY_VERTEX]==null or (a[Mesh.ARRAY_BONES]!=null and a[Mesh.ARRAY_BONES].size()>0):return {}
 var fmt:int=0
 for k in range(Mesh.ARRAY_MAX):
  if a[k]!=null and a[k].size()>0:fmt|=1<<k
 var xf:=owner.global_transform.affine_inverse()*m.global_transform
 var c:=xf*m.mesh.get_aabb().get_center()
 var cell:=Vector3i(floori(c.x/CELL),floori(c.y/4.),floori(c.z/CELL))
 var key:String=str(mat.get_instance_id())+":"+str(cell)+":"+str(fmt)+":"+str(m.layers)+":"+str(m.cast_shadow)
 return {"node":m,"mesh":m.mesh,"surface":i,"transform":xf,"mat":mat,"key":key,"tris":tris(a),"layers":m.layers,"shadow":m.cast_shadow}
func mesh_of(entries:Array)->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for e in entries:st.append_from(e.mesh,e.surface,e.transform)
 st.set_material(entries[0].mat);return st.commit()
func receipt(e:Dictionary)->Array:
 return [str(e.node.get_path()),e.mesh.get_instance_id(),e.surface,str(e.transform),e.mat.get_instance_id(),e.layers,e.shadow,e.tris,digest(e.mesh.surface_get_arrays(e.surface))]
func add(g:Dictionary,e:Dictionary)->void:
 if not g.has(e.key):g[e.key]=[]
 g[e.key].append(e)
func snapshot(h:Node3D)->bool:
 owner=h.interior.get_node_or_null("ExactStaticA54") as Node3D
 if not owner or not owner.has_method("set_batched") or owner.originals.is_empty() or owner.merged.is_empty():return fail("actual A54 interior owner")
 for m:MeshInstance3D in owner.originals:
  if m.visible or m.is_visible_in_tree():return fail("expected hidden batched original")
  old_vis[m]=m.visible
  for i in range(m.mesh.get_surface_count()):
   var e:=entry(m,i)
   if e.is_empty():return fail("original surface role "+str(m.get_path()))
   if not groups.has(e.key):keys.append(e.key)
   add(groups,e)
 if keys.size()!=owner.merged.size():return fail("source material-cell group count "+str([keys.size(),owner.merged.size()]))
 for i in range(keys.size()):
  var m:MeshInstance3D=owner.merged[i];var a:=m.mesh.surface_get_arrays(0)
  if not m.visible or not m.is_visible_in_tree() or m.mesh.get_surface_count()!=1 or m.get_active_material(0)!=groups[keys[i]][0].mat or m.layers!=groups[keys[i]][0].layers or m.cast_shadow!=groups[keys[i]][0].shadow:return fail("source visible owner "+str(i))
  baseline.append({"node":m,"mesh":m.mesh,"transform":m.transform,"mat":m.get_active_material(0),"visible":m.visible,"tris":tris(a),"sha":digest(a),"range_end":m.visibility_range_end,"range_margin":m.visibility_range_end_margin,"layers":m.layers,"shadow":m.cast_shadow})
 return true
func activate(f:RefCounted)->bool:
 var target:Array=[]
 for c in f.changed:
  if not old_vis.has(c.node) or c.node.is_visible_in_tree():return fail("target not hidden batched member "+str(c.node.get_path()))
  if not target.has(c.node):target.append(c.node)
 for m in f.omit:
  if not old_vis.has(m) or m.is_visible_in_tree():return fail("omitted exact old sink source not batched")
  if not target.has(m):target.append(m)
 var repl:Dictionary={};var non_target:Array=[];var non_actual:Array=[];var old_tri:int=0;var new_tri:int=0;var old_rows:Array=[];var untouched:Array=[];var removed_tri:int=0;var omitted_receipts:Array=[]
 for i in range(keys.size()):
  var k:String=keys[i];var entries:Array=groups[k];var impact:bool=false;var b:Dictionary=baseline[i]
  for e in entries:
   if target.has(e.node):impact=true;break
  if not impact:untouched.append([str(b.node.get_path()),b.mesh.get_instance_id(),b.sha,b.mat.get_instance_id(),b.visible]);continue
  var old:=mesh_of(entries)
  if not old or digest(old.surface_get_arrays(0))!=b.sha or tris(old.surface_get_arrays(0))!=b.tris:return fail("exact pre-reconstruction differs "+str(i))
  affected.append(i);old_tri+=b.tris
  old_rows.append({"path":str(b.node.get_path()),"sha":b.sha,"triangles":b.tris,"entries":entries.size(),"exact_reconstructed":true})
  for e in entries:
   if f.omit.has(e.node):
    removed_tri+=int(e.tris);omitted_receipts.append(receipt(e));continue
   var q:=entry(e.node,e.surface)
   if q.is_empty() or q.mesh!=e.mesh or q.tris!=e.tris:return fail("source triangle topology changed")
   if not target.has(e.node):
    non_target.append(receipt(e));non_actual.append(receipt(q))
   add(repl,q)
 if affected.is_empty() or non_target!=non_actual:return fail("mixed non-target source parity")
 var add_tri:int=0
 for m:MeshInstance3D in f.added:
  if not m.is_visible_in_tree():return fail("new visual source invisible")
  for j in range(m.mesh.get_surface_count()):
   var q:=entry(m,j)
   if q.is_empty():return fail("new visual batch admission")
   add_tri+=q.tris;add(repl,q)
 replacement=Node3D.new();replacement.name="S31R2 exact affected visible batches";owner.add_child(replacement)
 var slab:int=0;var steel:int=0;var splash:int=0;var new_sink_tri:int=0;var rows:Array=[]
 for k in repl:
  var list:Array=repl[k];var mesh:=mesh_of(list)
  if not mesh:return fail("replacement mesh")
  var a:=mesh.surface_get_arrays(0);var n:=MeshInstance3D.new();n.name="AffectedGroup_%03d"%rows.size();n.mesh=mesh;n.layers=list[0].layers;n.cast_shadow=list[0].shadow;n.visibility_range_end=baseline[0].range_end;n.visibility_range_end_margin=baseline[0].range_margin;replacement.add_child(n);new_tri+=tris(a)
  var is_sink:bool=false;var sink_entries:int=0
  for e in list:
   if f.sink_nodes.has(e.node):is_sink=true;sink_entries+=1;new_sink_tri+=int(e.tris)
   if e.mat==f.slab:slab+=1
   if e.mat==f.steel:steel+=1
   if e.mat==f.splash:splash+=1
  if is_sink:
   if sink_entries!=list.size():return fail("new sink material mixed with non-target")
   sink_groups.append(n)
   if f.metal_materials.has(list[0].mat.get_instance_id()):metal_groups.append({"node":n,"original":list[0].mat})
  if not n.is_visible_in_tree() or n.get_active_material(0)!=list[0].mat:return fail("merged material not actually visible")
  rows.append({"path":str(n.get_path()),"material":n.get_active_material(0).get_instance_id(),"triangles":tris(a),"sha":digest(a),"entries":list.size()})
 if new_tri!=old_tri+add_tri-removed_tri or slab!=6 or steel!=0 or splash!=2 or new_sink_tri!=22084 or metal_groups.is_empty() or omitted_receipts.size()<12:return fail("replacement triangle and material role counts "+str([old_tri,new_tri,add_tri,slab,steel,splash]))
 for i in affected:baseline[i].node.hide()
 for m in f.added:m.hide()
 if not verify_active():return fail("non-target group parity")
 proof={"owner":str(owner.get_path()),"source_groups":baseline.size(),"old_affected":old_rows,"unchanged_visible_groups":untouched.size(),"unchanged_groups_sha":digest(untouched),"mixed_non_target_entries":non_target.size(),"mixed_non_target_sha":digest(non_target),"mixed_non_target_exact":non_target==non_actual,"actual_visible_candidate":rows,"old_triangles":old_tri,"new_triangles":new_tri,"added_triangles":add_tri,"visible_slab_entries":slab,"visible_steel_entries":steel,"visible_splash_entries":splash,"hidden_target_sources":target.size(),"removed_old_sink_triangles":removed_tri,"removed_source_receipts":omitted_receipts,"new_sink_visible_triangles":new_sink_tri,"new_sink_visible_groups":sink_groups.size(),"new_metal_groups":metal_groups.size()}
 return true
func verify_active()->bool:
 for i in range(baseline.size()):
  var b:Dictionary=baseline[i];var m:MeshInstance3D=b.node
  if m.mesh!=b.mesh or m.transform!=b.transform or m.get_active_material(0)!=b.mat or m.layers!=b.layers or m.cast_shadow!=b.shadow or m.visibility_range_end!=b.range_end or m.visibility_range_end_margin!=b.range_margin:return false
  if affected.has(i):
   if m.visible:return false
  elif not m.visible or not m.is_visible_in_tree():return false
 for m in old_vis:
  if m.visible!=old_vis[m]:return false
 return true
func restore(f:RefCounted)->bool:
 if not verify_active() or not is_instance_valid(replacement):return fail("active batch before restore")
 replacement.get_parent().remove_child(replacement);replacement.free()
 if not f.restore():return fail("source furniture restore")
 for i in affected:baseline[i].node.show()
 for b in baseline:
  var m:MeshInstance3D=b.node
  if m.mesh!=b.mesh or m.transform!=b.transform or m.get_active_material(0)!=b.mat or m.visible!=b.visible or digest(m.mesh.surface_get_arrays(0))!=b.sha:return fail("actual old owner exact restore")
 for m in old_vis:
  if m.visible!=old_vis[m]:return fail("original hidden member restore")
 return true
