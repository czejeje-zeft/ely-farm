extends Node3D
class_name GarageA49Builder
const BASE:="res://assets/generated/"
var doors:Array[GarageDoorA49]=[]
var fleet:Dictionary={}
var panels:Dictionary={}
var materials:Dictionary={}
var actual_bays:Array=[]
func plain(c:Color,r:float,m:float=0.)->StandardMaterial3D:
 var a:=StandardMaterial3D.new();a.albedo_color=c;a.roughness=r;a.metallic=m;return a
func photo(c:Color,d:String,n:String,scale:float,r:float)->StandardMaterial3D:
 var a:=plain(c,r);a.albedo_texture=load(BASE+d);a.normal_enabled=true;a.normal_texture=load(BASE+n);a.normal_scale=.42;a.uv1_triplanar=true;a.uv1_world_triplanar=true;a.uv1_scale=Vector3.ONE*scale;return a
func box(p:Vector3,size:Vector3,m:Material,solid:bool=false,rot:Basis=Basis.IDENTITY)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;b.material=m;n.mesh=b;n.transform=Transform3D(rot,p);add_child(n)
 if solid:
  var body:=StaticBody3D.new();body.transform=n.transform;body.collision_layer=1;body.collision_mask=0;var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;cs.shape=sh;body.add_child(cs);add_child(body)
func ramp(cx:float,w:float,z:float)->void:
 var a:=Vector3(cx-w*.5,.14,z);var b:=Vector3(cx+w*.5,.14,z);var c:=Vector3(cx+w*.5,.002,z+.85);var d:=Vector3(cx-w*.5,.002,z+.85)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(materials.floor)
 for p in [a,b,c,a,c,d]:st.set_uv(Vector2(p.x,p.z));st.add_vertex(p)
 st.generate_normals();st.generate_tangents();var n:=MeshInstance3D.new();n.mesh=st.commit();add_child(n);n.create_trimesh_collision()
func build(with_fleet:bool)->void:
 materials["wood"]=photo(Color("#ad916d"),"house-materials/brown_planks_08/diffuse.jpg","house-materials/brown_planks_08/nor_gl.jpg",.86,.82)
 materials["stone"]=photo(Color("#b9b9aa"),"house-materials/rock_wall_14/diffuse.jpg","house-materials/rock_wall_14/nor_gl.jpg",.8,.93)
 materials["floor"]=photo(Color("#c3c5ba"),"crop-a16/concrete-neutral.jpg","crop-a16/concrete_floor-nor_gl.jpg",.52,.88)
 materials["roof"]=plain(Color("#343b39"),.64,.30);materials["frame"]=plain(Color("#46504c"),.55,.45);materials["paint"]=plain(Color("#b7a99a"),.75)
 box(Vector3(0,.07,0),Vector3(12,.14,8),materials.floor,true)
 # Three clear outward-facing private car bays. Dark roof and timber/
 # stone posts match the existing L-shaped homestead rather than a farm shed.
 box(Vector3(0,1.52,-3.94),Vector3(12,2.76,.13),materials.wood,true)
 for x in [-5.94,5.94]:
  box(Vector3(x,.50,0),Vector3(.14,.72,8),materials.stone,true)
  box(Vector3(x,1.96,0),Vector3(.12,2.2,8),materials.wood,true)
 for x in [-5.80,-2.0,2.0,5.80]:
  box(Vector3(x,1.48,3.94),Vector3(.37,2.70,.36),materials.stone,true)
  box(Vector3(x,2.96,3.94),Vector3(.41,.25,.39),materials.frame)
 for x in [-4.,0.,4.]:
  var d:=GarageDoorA49.new();d.position=Vector3(x,.14,4.0);add_child(d);doors.append(d)
  box(Vector3(x,2.91,3.99),Vector3(3.40,.30,.22),materials.wood,true)
  ramp(x,3.40,4.)
 # Shallow shed roof with 0.65m overhang and timber soffit.
 var slope:=atan2(.56,9.3);box(Vector3(0,3.23,0),Vector3(13.2,.16,9.3),materials.roof,false,Basis(Vector3.RIGHT,slope))
 for x in [-5.45,-2.8,0.,2.8,5.45]:box(Vector3(x,3.0,0),Vector3(.15,.18,8.55),materials.wood,false,Basis(Vector3.RIGHT,slope))
 box(Vector3(0,3.11,4.52),Vector3(13.2,.24,.18),materials.wood)
 # Rear storage rack, clear middle of each parking bay.
 for x in [-4.9,4.9]:
  for y in [.36,.84,1.36]:box(Vector3(x,y,-3.53),Vector3(1.10,.065,.56),materials.wood)
  for dx in [-.52,.52]:box(Vector3(x+dx,.83,-3.53),Vector3(.055,1.55,.54),materials.frame,true)
 for x in [-4.,0.,4.]:
  var l:=OmniLight3D.new();l.position=Vector3(x,2.75,0.);l.omni_range=5.;l.light_energy=.50;l.light_color=Color("#fff4d9");add_child(l)
 # Adjacent 5.4x6.5 m motorcycle canopy in the same private zone, enabling
 # four motorcycles to park side by side without blocking the three cars.
 box(Vector3(-8.75,.07,.20),Vector3(5.4,.14,6.5),materials.floor,true)
 for x in [-11.35,-6.15]:
  for z in [-3.0,3.38]:box(Vector3(x,1.42,z),Vector3(.16,2.70,.16),materials.wood,true)
 box(Vector3(-8.75,2.93,.22),Vector3(5.9,.13,7.1),materials.roof,false,Basis(Vector3.RIGHT,slope))
 box(Vector3(-8.75,1.19,-3.03),Vector3(5.4,2.10,.10),materials.wood,true)
 ramp(-8.75,5.1,3.45)
 var light:=OmniLight3D.new();light.position=Vector3(-8.75,2.65,.25);light.omni_range=5.8;light.light_energy=.39;add_child(light)
 if with_fleet:place_fleet()
