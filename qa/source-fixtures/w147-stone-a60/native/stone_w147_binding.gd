extends RefCounted
## Actual A60 visual-only diagnostic. Relocate no existing node or collider.
const SELECTED:Array[int]=[8,9,10]
const SHIFT:Array[float]=[-.010597262393377167,-.011247364598269104,-.00843036423780627]
const SOURCE_GLB="res://assets/w147-stone/slate-r2-authored-three-variants.glb"
const SOURCE_SHA="657e267426cc57ba4caf34a18b78c5f3dd552689b044062ae4c368c55207ce98"
var owner:Node3D
var home:Node3D
var groups:Array[MultiMeshInstance3D]=[]
var originals:Array[MultiMesh]=[]
var filtered:Array[MultiMesh]=[]
var transforms:Array[Transform3D]=[]
var group_index:Array[int]=[]
var group_slot:Array[int]=[]
var bodies:Array[StaticBody3D]=[]
var body_shapes:Array[ConvexPolygonShape3D]=[]
var body_receipt:Array=[]
var original_receipt:Array=[]
var candidate_meshes:Array[ArrayMesh]=[]
var candidate_nodes:Array[MultiMeshInstance3D]=[]
var receipt:Dictionary={}
var installed:bool=false
var active:bool=false
func fail(tag:String,data:Variant=null)->bool:
 print("W147_BIND_REJECT_DETAIL ",tag," ",str(data));return false
