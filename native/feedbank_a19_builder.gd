extends Node3D
class_name FeedBankA19Builder
## Isolated canonical grain warehouse, 175,132, 10x20m. Conceptual gameplay not engineering.
const ROOT:="res://assets/generated/"
var ledger:=FeedBankA19Ledger.sample()
var shutter:WorkshopA17Shutter
var ports:Dictionary={}
var gauges:Dictionary={}
var sack_batches:Dictionary={}
var sack_colliders:Dictionary={}
var mats:Dictionary={}
var placements:Array=[]
var rendered:bool
var estate_mode:bool=false
var architecture:=Node3D.new()
var storage:=Node3D.new()
var props:=Node3D.new()
func plain(c:Color,r:float=.8,m:float=0)->StandardMaterial3D:
 var mat:=StandardMaterial3D.new();mat.albedo_color=c;mat.roughness=r;mat.metallic=m;return mat
func photo(c:Color,d:String,n:String,scale:float)->StandardMaterial3D:
 var a:=plain(c,.87);a.albedo_texture=load(ROOT+d);a.normal_enabled=true;a.normal_texture=load(ROOT+n);a.normal_scale=.42;a.uv1_triplanar=true;a.uv1_world_triplanar=true;a.uv1_scale=Vector3.ONE*scale;a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;return a
