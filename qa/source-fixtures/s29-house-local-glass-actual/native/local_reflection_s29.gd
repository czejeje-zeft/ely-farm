extends RefCounted
## Diagnostic only: one private reflection viewport, no main scene mutation.
const SIZE=Vector2i(640,360)
const TRI_BUDGET=90000
var vp:SubViewport
var mirror:Camera3D
var root:Node3D
var q:Vector3
var n:Vector3
var rows:Array=[]
var tris:int=0
var trees:int=0
var ready:bool=false
var reason:String=""
var updates:int=0
func reject(s:String)->bool:reason=s;print("S29_REJECT ",s);return false
static func reflect_dir(v:Vector3,normal:Vector3)->Vector3:return v-2.*normal*normal.dot(v)
static func mirror_transform(x:Transform3D,p:Vector3,normal:Vector3)->Transform3D:
 return Transform3D(Basis(-reflect_dir(x.basis.x,normal),reflect_dir(x.basis.y,normal),reflect_dir(x.basis.z,normal)).orthonormalized(),p+reflect_dir(x.origin-p,normal))
static func triangle_count(m:Mesh)->int:
 var t:int=0
 for i in range(m.get_surface_count()):
  var a:Array=m.surface_get_arrays(i);var idx:Variant=a[Mesh.ARRAY_INDEX]
  t+=(idx.size() if idx!=null and idx.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3
 return t
static func bounds_dist(x:Transform3D,a:AABB,p:Vector3,normal:Vector3)->Vector2:
 var lo:float=INF;var hi:float=-INF
 for i in range(8):
  var d:float=normal.dot(x*a.get_endpoint(i)-p);lo=minf(lo,d);hi=maxf(hi,d)
 return Vector2(lo,hi)
static func read_vertex(a:Array,i:int)->Dictionary:
 var v={"p":a[Mesh.ARRAY_VERTEX][i]}
 for k in [["n",Mesh.ARRAY_NORMAL],["uv",Mesh.ARRAY_TEX_UV],["uv2",Mesh.ARRAY_TEX_UV2],["c",Mesh.ARRAY_COLOR]]:
  if a[k[1]]!=null and a[k[1]].size()>i:v[k[0]]=a[k[1]][i]
 var t:Variant=a[Mesh.ARRAY_TANGENT]
 if t!=null and t.size()>=i*4+4:v.t=Vector4(t[i*4],t[i*4+1],t[i*4+2],t[i*4+3])
 return v
static func interp(a:Dictionary,b:Dictionary,t:float)->Dictionary:
 var v:Dictionary={}
 for k in a:v[k]=a[k].lerp(b[k],t)
 if v.has("n"):v.n=v.n.normalized()
 if v.has("t"):
  var v3:=Vector3(v.t.x,v.t.y,v.t.z).normalized()
  v.t=Vector4(v3.x,v3.y,v3.z,signf(a.t.w if t<.5 else b.t.w))
 return v
static func emit(st:SurfaceTool,v:Dictionary)->void:
 if v.has("n"):st.set_normal(v.n)
 if v.has("uv"):st.set_uv(v.uv)
 if v.has("uv2"):st.set_uv2(v.uv2)
 if v.has("c"):st.set_color(v.c)
 if v.has("t"):st.set_tangent(Plane(Vector3(v.t.x,v.t.y,v.t.z),v.t.w))
 st.add_vertex(v.p)
static func clip_triangle(in_:Array,x:Transform3D,p:Vector3,normal:Vector3)->Array:
 var out:Array=[]
 for i in range(in_.size()):
  var a:Dictionary=in_[i];var b:Dictionary=in_[(i+1)%in_.size()]
  var da:float=normal.dot(x*a.p-p);var db:float=normal.dot(x*b.p-p)
  if da>=0.:out.append(a)
  if (da>=0.)!=(db>=0.):out.append(interp(a,b,clampf(da/(da-db),0.,1.)))
 return out
static func clip_mesh(mesh:Mesh,x:Transform3D,p:Vector3,normal:Vector3,override:Material=null)->Dictionary:
 var m:=ArrayMesh.new();var input:int=0;var output:int=0
 for i in range(mesh.get_surface_count()):
  var a:Array=mesh.surface_get_arrays(i)
  for k in [Mesh.ARRAY_BONES,Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3]:
   if a[k]!=null and not a[k].is_empty():return {}
  var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
  if idx.is_empty():
   idx.resize(a[Mesh.ARRAY_VERTEX].size())
   for j in range(idx.size()):idx[j]=j
  if idx.size()%3!=0:return {}
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var count:int=0
  for t in range(0,idx.size(),3):
   input+=1
   var poly:=clip_triangle([read_vertex(a,idx[t]),read_vertex(a,idx[t+1]),read_vertex(a,idx[t+2])],x,p,normal)
   for j in range(1,poly.size()-1):
    if (poly[j].p-poly[0].p).cross(poly[j+1].p-poly[0].p).length_squared()<1e-14:continue
    for v in [poly[0],poly[j],poly[j+1]]:emit(st,v)
    count+=1;output+=1
  if count>0:
   st.set_material(override if override else mesh.surface_get_material(i));st.commit(m)
 if m.get_surface_count()==0:return {}
 var lo:float=INF
 for i in range(m.get_surface_count()):
  for v:Vector3 in m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:lo=minf(lo,normal.dot(x*v-p))
 if lo<-.00002:return {}
 return {"mesh":m,"input":input,"output":output,"min_signed_m":lo}
func setup(owner:Node,env:Environment,sun:DirectionalLight3D,p:Vector3,normal:Vector3)->bool:
 if vp or not env or not sun or not is_equal_approx(normal.length(),1.):return false
 q=p;n=normal
 vp=SubViewport.new();vp.name="S29PrivateLocalReflection";vp.size=SIZE;vp.own_world_3d=true;vp.transparent_bg=true;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;vp.msaa_3d=Viewport.MSAA_DISABLED;owner.add_child(vp)
 root=Node3D.new();vp.add_child(root)
 var e:Environment=env.duplicate() as Environment;e.background_mode=Environment.BG_COLOR;e.background_color=Color(0.,0.,0.,0.);e.tonemap_mode=Environment.TONE_MAPPER_LINEAR;e.adjustment_enabled=false
 vp.find_world_3d().environment=e
 var light:=DirectionalLight3D.new();root.add_child(light)
 for k in ["light_color","light_energy","light_indirect_energy","light_angular_distance","light_specular","shadow_enabled","shadow_bias","shadow_normal_bias","directional_shadow_mode","directional_shadow_max_distance","shadow_blur"]:light.set(k,sun.get(k))
 light.global_transform=sun.global_transform
 mirror=Camera3D.new();root.add_child(mirror);mirror.make_current()
 return true
func copy_source(s:MeshInstance3D,category:String,allow_clip:bool)->bool:
 if not s or not s.mesh:return reject("source mesh missing")
 var mesh:Mesh=s.mesh;var xf:Transform3D=s.global_transform;var d:=bounds_dist(xf,mesh.get_aabb(),q,n)
 if d.y<0.:return reject("source behind pane")
 var output:Mesh=mesh;var clipped:Dictionary={}
 if d.x<-.0001:
  if not allow_clip:return reject("tree straddles plane")
  clipped=clip_mesh(mesh,xf,q,n,s.material_override)
  if clipped.is_empty():return reject("source timber clipping failed")
  output=clipped.mesh
 var count:=triangle_count(output)
 if tris+count>TRI_BUDGET:return reject("reflection triangle budget")
 var c:=MeshInstance3D.new();c.name="S29_"+category+"_"+str(rows.size());c.mesh=output;c.material_override=s.material_override if clipped.is_empty() else null;c.cast_shadow=s.cast_shadow;c.layers=1;root.add_child(c);c.global_transform=xf
 for i in range(mesh.get_surface_count()):
  var mat:=s.get_surface_override_material(i)
  if mat:
   if not clipped.is_empty():return reject("clipped per-surface override unsupported")
   c.set_surface_override_material(i,mat)
 tris+=count;rows.append({"s":s,"c":c,"original":mesh,"copy":output,"xf":xf,"material":s.material_override,"shadow":s.cast_shadow,"visible":s.is_visible_in_tree(),"category":category,"clipped":not clipped.is_empty(),"min_signed_m":clipped.get("min_signed_m",d.x),"triangles":count})
 return true
func install_actual(w:Node,review:RefCounted)->bool:
 if not review.verify() or review.panes.size()!=2:return reject("exact A55 source roles")
 var a:MeshInstance3D=review.panes[0].node;var b:MeshInstance3D=review.panes[1].node
 var axis:Vector3=a.global_basis.z.normalized();var p:Vector3=a.global_position+axis*.014
 if axis.dot(b.global_basis.z.normalized())<.99999 or absf(axis.dot(b.global_position-a.global_position))>.001:return reject("panes not coplanar")
 if not setup(w,w.geometry.world_environment,w.geometry.sun,p,axis):return reject("private viewport")
 var h:Node3D=review.house;var specs:Array=[]
 for x in [.25,6.75]:specs.append({"id":"post","size":Vector3(.19,2.8,.19),"p":h.to_global(h.at(x,11.15,1.52))})
 specs.append({"id":"crossbeam","size":Vector3(7.25,.21,.18),"p":h.to_global(h.at(3.5,11.15,2.86))})
 for i in range(13):specs.append({"id":"rafter","size":Vector3(.085,.15,2.43),"p":h.to_global(h.at(.17+float(i)*.55,10.16,2.94))})
 if w.house_batches.is_empty():return reject("A53 source batches missing")
 for spec in specs:
  var found:Array=[]
  for item in w.house_batches[0].originals:
   if item is MeshInstance3D and item.mesh and item.global_position.distance_to(spec.p)<.001 and item.mesh.get_aabb().size.distance_to(spec.size)<.003 and item.get_active_material(0)==h.mats.timber:found.append(item)
  if found.size()!=1:return reject("exact pergola "+spec.id+" count "+str(found.size()))
  if not copy_source(found[0],"pergola-"+spec.id,true):return false
 var choices:Array=[]
 for t in w.home.dynamic_trees:
  if not is_instance_valid(t) or not is_instance_valid(t.mid_model) or n.dot(t.global_position-q)<=0. or t.global_position.distance_to(q)>18.:continue
  var ms:Array=[];var count:int=0;var ok:bool=true
  for mi:MeshInstance3D in t.mid_model.find_children("*","MeshInstance3D",true,false):
   if not mi.mesh or mi.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
   if bounds_dist(mi.global_transform,mi.mesh.get_aabb(),q,n).x<-.0001:ok=false;break
   ms.append(mi);count+=triangle_count(mi.mesh)
  if ok and not ms.is_empty():choices.append({"ms":ms,"tris":count,"dist":t.global_position.distance_to(q)})
 choices.sort_custom(func(x,y):return x.dist<y.dist)
 for x in choices:
  if trees>=2:break
  if tris+x.tris>TRI_BUDGET:continue
  for mi in x.ms:
   if not copy_source(mi,"courtyard-tree-"+str(trees),false):return false
  trees+=1
 if trees<1:return reject("no exact nearby tree mid LOD under budget")
 ready=true;return verify()
func rebase_source_visibility()->bool:
 # Between camera sites only. Normal source LOD can change without touching source.
 if not verify(false):return false
 for r in rows:r.visible=r.s.is_visible_in_tree()
 return verify()
func verify(check_visibility:bool=true)->bool:
 if not ready or not vp or not vp.transparent_bg or vp.size!=SIZE or trees<1 or tris>TRI_BUDGET or not vp.find_children("*","ReflectionProbe",true,false).is_empty() or not root.find_children("*","CollisionShape3D",true,false).is_empty():return false
 for r in rows:
  if not is_instance_valid(r.s) or not is_instance_valid(r.c) or r.s.mesh!=r.original or r.s.material_override!=r.material or r.s.cast_shadow!=r.shadow or (check_visibility and r.s.is_visible_in_tree()!=r.visible) or not r.s.global_transform.is_equal_approx(r.xf) or r.c.mesh!=r.copy or not r.c.global_transform.is_equal_approx(r.xf) or r.min_signed_m<-.00002:return false
 return true
func sync(cam:Camera3D)->Dictionary:
 if not verify() or cam.projection!=Camera3D.PROJECTION_PERSPECTIVE or not is_zero_approx(cam.h_offset) or not is_zero_approx(cam.v_offset):return {}
 mirror.global_transform=mirror_transform(cam.global_transform,q,n)
 mirror.fov=cam.fov;mirror.keep_aspect=cam.keep_aspect;mirror.near=cam.near;mirror.far=minf(cam.far,24.);mirror.cull_mask=1;mirror.attributes=cam.attributes
 var rect:=cam.get_viewport().get_visible_rect()
 if absf(rect.size.x/rect.size.y-float(SIZE.x)/SIZE.y)>.001:return {}
 var error:float=0.
 for iy in range(5):
  for ix in range(5):
   var uv:=Vector2((float(ix)+.5)/5.,(float(iy)+.5)/5.)
   var a:=cam.project_ray_normal(rect.position+rect.size*uv);var b:=mirror.project_ray_normal(Vector2((1.-uv.x)*SIZE.x,uv.y*SIZE.y))
   error=maxf(error,b.distance_to(reflect_dir(a,n)))
 if error>.0001:return {}
 vp.render_target_update_mode=SubViewport.UPDATE_ONCE;updates+=1
 return {"ray_samples":25,"max_direction_vector_error":error,"source":str(cam.global_transform),"mirror":str(mirror.global_transform),"updates":updates,"viewport_size":[640,360]}
func receipt()->Dictionary:
 var data:Array=[]
 for r in rows:data.append({"source_path":str(r.s.get_path()),"source_mesh_id":r.original.get_instance_id(),"copy_mesh_id":r.copy.get_instance_id(),"source_transform":str(r.xf),"category":r.category,"clipped":r.clipped,"min_signed_m":r.min_signed_m,"triangles":r.triangles,"source_active":r.visible})
 return {"source_copy_rows":data,"reflected_triangles":tris,"budget":TRI_BUDGET,"tree_count":trees,"updates":updates,"private_world":true,"original_main_sources_unchanged":verify(),"new_probe":false,"new_main_collision":false,"partial_local_geometry_only":true,"visual_acceptance":false}