func mesh_info(m:Mesh)->Dictionary:
 if not m or m.get_surface_count()!=1:return {}
 var a:Array=m.surface_get_arrays(0)
 var mt:StandardMaterial3D=m.surface_get_material(0) as StandardMaterial3D
 if not mt:return {}
 return {"mesh_id":m.get_instance_id(),"array_sha":var_to_bytes(a).hex_encode().sha256_text(),"material":[mt.get_instance_id(),str(mt.albedo_color),mt.roughness,mt.metallic_specular,str(mt.albedo_texture),str(mt.normal_texture),str(mt.roughness_texture),str(mt.ao_texture)],"tris":(a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3}
func body_row(b:StaticBody3D)->Dictionary:
 if not b or b.get_child_count()!=1 or not b.get_child(0) is CollisionShape3D:return {}
 var c:CollisionShape3D=b.get_child(0)
 if not c.shape is ConvexPolygonShape3D or c.disabled:return {}
 var sh:ConvexPolygonShape3D=c.shape
 return {"id":b.get_instance_id(),"transform":str(b.global_transform),"shape_id":sh.get_instance_id(),"shape_transform":str(c.global_transform),"points":var_to_bytes(sh.points).hex_encode().sha256_text(),"collision_layer":b.collision_layer,"collision_mask":b.collision_mask}
func mm_row(mm:MultiMesh)->Dictionary:
 return {"id":mm.get_instance_id(),"count":mm.instance_count,"visible_count":mm.visible_instance_count,"mesh":mesh_info(mm.mesh),"buffer_sha":var_to_bytes(mm.buffer).hex_encode().sha256_text()}
func bind(stone:Node3D,h:Node3D,wet:float)->bool:
 if installed or not stone or not h or stone.get("stone_count")!=19 or stone.get("collider_count")!=19 or h.get("stone_positions").size()!=19:return fail("owner count")
 if wet<0. or wet>1. or FileAccess.get_sha256(SOURCE_GLB)!=SOURCE_SHA:return fail("source GLB hash/wetness")
 owner=stone;home=h
 var positions:Array=h.get("stone_positions")
 var physical:Array=[]
 for c in owner.get_children():
  if c is StaticBody3D:physical.append(c)
 if physical.size()!=19:return fail("body count",physical.size())
 for i in range(19):
  var pos:Vector3=positions[i];var body:StaticBody3D=null
  for ob in physical:
   if (ob as StaticBody3D).position.distance_to(pos)<.00001:
    if body:return fail("duplicate body",i)
    body=ob
  var br:Dictionary=body_row(body)
  if br.is_empty() or bodies.has(body):return fail("source body shape",i)
  bodies.append(body);body_shapes.append((body.get_child(0) as CollisionShape3D).shape as ConvexPolygonShape3D);body_receipt.append(br)
 for v in range(4):
  var g:MultiMeshInstance3D=owner.get_node_or_null("RealFlagstoneVariant%d"%v) as MultiMeshInstance3D
  if not g or not g.multimesh or g.transform!=Transform3D.IDENTITY:return fail("source visual owner",v)
  var mm:MultiMesh=g.multimesh
  if mm.transform_format!=MultiMesh.TRANSFORM_3D or mm.use_colors or mm.use_custom_data or mm.visible_instance_count not in [-1,mm.instance_count]:return fail("source MultiMesh layout",v)
  groups.append(g);originals.append(mm);original_receipt.append(mm_row(mm))
 var num:int=0
 for mm in originals:num+=mm.instance_count
 if num!=19:return fail("visual instance count",num)
 for i in range(19):
  var body:StaticBody3D=bodies[i];var v:int=i%4;var slot:int=-1;var t:Transform3D
  for k in range(originals[v].instance_count):
   var tr:Transform3D=originals[v].get_instance_transform(k)
   if tr.origin.distance_to(body.position)<.00001:
    if slot>=0:return fail("duplicate visual transform",i)
    slot=k;t=tr
  if slot<0 or t.basis.get_scale().distance_to(Vector3(.90,1.,.97))>.00001 or not t.basis.orthonormalized().is_equal_approx(body.transform.basis):return fail("source visual-body parity",i)
  transforms.append(t);group_index.append(v);group_slot.append(slot)
 var pack:PackedScene=ResourceLoader.load(SOURCE_GLB,"PackedScene")
 if not pack:return fail("candidate import")
 var n:Node=pack.instantiate();var mi:Array=n.find_children("*","MeshInstance3D",true,false)
 if mi.size()!=3:n.free();return fail("candidate mesh count",mi.size())
 var mat:StandardMaterial3D=null
 for k in range(3):
  var hit:MeshInstance3D=null
  for v in mi:
   if v.name=="Slate_Authored_%d"%k:hit=v
  if not hit or hit.transform!=Transform3D.IDENTITY or not hit.mesh or hit.mesh.get_surface_count()!=1:n.free();return fail("candidate mesh owner",k)
  var raw:Array=hit.mesh.surface_get_arrays(0)
  var original_vertices:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
  var indices:PackedInt32Array=raw[Mesh.ARRAY_INDEX]
  if indices.size()/3!=[2748,2472,2748][k]:n.free();return fail("candidate topology count",k)
  var m:StandardMaterial3D=hit.mesh.surface_get_material(0) as StandardMaterial3D
  if not m or not m.albedo_texture or not m.normal_enabled or not m.normal_texture or not m.roughness_texture or not m.ao_enabled or not m.ao_texture:n.free();return fail("candidate PBR",k)
  if k==0:
   mat=m.duplicate() as StandardMaterial3D
   # Actual observed moisture state only, mirror source Home.apply_wet formula.
   mat.albedo_color=mat.albedo_color.lerp(mat.albedo_color*Color(.69,.68,.66,1.),wet)
   mat.roughness=lerpf(mat.roughness,maxf(.48,mat.roughness*.70),wet)
   mat.metallic_specular=lerpf(mat.metallic_specular,.32,wet)
  elif m!=mi[0].mesh.surface_get_material(0):n.free();return fail("candidate shared material",k)
  var arr:Array=raw.duplicate(true);var verts:PackedVector3Array=original_vertices.duplicate()
  for j in range(verts.size()):verts[j].y+=SHIFT[k]
  arr[Mesh.ARRAY_VERTEX]=verts
  for a in range(arr.size()):
   if a!=Mesh.ARRAY_VERTEX and arr[a]!=raw[a]:n.free();return fail("candidate non-y data changed",[k,a])
  var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);mesh.surface_set_material(0,mat)
  var roundtrip:Array=mesh.surface_get_arrays(0)
  var got:PackedVector3Array=roundtrip[Mesh.ARRAY_VERTEX]
  for j in range(got.size()):
   if absf(got[j].x-original_vertices[j].x)>.000001 or absf(got[j].z-original_vertices[j].z)>.000001 or absf(got[j].y-original_vertices[j].y-SHIFT[k])>.000001:n.free();return fail("candidate Y-only derivative",[k,j])
  if roundtrip[Mesh.ARRAY_INDEX]!=raw[Mesh.ARRAY_INDEX] or roundtrip[Mesh.ARRAY_TEX_UV]!=raw[Mesh.ARRAY_TEX_UV]:n.free();return fail("candidate UV/index parity",k)
  candidate_meshes.append(mesh)
 n.free()
 # Filter only designated visual instances; preserve each source node/resource
 # and transform; zero changes to original source MultiMesh data.
 for v in range(4):
  var keep:Array[Transform3D]=[]
  for k in range(originals[v].instance_count):
   var omit:bool=false
   for i in SELECTED:
    if group_index[i]==v and group_slot[i]==k:omit=true
   if not omit:keep.append(originals[v].get_instance_transform(k))
  if keep.size()==originals[v].instance_count:
   filtered.append(originals[v]);continue
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=originals[v].mesh;mm.instance_count=keep.size()
  for k in range(keep.size()):mm.set_instance_transform(k,keep[k])
  filtered.append(mm)
 for i in SELECTED:
  var v:int=i%4;var mesh:Mesh=candidate_meshes[v]
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=1;mm.set_instance_transform(0,transforms[i])
  var g:=MultiMeshInstance3D.new();g.name="W147SlateVisualOnly_%d"%i;g.multimesh=mm;g.layers=groups[v].layers;g.cast_shadow=groups[v].cast_shadow;g.visible=false;owner.add_child(g)
  candidate_nodes.append(g)
 receipt={"source_glb_sha":SOURCE_SHA,"source_centers":19,"source_collision_bodies":19,"source_visual_count":19,"target_indices":SELECTED,"candidate_count":3,"candidate_y_shifts_m":SHIFT,"physical_body_receipt":body_receipt,"original_multimeshes":original_receipt,"source_transforms":transforms.map(func(t):return str(t)),"candidate_meshes":candidate_meshes.map(func(m):return mesh_info(m)),"observed_surface_moisture":wet}
 installed=true
 return exact_state(false)