func build(has_render:bool)->void:
 rendered=has_render
 architecture.name="GrainWarehouseShell";storage.name="GrainStorage";props.name="SacksAndPallets";add_child(architecture);add_child(storage);add_child(props)
 mats["concrete"]=photo(Color("#b9b8af"),"crop-a16/concrete-neutral.jpg","crop-a16/concrete_floor-nor_gl.jpg",.58)
 mats["gravel"]=photo(Color("#b6b4a4"),"crop-a16/gravel_ground_01-diffuse.jpg","crop-a16/gravel_ground_01-nor_gl.jpg",.36)
 mats["steel"]=plain(Color("#88938c"),.65,.55);mats["dark"]=plain(Color("#35433d"),.72,.40);mats["yellow"]=plain(Color("#bfa043"),.84)
 var rib:=photo(Color("#bcc0b8"),"workshop-a17/materials/corrugated_iron-diffuse.jpg","workshop-a17/materials/corrugated_iron-nor_gl.jpg",.85);rib.metallic=.42;rib.roughness=.68;mats["rib"]=rib
 if not estate_mode:box(architecture,Vector3(32,.12,38),Vector3(0,-.06,0),mats.gravel,true)
 else:box(architecture,Vector3(9.8,.025,2.5),Vector3(0,.013,11.25),mats.gravel,false)
 box(architecture,Vector3(10,.14,20),Vector3(0,.07,0),mats.concrete,true)
 # A shallow ramp with proper continuous collider.
 ramp(architecture,Vector3(-2.2,.14,10),Vector3(2.2,.14,10),Vector3(2.2,.001,10.8),Vector3(-2.2,.001,10.8))
 for x in [-5.,5.]:
  box(architecture,Vector3(.15,4.9,20),Vector3(x,2.59,0),mats.rib,true)
  for z in range(-10,11,4):
   box(architecture,Vector3(.18,4.9,.18),Vector3(x*.97,2.59,z),mats.dark)
   beam(architecture,Vector3(x*.97,5.04,z),Vector3(0,6.2,z),.14,mats.dark)
  box(architecture,Vector3(.16,.20,20.8),Vector3(x,4.98,0),mats.dark)
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;var ribmesh:=BoxMesh.new();ribmesh.size=Vector3(.045,4.78,.033);ribmesh.material=mats.steel;mm.mesh=ribmesh;mm.instance_count=132
  var ribs:=MultiMeshInstance3D.new();ribs.multimesh=mm;architecture.add_child(ribs)
  for i in range(132):mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x+signf(x)*.080,2.58,-9.90+i*.15)))
  for z in [-8.,8.]:beam(architecture,Vector3(x*.965,.20,z-1.8),Vector3(x*.965,4.92,z+1.8),.055,mats.dark)
 box(architecture,Vector3(10,4.9,.15),Vector3(0,2.59,-10),mats.rib,true)
 for x in [-3.64,3.64]:box(architecture,Vector3(2.72,4.9,.15),Vector3(x,2.59,10),mats.rib,true)
 box(architecture,Vector3(4.56,1.48,.16),Vector3(0,4.30,10),mats.rib,true)
 shutter=WorkshopA17Shutter.new();shutter.position=Vector3(0,.14,10.06);architecture.add_child(shutter)
 for s in [-1.,1.]:
  var n:=box(architecture,Vector3(5.68,.09,21.3),Vector3(s*2.75,5.66,0),mats.rib);n.rotation.z=-s*atan2(1.18,5.5)
 for z in [-10.,10.]:
  var p:=PackedVector3Array([Vector3(-5,5.04,z),Vector3(5,5.04,z),Vector3(0,6.19,z)]);var su:=SurfaceTool.new();su.begin(Mesh.PRIMITIVE_TRIANGLES);su.set_material(mats.rib)
  for v in p:su.add_vertex(v)
  su.generate_normals();var n:=MeshInstance3D.new();n.mesh=su.commit();architecture.add_child(n)
  if estate_mode:
   var gable:=mats.rib.duplicate() as StandardMaterial3D;gable.cull_mode=BaseMaterial3D.CULL_DISABLED;n.material_override=gable
 for z in [-10.,-6.,-2.,2.,6.,10.]:
  if estate_mode:beam(architecture,Vector3(-4.85,4.99,z),Vector3(4.85,4.99,z),.105,mats.dark)
 # Two separated lines of sealed, nominal bulk cells. No physical grain loading assumed.
 for i in range(3):
  add_bin("rice-%d"%(i+1),-3.37,-5.65+i*4.1,-1.)
  add_bin("maize-%d"%(i+1),3.37,-5.65+i*4.1,1.)
 for k in ["rice","maize"]:
  var s:float=-1. if k=="rice" else 1.
  add_staging("receive-"+k,Vector3(s*3.4,.14,7.15),80)
  add_staging("out-"+k,Vector3(s*3.4,.14,8.82),40)
  label(storage,("RICE" if k=="rice" else "MAIZE")+" / RECEIVING",Vector3(s*3.4,2.35,6.3),0,.005)
 label(architecture,"ELY FARM  /  GRAIN BANK",Vector3(0,4.42,10.11),0,.007)
 label(storage,"RICE  |  CONTROLLED STORAGE",Vector3(-3.5,3.92,-9.84),0,.005)
 label(storage,"MAIZE  |  CONTROLLED STORAGE",Vector3(3.5,3.92,-9.84),0,.005)
 for x in [-2.10,2.10]:box(architecture,Vector3(.07,.005,18.7),Vector3(x,.144,0),mats.yellow)
 # Ceiling-mounted industrial luminaires, real light sources limited to four.
 for z in [-7.5,-2.5,2.5,7.5]:
  box(architecture,Vector3(.34,.09,1.30),Vector3(0,4.68,z),mats.steel)
  if rendered:
   var light:=OmniLight3D.new();light.position=Vector3(0,4.52,z);light.omni_range=7.2;light.light_color=Color("#e9f1df");light.light_energy=.62;architecture.add_child(light)
 ledger.changed.connect(refresh);refresh()
func label(p:Node3D,t:String,pos:Vector3,rot:float,px:float=.003)->Label3D:
 var l:=Label3D.new();l.text=t;l.font_size=56;l.pixel_size=px;l.double_sided=false;l.outline_size=5;l.modulate=Color("#eef2e7");l.position=pos;l.rotation.y=rot;p.add_child(l);return l
func box(p:Node3D,s:Vector3,pos:Vector3,mat:Material,collision:bool=false)->MeshInstance3D:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=s;n.mesh=b;n.material_override=mat;n.position=pos;p.add_child(n)
 if collision:
  var body:=StaticBody3D.new();body.position=pos;var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=s;c.shape=shape;body.add_child(c);p.add_child(body)
 return n