func bounds(n:Node3D)->AABB:
 var ns:Array[Node]=n.find_children("*","MeshInstance3D",true,false);if n is MeshInstance3D:ns.push_front(n)
 var b:AABB;var first:=true
 for m in ns:
  if not m.mesh or not m.is_visible_in_tree():continue
  var a:AABB=m.global_transform*m.mesh.get_aabb()
  if first:b=a;first=false
  else:b=b.merge(a)
 assert(not first);return b
func place_fleet()->void:
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE+"vehicles-a38/manifest.json"))
 var ids:Array=["flagship-luxury-saloon","luxury-suv","desert-performance-pickup","race-sport-bike","jump-dirt-bike","grand-touring-bike"]
 var loc:Array=[Vector3(-4.22,.14,-.22),Vector3(-.22,.14,-.22),Vector3(3.55,.14,-.22),Vector3(-10.78,.14,.05),Vector3(-9.43,.14,.05),Vector3(-8.08,.14,.05)]
 for i in range(ids.size()):
  var id:String=ids[i];var entry:Dictionary={}
  for s in data.entries:
   if s.file==id+".glb":entry=s;break
  assert(not entry.is_empty())
  var pack:=load(BASE+"vehicles-a38/"+entry.file) as PackedScene;assert(pack)
  var holder:=Node3D.new();holder.position=loc[i];holder.name=id;add_child(holder);var model:=pack.instantiate() as Node3D;holder.add_child(model)
  for n in model.find_children("*","Node3D",true,false):
   if str(n.name).ends_with("_LOD1") or str(n.name).ends_with("_LOD2") or str(n.name).begins_with("COL_"):n.hide()
  var b:=bounds(model);var correction:=holder.to_local(Vector3(b.get_center().x,b.position.y,b.get_center().z));model.position-=correction
  var size:Vector3=b.size;var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(size.x*.74,size.y*.35,size.z*.94);cs.shape=sh;cs.position.y=size.y*.18;body.add_child(cs)
  var upper:=CollisionShape3D.new();var up:=BoxShape3D.new();up.size=Vector3(size.x*.65,size.y*.55,size.z*.42);upper.shape=up;upper.position.y=size.y*.58;body.add_child(upper);holder.add_child(body)
  fleet[id]=holder;panels[id]={}
  for name in entry.hinges:
   var source:=model.find_child(name,true,false) as MeshInstance3D
   if not source or not source.mesh:continue
   var hinge:=VehiclePanelA49.new();hinge.configure(source,entry.hinges[name],name);source.add_child(hinge);panels[id][name]=hinge
  actual_bays.append({"id":id,"size_m":[size.x,size.y,size.z],"position_local":loc[i],"hinges":panels[id].size()})
 # Modern scooter source is placed only if a separately audited derivative
 # is staged; do not substitute the previously rejected retro scooter.
 if ResourceLoader.exists(BASE+"scooter-a48/modern-commuter-a48.glb"):
  var id:="modern-commuter";var pack:=load(BASE+"scooter-a48/modern-commuter-a48.glb") as PackedScene
  var holder:=Node3D.new();holder.position=Vector3(-6.73,.14,.05);holder.name=id;add_child(holder)
  var n:=pack.instantiate() as Node3D;holder.add_child(n);var b:=bounds(n);n.position-=holder.to_local(Vector3(b.get_center().x,b.position.y,b.get_center().z))
  var body:=StaticBody3D.new();var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(b.size.x*.69,b.size.y*.6,b.size.z*.9);c.shape=sh;c.position.y=b.size.y*.31;body.add_child(c);holder.add_child(body);fleet[id]=holder;panels[id]={}
  actual_bays.append({"id":id,"size_m":[b.size.x,b.size.y,b.size.z],"position_local":holder.position,"hinges":0})