func exact_state(expect_on:bool)->bool:
 if not installed or active!=expect_on or bodies.size()!=19 or candidate_nodes.size()!=3:return fail("bound state")
 for i in range(19):
  if body_row(bodies[i])!=body_receipt[i]:return fail("physical source changed",i)
 for v in range(4):
  if mm_row(originals[v])!=original_receipt[v] or groups[v].multimesh!=(filtered[v] if active else originals[v]):return fail("original visual resource changed",v)
 var count:int=0
 for v in range(4):count+=groups[v].multimesh.instance_count
 for k in range(candidate_nodes.size()):
  var n:MultiMeshInstance3D=candidate_nodes[k];var i:int=SELECTED[k]
  if n.visible!=active or n.multimesh.get_instance_transform(0)!=transforms[i] or n.multimesh.mesh!=candidate_meshes[i%4]:return fail("candidate transform changed",i)
  if active:count+=1
 if count!=19:return fail("visible stone count",count)
 # Verify unselected visual transform preservation exactly, not just count.
 for i in range(19):
  if active and i in SELECTED:continue
  var mm:MultiMesh=groups[group_index[i]].multimesh;var hits:int=0
  for k in range(mm.instance_count):
   if mm.get_instance_transform(k)==transforms[i]:hits+=1
  if hits!=1:return fail("unselected source visual transform",i)
 return true
func enable(on:bool)->bool:
 if not exact_state(active):return false
 for v in range(4):
  if filtered[v]!=originals[v]:groups[v].multimesh=filtered[v] if on else originals[v]
 for n in candidate_nodes:n.visible=on
 active=on
 return exact_state(on)
func originals_restored()->bool:
 if active or bodies.size()!=19:return false
 for i in range(19):
  if body_row(bodies[i])!=body_receipt[i]:return false
 for v in range(4):
  if groups[v].multimesh!=originals[v] or mm_row(originals[v])!=original_receipt[v]:return false
 return true
func release()->void:
 if active:enable(false)
 for n in candidate_nodes:
  if is_instance_valid(n):n.queue_free()
func ray_visual(mesh:ArrayMesh,t:Transform3D,world_xz:Vector3)->Vector2:
 var a:Array=mesh.surface_get_arrays(0);var vv:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ii:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var local_from:Vector3=t.affine_inverse()*(world_xz+Vector3.UP*.3);var local_to:Vector3=t.affine_inverse()*(world_xz-Vector3.UP*.3)
 var hi:float=-INF;var lo:float=INF
 for k in range(0,ii.size(),3):
  var p:Variant=Geometry3D.segment_intersects_triangle(local_from,local_to,vv[ii[k]],vv[ii[k+1]],vv[ii[k+2]])
  if p!=null:
   var wy:float=(t*(p as Vector3)).y;hi=maxf(hi,wy);lo=minf(lo,wy)
 return Vector2(lo,hi)
func projected_hull(i:int)->PackedVector2Array:
 var mesh:Mesh=candidate_meshes[i%4] if i in SELECTED else originals[group_index[i]].mesh
 var a:Array=mesh.surface_get_arrays(0);var vv:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var t:Transform3D=groups[group_index[i]].global_transform*transforms[i];var flat:=PackedVector2Array()
 for v in vv:
  var p:Vector3=t*v;flat.append(Vector2(p.x,p.z))
 return Geometry2D.convex_hull(flat)
