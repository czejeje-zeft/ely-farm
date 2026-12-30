extends RefCounted
## Review-only surgery of exact indoor cabinet visual meshes, source collision and
## interaction station nodes untouched. Photo-derived finish not production migration.
const BASE="res://s31-derived/"
const IDS=["kitchen-counter","kitchen-stove-landing-south","kitchen-stove-landing-east"]
var house:Node3D
var changed:Array=[]
var added:Array=[]
var proof:Dictionary={}
var slab:StandardMaterial3D
var splash:StandardMaterial3D
var steel:StandardMaterial3D
var kick:StandardMaterial3D
var failure:String=""
func reject(s:String)->bool:failure=s;print("S31_FINISH_REJECT ",s);return false
func bounds(m:MeshInstance3D)->AABB:return m.transform*m.mesh.get_aabb()
func cube(owner:Node3D,id:String,size:Vector3,p:Vector3,mat:Material)->MeshInstance3D:
 var b:=BoxMesh.new();b.size=size;b.material=mat
 var n:=MeshInstance3D.new();n.name=id;n.mesh=b;n.position=p;owner.add_child(n);added.append(n);return n
func original(m:MeshInstance3D)->void:
 changed.append({"node":m,"transform":m.transform,"override":m.material_override,"mesh":m.mesh,"active":m.get_active_material(0)})
func make_mats(h:Node3D)->bool:
 var src:StandardMaterial3D=h.mats.stone
 slab=src.duplicate() as StandardMaterial3D
 for p in ["diffuse.png","nor_gl.png","rough.png"]:
  if not ResourceLoader.exists(BASE+p):return reject("exact paired photo derivative missing "+p)
 slab.albedo_texture=load(BASE+"diffuse.png");slab.normal_texture=load(BASE+"nor_gl.png");slab.roughness_texture=load(BASE+"rough.png")
 slab.albedo_color=Color.WHITE;slab.normal_enabled=true;slab.normal_scale=.085;slab.roughness=.56
 slab.ao_enabled=false;slab.ao_texture=null;slab.uv1_scale=Vector3.ONE/1.5;slab.uv1_triplanar=true;slab.uv1_world_triplanar=true
 slab.clearcoat_enabled=true;slab.clearcoat=.18;slab.clearcoat_roughness=.24
 splash=src.duplicate() as StandardMaterial3D;splash.albedo_color=Color.WHITE;splash.normal_scale=.19;splash.roughness=.68;splash.uv1_scale=Vector3.ONE/1.5
 # Original photo tile grout remains appropriate only on vertical backsplash.
 steel=h.mats.steel.duplicate() as StandardMaterial3D
 steel.albedo_color=Color(.62,.62,.62);steel.roughness=.39;steel.metallic=.88;steel.metallic_specular=.5;steel.anisotropy_enabled=true;steel.anisotropy=.32
 kick=StandardMaterial3D.new();kick.albedo_color=Color("#33332f");kick.roughness=.62;kick.metallic=.08
 return true