func beam(p:Node3D,a:Vector3,b:Vector3,width:float,mat:Material)->void:
 var v:=b-a;var n:=box(p,Vector3(width,width,v.length()),(a+b)*.5,mat);n.look_at(p.to_global(b),Vector3.UP)
func ramp(p:Node3D,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mats.concrete)
 for pt in [a,b,c,a,c,d]:st.add_vertex(pt)
 st.generate_normals();var n:=MeshInstance3D.new();n.mesh=st.commit();p.add_child(n);n.create_trimesh_collision()
func add_bin(id:String,x:float,z:float,s:float)->void:
 var node:=Node3D.new();node.name=id;storage.add_child(node);node.position=Vector3(x,.14,z)
 # Closed steel panel storage with external ribs and integral low service base.
 var skin:Material=mats.steel
 if estate_mode:
  var panel:=mats.rib.duplicate() as StandardMaterial3D;panel.albedo_color=Color("#a8ada9");panel.roughness=.63;panel.metallic=.38;panel.normal_scale=.20;skin=panel
 box(node,Vector3(2.38,2.60,3.85),Vector3(0,2.09,0),skin,true)
 # Visible converging hopper, feet, and outlet spout at actual scale; still conceptual.
 var hopper:=SurfaceTool.new();hopper.begin(Mesh.PRIMITIVE_TRIANGLES);hopper.set_material(mats.steel)
 var upper:=[Vector3(-1.18,.79,-1.91),Vector3(1.18,.79,-1.91),Vector3(1.18,.79,1.91),Vector3(-1.18,.79,1.91)]
 var lower:=[Vector3(-.34,.27,-.60),Vector3(.34,.27,-.60),Vector3(.34,.27,.60),Vector3(-.34,.27,.60)]
 for i in range(4):
  for v in [upper[i],lower[i],lower[(i+1)%4],upper[i],lower[(i+1)%4],upper[(i+1)%4]]:hopper.add_vertex(v)
 hopper.generate_normals();var cone:=MeshInstance3D.new();cone.mesh=hopper.commit();node.add_child(cone)
 for xx in [-1.08,1.08]:
  for zz in [-1.70,1.70]:
   box(node,Vector3(.14,.79,.14),Vector3(xx,.395,zz),mats.dark)
   box(node,Vector3(.25,.045,.25),Vector3(xx,.022,zz),mats.dark)
 box(node,Vector3(.75,.24,1.30),Vector3(0,.17,0),mats.dark)
 box(node,Vector3(2.38,.65,3.85),Vector3(0,.465,0),mats.dark,true).hide()
 box(node,Vector3(2.49,.10,3.95),Vector3(0,3.44,0),mats.dark)
 box(node,Vector3(2.48,.10,3.95),Vector3(0,.80,0),mats.dark)
 for xx in [-1.20,1.20]:
  for zz in [-1.89,-.95,0.,.95,1.89]:box(node,Vector3(.085,2.65,.075),Vector3(xx,2.09,zz),mats.dark)
  for yy in [.82,1.48,2.37,3.30]:box(node,Vector3(.085,.065,3.85),Vector3(xx,yy,0),mats.dark)
 for zz in [-1.94,1.94]:
  for yy in [.82,1.48,2.37,3.30]:box(node,Vector3(2.38,.07,.085),Vector3(0,yy,zz),mats.dark)
 var face:float=-s*1.27;var rot:float=-s*PI*.5
 label(node,id.to_upper()+"  /  20,000 kg",Vector3(face,2.94,0),rot,.0032)
 # The gauge is an external electronic level indicator, not a visible cutaway.
 box(node,Vector3(.04,1.31,.18),Vector3(face,2.0,-.82),mats.dark)
 var bar:=box(node,Vector3(.05,1.0,.12),Vector3(face-s*.025,1.85,-.82),plain(Color("#78b477"),.7));gauges[id]=bar
 for deposit in [true,false]:
  var port:=FeedBankA19Port.new();port.configure(ledger,id,deposit);port.position=Vector3(face-s*.045,1.23,.48 if deposit else -.48);port.rotation.y=rot;node.add_child(port);ports[id+("-in" if deposit else "-out")]=port
 placements.append({"store":id,"center":[x,z],"dimensions_m":[2.38,3.15,3.85],"nominal_capacity_kg":ledger.capacity(id)})