func convex_gap(a:PackedVector2Array,b:PackedVector2Array)->float:
 var best:float=-INF
 for poly in [a,b]:
  for k in range(poly.size()-1):
   var d:Vector2=poly[k+1]-poly[k]
   if d.length_squared()<.000000001:continue
   var n:=Vector2(-d.y,d.x).normalized()
   var amin:float=INF;var amax:float=-INF;var bmin:float=INF;var bmax:float=-INF
   for v in a:var f:float=n.dot(v);amin=minf(amin,f);amax=maxf(amax,f)
   for v in b:var f:float=n.dot(v);bmin=minf(bmin,f);bmax=maxf(bmax,f)
   best=maxf(best,maxf(bmin-amax,amin-bmax))
 return best
func separation_gate()->Dictionary:
 var hulls:Array=[]
 for i in range(19):hulls.append(projected_hull(i))
 var rows:Array=[];var minimum:float=INF
 for i in range(19):
  for j in range(i+1,19):
   if not i in SELECTED and not j in SELECTED:continue
   var gap:float=convex_gap(hulls[i],hulls[j]);minimum=minf(minimum,gap);rows.append([i,j,gap])
   if gap<.005:fail("actual projected stone overlap or <5mm gap",[i,j,gap]);return {}
 if rows.size()!=51:return {}
 return {"pair_count":rows.size(),"minimum_gap_m":minimum,"pairs":rows,"conservative_projected_convex_hulls":true}
func support_gate(player:CharacterBody3D)->Dictionary:
 if not exact_state(false):return {}
 var separation:Dictionary=separation_gate()
 if separation.is_empty():return {}
 var space:PhysicsDirectSpaceState3D=player.get_world_3d().direct_space_state
 var except:Array[RID]=[player.get_rid()]
 for b in bodies:except.append(b.get_rid())
 var rows:Array=[];var max_error:float=0.;var min_top_clearance:float=INF;var max_bottom_gap:float=-INF
 for i in SELECTED:
  var b:StaticBody3D=bodies[i];var shape:ConvexPolygonShape3D=body_shapes[i]
  var top:Array[Vector3]=[];var points:PackedVector3Array=shape.points
  for p in points:
   if absf(p.y-.049)<.000001:top.append(p)
  if top.size()!=12:return {}
  var at:Array[Vector3]=[Vector3(0,.049,0)]
  for f in [.25,.50,.75,.90,.999]:
   for p in top:at.append(Vector3(p.x*f,.049,p.z*f))
  if at.size()!=61:return {}
  var t:Transform3D=groups[i%4].global_transform*transforms[i]
  for n in range(at.size()):
   var location:Vector3=b.to_global(at[n]);var r:=PhysicsRayQueryParameters3D.create(location+Vector3.UP*.25,location-Vector3.UP*.25);r.exclude=[player.get_rid()]
   var hit:Dictionary=space.intersect_ray(r)
   if hit.is_empty() or hit.collider!=b:fail("actual target collider ray",[i,n,str(hit)]);return {}
   var top_visual:Vector2=ray_visual(candidate_meshes[i%4],t,location)
   if not is_finite(top_visual.x) or not is_finite(top_visual.y):fail("candidate closed visual ray",[i,n]);return {}
   var error:float=absf(top_visual.y-float(hit.position.y));max_error=maxf(max_error,error)
   if error>.005:fail("candidate-to-physical top error >5mm",[i,n,error]);return {}
   var ground_ray:=PhysicsRayQueryParameters3D.create(location+Vector3.UP*.25,location-Vector3.UP*.50);ground_ray.exclude=except
   var ground:Dictionary=space.intersect_ray(ground_ray)
   if ground.is_empty():fail("missing underlying ground",[i,n]);return {}
   var ground_y:float=ground.position.y;min_top_clearance=minf(min_top_clearance,top_visual.y-ground_y);max_bottom_gap=maxf(max_bottom_gap,top_visual.x-ground_y)
   if top_visual.y-ground_y<.005 or top_visual.x-ground_y>.005:fail("candidate buried or hovering at support",[i,n,top_visual,ground_y]);return {}
   rows.append({"center":i,"sample":n,"ray_body_id":b.get_instance_id(),"physical_y":hit.position.y,"visual_top_y":top_visual.y,"visual_bottom_y":top_visual.x,"ground_y":ground_y,"ground_collider":str(ground.collider.get_path()),"abs_error_m":error})
 if rows.size()!=183:return {}
 return {"actual_projected_neighbor_separation":separation,"actual_native_physics_and_mesh_rays":true,"samples":rows,"sample_count":rows.size(),"max_abs_top_error_m":max_error,"min_top_above_ground_m":min_top_clearance,"max_bottom_above_ground_m":max_bottom_gap,"grass_clipping_visual_review_required":true}