func select(h:Node3D)->bool:
 house=h;proof={"cabinets":[],"slab_count":0,"fronts_adjusted":0,"steel_count":0,"added_visuals":[],"source_collision_untouched":true}
 if not make_mats(h):return false
 for id in IDS:
  var root:Node3D=h.interior.get_node_or_null(NodePath(id)) as Node3D;var row:Dictionary=h.source_row_a100(id)
  if not root or row.is_empty():return reject("exact source cabinet "+id)
  var sid:bool=id=="kitchen-counter";var east:bool=id.ends_with("east")
  var expected:Vector3=Vector3(row.w*.94,.73,row.d) if sid else Vector3(row.w*.97,row.h-.07,row.d*.96)
  var body:MeshInstance3D=null;var tops:Array=[];var fronts:Array=[]
  for m:MeshInstance3D in root.find_children("*","MeshInstance3D",false,false):
   var mat:=m.get_active_material(0);var a:=bounds(m)
   if mat==h.mats.timber and a.size.distance_to(expected)<.004 and absf(a.position.y)<.003:
    if body:return reject("ambiguous case "+id)
    body=m
   elif mat==h.mats.stone and absf(a.size.y-.045)<.003:tops.append(m)
   elif mat==h.mats.wood:fronts.append(m)
  if not body or tops.size()!=(4 if sid else 1) or fronts.size()!=(4 if sid else (1 if east else ceili(float(row.w)/.55))):return reject("cabinet roles "+id+" body="+str(body)+" tops="+str(tops.size())+" fronts="+str(fronts.size()))
  var a:=bounds(body);var top_y:float=a.end.y
  original(body);body.scale.y*= (a.size.y-.10)/a.size.y;body.position.y+=.05
  var b:=bounds(body)
  if absf(b.position.y-.10)>.004 or absf(b.end.y-top_y)>.004:return reject("case trim envelope "+id)
  var size:=Vector3(a.size.x,.1005,a.size.z);var p:=Vector3(a.get_center().x,.05025,a.get_center().z)
  if sid:size.x-=.056;p.x-=.028
  elif east:size.x-=.056;p.x+=.028
  else:size.z-=.056;p.z+=.028
  var base:=cube(root,"S31 recessed 56mm plinth",size,p,kick)
  if not a.grow(.001).encloses(bounds(base)):return reject("plinth beyond existing case "+id)
  for m:MeshInstance3D in tops:
   original(m);m.material_override=slab;proof.slab_count+=1
  for m:MeshInstance3D in fronts:
   var q:=bounds(m)
   if q.position.y<.12:
    original(m);m.scale.y*= (q.end.y-.12)/q.size.y;m.position.y+=(.12-q.position.y)*.5
    var c:=bounds(m)
    if absf(c.position.y-.12)>.003 or absf(c.end.y-q.end.y)>.003 or not q.grow(.001).encloses(c):return reject("door envelope "+id)
    proof.fronts_adjusted+=1
  # Keep the source working surface and sink aperture unchanged; fill the
  # exposed rail only below the top, on the cabinet front, clear of bowl.
  var rail_size:Vector3
  var rail_pos:Vector3
  if sid:
   rail_size=Vector3(.032,.037,row.d*.965);rail_pos=Vector3(float(row.w)*.5-.020,.845,0.)
  elif east:
   rail_size=Vector3(.019,.021,row.d*.94);rail_pos=Vector3(-float(row.w)*.5+.018,float(row.h)-.057,0.)
  else:
   rail_size=Vector3(row.w*.94,.021,.019);rail_pos=Vector3(0.,float(row.h)-.057,-float(row.d)*.5+.018)
  var rail:=cube(root,"S31 fitted upper rail",rail_size,rail_pos,h.mats.timber)
  # In the exact existing furniture support envelope, no collision bodies.
  var limit:=AABB(Vector3(-row.w*.5-.001,0.,-row.d*.5-.001),Vector3(row.w+.002,row.h+.02,row.d+.002))
  if not limit.encloses(bounds(rail)):return reject("rail envelope "+id)
  proof.cabinets.append({"id":id,"case_original":str(a),"case_new":str(b),"plinth":str(bounds(base)),"rail":str(bounds(rail)),"setback_m":.056,"tops":tops.size(),"source_anchor":str(h.anchor_a100(id).position)})
 var sink:Node3D=h.interior.get_node_or_null("kitchen-sink") as Node3D
 if not sink:return reject("actual source sink")
 for m:MeshInstance3D in sink.find_children("*","MeshInstance3D",true,false):
  if m.get_active_material(0)==h.mats.steel:original(m);m.material_override=steel;proof.steel_count+=1
 if proof.steel_count<3 or proof.slab_count!=6:return reject("exact six slab pieces and actual metal sink required")
 # L-shaped continuous backsplash follows actual south AND east working-wall
 # edges. Lower edge overlaps countertop elevation from behind by .115m,
 # not an isolated floating panel; both faces have 8mm physical tile thickness.
 var world:=h.get_world_3d();var wall_bodies:Array=[]
 for x in [8.84,9.60,10.35]:
  for y in [1.24,1.85]:
   var o:Vector3=h.to_global(h.at(x,12.67,h.floor_y+y));var e:Vector3=h.to_global(h.at(x,12.86,h.floor_y+y))
   var hit:Dictionary=world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o,e,1))
   if hit.is_empty() or absf(h.to_local(hit.position).z-(12.735-9.))>.004:return reject("actual south splash wall ray "+str([x,y,hit]))
   wall_bodies.append(str(hit.collider.get_path()))
 for z in [11.46,12.10,12.65]:
  for y in [1.24,1.85]:
   var o:Vector3=h.to_global(h.at(10.60,z,h.floor_y+y));var e:Vector3=h.to_global(h.at(10.76,z,h.floor_y+y))
   var hit:Dictionary=world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o,e,1))
   if hit.is_empty() or absf(h.to_local(hit.position).x-(10.635-7.5))>.004:return reject("actual east splash wall ray "+str([z,y,hit]))
   wall_bodies.append(str(hit.collider.get_path()))
 var south:=cube(h.interior,"S31R2 continuous south fitted backsplash",Vector3(1.883,1.073,.008),h.at(9.6915,12.7305,1.4765),splash)
 # Right end joins east wall tile rear; 0.5mm clean corner reveal.
 var east:=cube(h.interior,"S31R2 continuous east fitted return",Vector3(.008,1.073,1.326),h.at(10.6305,12.063,1.4765),splash)
 proof.backdrop={"south_bounds":str(bounds(south)),"east_bounds":str(bounds(east)),"actual_wall_rays":wall_bodies,"thickness_m":.008,"bottom_m":.94,"top_m":2.013,"counter_height_m":1.055,"no_new_collision":true,"l_shaped_continuous":true}
 for n:MeshInstance3D in added:proof.added_visuals.append({"path":str(n.get_path()),"bounds":str(bounds(n))})
 proof.changed_meshes=changed.size();proof.new_visuals=added.size()
 return true
func restore()->bool:
 for c in changed:
  var m:MeshInstance3D=c.node;m.transform=c.transform;m.material_override=c.override
  if m.mesh!=c.mesh or m.transform!=c.transform or m.get_active_material(0)!=c.active:return reject("source exact restore")
 for n in added:
  if not is_instance_valid(n):return reject("candidate node missing")
  n.get_parent().remove_child(n);n.free()
 return true