func source_mesh(asset:String,lod:int)->Array:
 var sc:=load(ROOT+"feedbank-a19/"+asset+"-lod"+str(lod)+".glb") as PackedScene
 if sc==null:return []
 var n:=sc.instantiate();var ms:=n.find_children("*","MeshInstance3D",true,false);var result:Array=[]
 for obj in ms:
  if obj.mesh:
   for i in range(obj.mesh.get_surface_count()):
    var mat:=obj.mesh.surface_get_material(i) as StandardMaterial3D
    if mat:mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   result.append(obj.mesh)
 n.free();return result
func add_staging(id:String,pos:Vector3,max_bags:int)->void:
 var base:=Node3D.new();base.name=id;props.add_child(base);base.position=pos
 var pallets:int=2 if max_bags>40 else 1
 var batches:Array=[];var colliders:Array=[]
 var pallet_mesh:Array=source_mesh("pallet",1) if rendered else []
 var sack_mesh:Array=source_mesh("sack",1) if rendered else []
 for p in range(pallets):
  var pallet:=Node3D.new();base.add_child(pallet);pallet.position.x=(float(p)-.5)*1.25 if pallets==2 else 0.
  box(pallet,Vector3(1.20,.17,.82),Vector3(0,.085,0),mats.dark,true).hide()
  var body:=StaticBody3D.new();body.collision_layer=1;pallet.add_child(body);var shape:=BoxShape3D.new();shape.size=Vector3(1.20,.01,.81);var c:=CollisionShape3D.new();c.shape=shape;body.add_child(c);colliders.append(c)
  if rendered:
   for m in pallet_mesh:
    var n:=MeshInstance3D.new();n.mesh=m;pallet.add_child(n)
   for mesh in sack_mesh:
    var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=40;var n:=MultiMeshInstance3D.new();n.multimesh=mm;pallet.add_child(n)
    for i in range(mm.instance_count):
     var layer:=i/4;var row:=i%4;var origin:=Vector3(-.29+float(row%2)*.58,.17+float(layer)*.19,-.18+float(row/2)*.36);mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,.035 if row%2==0 else -.025),origin))
    batches.append({"mm":mm,"pallet":p})
 sack_batches[id]=batches;sack_colliders[id]=colliders
 var l:=label(base,"",Vector3(0,1.60,.47),0,.0025);l.name="StockLabel";gauges[id]=l
 placements.append({"staging":id,"center":[pos.x,pos.z],"capacity_kg":ledger.capacity(id),"visual_bags_max":max_bags,"pallets":pallets})
func refresh()->void:
 for id in gauges:
  var n:Node3D=gauges[id];var kg:=ledger.mass(id)
  if n is Label3D:n.text="%s\n%d kg  /  %d bags"%[id.to_upper(),kg,kg/25]
  else:
   var f:=float(kg)/maxf(1,ledger.capacity(id));n.scale.y=maxf(.01,f);n.position.y=1.35+.5*f
 for id in sack_colliders:
  var cs:Array=sack_colliders[id];var total:int=ledger.mass(id)/25
  for p in range(cs.size()):
   var count:int=mini(40,(total+cs.size()-1-p)/cs.size())
   var c:CollisionShape3D=cs[p];var bs:BoxShape3D=c.shape;var h:float=ceilf(float(count)/4.)*.19
   bs.size=Vector3(1.20,maxf(.01,h),.81);c.position.y=.17+h*.5;c.set_deferred("disabled",count==0)
 for id in sack_batches:
  var total:int=ledger.mass(id)/25;var pallets:int=sack_colliders[id].size()
  for r in sack_batches[id]:
   var mm:MultiMesh=r.mm;mm.visible_instance_count=mini(mm.instance_count,(total+pallets-1-int(r.pallet))/pallets)
