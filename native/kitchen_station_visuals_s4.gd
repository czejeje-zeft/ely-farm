extends Node3D
## Source-compatible physical culinary work objects on actual A15 furniture.
## No change to A55 walls, material palette, furniture collisions or room layout.
var house:HouseA15Builder
var engine:SimKitchenJobsS4
var mats:Dictionary={}
var jar_fills:Dictionary={}
var bread:Array[Node3D]=[]
var rice_bowl:Node3D
var rice_fill:Node3D
var rice_grains:MultiMeshInstance3D
var omelette:Node3D
var mixer_dough:Node3D
var proof_dough:Node3D
var stove_indicator:MeshInstance3D
var oven_indicator:MeshInstance3D
var stove_material:StandardMaterial3D
var oven_material:StandardMaterial3D
var actual_stove_top:float=0.
var shelf_levels:Array[float]=[]
func plain(c:Color,rough:float=.74,metal:float=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=rough;m.metallic=metal;return m
func box(root:Node3D,s:Vector3,p:Vector3,m:Material)->MeshInstance3D:
 var mesh:=BoxMesh.new();mesh.size=s;var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;n.position=p;root.add_child(n);return n
func cylinder(root:Node3D,r:float,h:float,p:Vector3,m:Material,seg:int=32)->MeshInstance3D:
 var mesh:=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=h;mesh.radial_segments=seg;mesh.rings=0;var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;n.position=p;root.add_child(n);return n
func sphere(root:Node3D,p:Vector3,s:Vector3,m:Material)->MeshInstance3D:
 var mesh:=SphereMesh.new();mesh.radius=1.;mesh.height=2.;mesh.radial_segments=24;mesh.rings=12;var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=m;n.position=p;n.scale=s;root.add_child(n);return n
func lathe(root:Node3D,profile:Array[Vector2],p:Vector3,m:Material)->MeshInstance3D:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(m);var seg:int=32
 for i in range(profile.size()-1):
  for j in range(seg):
   var aa:=float(j)*TAU/seg;var bb:=float(j+1)*TAU/seg;var a:=profile[i];var b:=profile[i+1]
   var p0:=Vector3(cos(aa)*a.x,a.y,sin(aa)*a.x);var p1:=Vector3(cos(bb)*a.x,a.y,sin(bb)*a.x);var p2:=Vector3(cos(bb)*b.x,b.y,sin(bb)*b.x);var p3:=Vector3(cos(aa)*b.x,b.y,sin(aa)*b.x)
   for pt in [p0,p1,p2,p0,p2,p3]:st.add_vertex(pt)
 st.generate_normals();st.index();var n:=MeshInstance3D.new();n.mesh=st.commit();n.position=p;root.add_child(n);return n
func surface_top(asset:String,plan:Vector2)->float:
 # Actual source mesh AABB, not guessed stove height. Existing source meshes
 # remain accessible even if A53 static batching hid original draw instances.
 var best:float=-INF;var found:int=0
 for node in house.interior.find_children("*","MeshInstance3D",true,false):
  var mi:=node as MeshInstance3D
  if not mi.mesh:continue
  var path:=str(mi.get_path()).to_lower()+mi.mesh.resource_path.to_lower()
  if not asset in path:continue
  var b:AABB=(house.global_transform.affine_inverse()*mi.global_transform)*mi.get_aabb();var c:=house.at(plan.x,plan.y)
  if absf(b.get_center().x-c.x)>1.1 or absf(b.get_center().z-c.z)>1.1:continue
  best=maxf(best,b.end.y);found+=1
 assert(found>0 and best>.70 and best<1.30,"actual source stove bounds not resolved")
 return best
func jar(id:String,location:Vector3,fill_color:Color,zone:String,cap_qty:int)->void:
 var n:=Node3D.new();n.position=location;add_child(n)
 var glass:=mats.glass as StandardMaterial3D
 lathe(n,[Vector2(.062,0),Vector2(.071,.009),Vector2(.071,.19),Vector2(.060,.207),Vector2(.053,.207),Vector2(.063,.188),Vector2(.063,.012),Vector2(.055,.009)],Vector3.ZERO,glass)
 cylinder(n,.063,.018,Vector3(0,.211,0),mats["steel-dark"])
 var fill:=cylinder(n,.060,.185,Vector3(0,.102,0),plain(fill_color,.91))
 jar_fills[id]={"mesh":fill,"zone":zone,"item":id,"max":cap_qty}
 # Real small paper label on accessible side of the actual rack shelf.
 box(n,Vector3(.003,.065,.102),Vector3(.072,.095,0),mats.paper)
 var l:=Label3D.new();l.text=id.to_upper();l.font_size=32;l.pixel_size=.0010;l.modulate=Color("#343b34");l.position=Vector3(.074,.095,0);l.rotation.y=PI*.5;l.double_sided=false;l.outline_size=0;n.add_child(l)
func bread_roll(p:Vector3,index:int)->Node3D:
 var n:=Node3D.new();n.position=p;add_child(n)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(mats.bread)
 var vertices:=PackedVector3Array();var colors:=PackedColorArray();var h:int=12;var w:int=24
 for i in range(h+1):
  var theta:=PI*float(i)/h
  for j in range(w+1):
   var phi:=TAU*float(j)/w;var ripple:=1.+.026*sin(phi*9.+float(index))*sin(theta*6.)+.017*cos(phi*13.-theta*4.)
   var x:=.060*sin(theta)*cos(phi)*ripple;var z:=.045*sin(theta)*sin(phi)*ripple;var y:=.038*cos(theta)*ripple
   # Score a shallow seam across the actual baked crust, not a painted stripe.
   if y>.014 and absf(z)<.0035:y-=.0035
   vertices.append(Vector3(x,maxf(-.032,y)+.031,z));var shade:=clampf(.68+.28*cos(theta)+.045*sin(phi*8.+theta*9.),.35,1.)
   colors.append(Color(.69*shade,.34*shade,.11*shade,1.))
 for i in range(h):
  for j in range(w):
   var a:=i*(w+1)+j;var b:=a+w+1
   for k in [a,b,a+1,a+1,b,b+1]:st.set_color(colors[k]);st.add_vertex(vertices[k])
 st.generate_normals();st.index();var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();n.add_child(mesh);return n
func build(h:HouseA15Builder,processor:SimKitchenJobsS4)->Dictionary:
 house=h;engine=processor
 mats={"steel":plain(Color("#b7c2c4"),.34,.72),"steel-dark":plain(Color("#485753"),.55,.55),"wood":house.mats.timber,"paper":plain(Color("#e7e1c9"),.96),"cream":plain(Color("#f0e9d6"),.79),"rice":plain(Color("#eee8cf"),.88),"egg":plain(Color("#daae54"),.66),"tray":plain(Color("#444c48"),.58,.52),"dough":plain(Color("#ddc99b"),.88),"black":plain(Color("#2a302c"),.70)}
 var gl:=plain(Color(.86,.92,.90,.18),.12,.0);gl.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;gl.cull_mode=BaseMaterial3D.CULL_DISABLED;mats.glass=gl
 var crust:=plain(Color.WHITE,.86);crust.vertex_color_use_as_albedo=true;mats.bread=crust
 stove_material=plain(Color("#58635b"),.45);oven_material=plain(Color("#58635b"),.45)
 stove_material.emission_enabled=true;oven_material.emission_enabled=true
 # Actual existing stove top source height measured from imported geometry.
 actual_stove_top=surface_top("stovetop",Vector2(9.95,12.73))
 var pot:=Node3D.new();pot.name="PhysicalRicePot";pot.position=house.at(9.95,12.64,actual_stove_top+.006);add_child(pot)
 lathe(pot,[Vector2(.065,0),Vector2(.105,.008),Vector2(.125,.025),Vector2(.138,.132),Vector2(.138,.145),Vector2(.131,.145),Vector2(.120,.038),Vector2(.095,.017),Vector2(.064,.017)],Vector3.ZERO,mats.steel)
 cylinder(pot,.102,.009,Vector3(0,.018,0),mats.steel)
 for sign in [-1.,1.]:
  box(pot,Vector3(.040,.027,.10),Vector3(sign*.153,.105,0),mats["steel-dark"]);box(pot,Vector3(.036,.032,.063),Vector3(sign*.181,.105,0),mats.black)
 cylinder(pot,.125,.013,Vector3(0,.148,0),mats.steel);sphere(pot,Vector3(0,.171,0),Vector3(.034,.021,.034),mats.black)
 stove_indicator=box(self,Vector3(.062,.024,.018),house.at(9.95,12.365,actual_stove_top+.015),stove_material)
 # Board/rice bowl/egg plate sit on the real west kitchen counter clear of sink.
 var top:float=house.floor_y+.015+.89+.0225
 box(self,Vector3(.40,.026,.36),house.at(7.34,11.45,top+.013),mats.wood)
 rice_bowl=Node3D.new();rice_bowl.position=house.at(7.34,11.94,top+.006);add_child(rice_bowl)
 lathe(rice_bowl,[Vector2(.050,0),Vector2(.075,.015),Vector2(.111,.055),Vector2(.125,.071),Vector2(.118,.075),Vector2(.103,.050),Vector2(.058,.012)],Vector3.ZERO,mats.cream)
 rice_fill=Node3D.new();rice_fill.position=Vector3(0,.051,0);rice_bowl.add_child(rice_fill)
 sphere(rice_fill,Vector3.ZERO,Vector3(.101,.025,.101),mats.rice)
 var rng:=RandomNumberGenerator.new();rng.seed=413
 var grain_mesh:=SphereMesh.new();grain_mesh.radius=1.;grain_mesh.height=2.;grain_mesh.radial_segments=8;grain_mesh.rings=4;grain_mesh.material=mats.rice
 var grain_mm:=MultiMesh.new();grain_mm.transform_format=MultiMesh.TRANSFORM_3D;grain_mm.mesh=grain_mesh;grain_mm.use_colors=true;grain_mm.instance_count=460;rice_grains=MultiMeshInstance3D.new();rice_grains.multimesh=grain_mm;rice_fill.add_child(rice_grains);var grain_mat:=plain(Color.WHITE,.86);grain_mat.vertex_color_use_as_albedo=true;grain_mesh.material=grain_mat
 for i in range(460):
  var rad:=sqrt(rng.randf())*.097;var theta:=rng.randf()*TAU;var pos:=Vector3(cos(theta)*rad,.002+sqrt(maxf(0.,1.-pow(rad/.101,2.)))*.025,sin(theta)*rad);var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(rng.randf_range(.0034,.0048),.0018,rng.randf_range(.0015,.0020)));grain_mm.set_instance_transform(i,Transform3D(basis,pos));grain_mm.set_instance_color(i,Color(1.,rng.randf_range(.93,.99),rng.randf_range(.80,.93)))
 # Same serving dish holds alternate omelette product, not simulated mass.
 omelette=Node3D.new();omelette.position=house.at(7.34,11.45,top+.032);add_child(omelette)
 lathe(omelette,[Vector2(.07,0),Vector2(.13,.012),Vector2(.145,.025),Vector2(.14,.03),Vector2(.105,.024),Vector2(.07,.008)],Vector3.ZERO,mats.cream)
 sphere(omelette,Vector3(0,.036,0),Vector3(.100,.012,.085),mats.egg)
 # Existing bakery mixer bowl actual source y=.93 above room's floor.
 mixer_dough=Node3D.new();mixer_dough.position=house.at(11.14,9.39,house.floor_y+.015+.93+.155);add_child(mixer_dough);sphere(mixer_dough,Vector3.ZERO,Vector3(.115,.054,.11),mats.dough)
 proof_dough=Node3D.new();proof_dough.position=house.at(12.02,9.41,house.floor_y+.015+.92);add_child(proof_dough)
 lathe(proof_dough,[Vector2(.07,0),Vector2(.115,.025),Vector2(.153,.09),Vector2(.159,.11),Vector2(.151,.11),Vector2(.105,.025),Vector2(.065,.013)],Vector3.ZERO,mats.steel)
 sphere(proof_dough,Vector3(0,.090,0),Vector3(.127,.065,.123),mats.dough)
 oven_indicator=box(self,Vector3(.070,.035,.012),house.at(13.24,10.68,house.floor_y+.015+1.28),oven_material)
 # Existing rack is source Poly Haven model. Its measured shelf surfaces are
 # at source y .43/.92/1.41/1.90m, uniform fit .70/.915; honor exact surface
 # heights rather than floating generic food objects.
 var fit:float=.70/.915;for y in [.43,.92,1.41,1.90]:shelf_levels.append(house.floor_y+.015+float(y)*fit+.003)
 jar("flour",house.at(10.88,12.14,shelf_levels[1]),Color("#ded7bf"),"bakery-rack",2000)
 jar("sugar",house.at(10.88,12.43,shelf_levels[1]),Color("#e5e2d5"),"bakery-rack",500)
 jar("yeast",house.at(10.88,12.14,shelf_levels[2]),Color("#ba9971"),"bakery-rack",80)
 jar("salt",house.at(10.88,12.43,shelf_levels[2]),Color("#e5ece2"),"bakery-rack",100)
 box(self,Vector3(.36,.020,.52),house.at(10.88,12.30,shelf_levels[3]+.010),mats.tray)
 for i in range(6):bread.append(bread_roll(house.at(10.88+(float(i%2)-.5)*.15,12.30+(floori(float(i)/2.)-1)*.145,shelf_levels[3]+.023),i))
 refresh()
 return {"actual_stove_top_y":actual_stove_top,"rack_shelf_y":shelf_levels,"source_rack_fit":fit,"physical_bread_roll_models":bread.size(),"actual_house_furniture_preserved":true,"new_colliders":0,"no_a55_material_change":true}
func refresh()->void:
 for id in jar_fills:
  var r:Dictionary=jar_fills[id];var ratio:=clampf(float(engine.ledger.stock(r.zone,r.item))/float(r.max),0.,1.);var n:MeshInstance3D=r.mesh;n.visible=ratio>.001;n.scale.y=maxf(.02,ratio);n.position.y=.01+.185*ratio*.5
 var rice_qty:int=engine.ledger.stock("kitchen-output","cooked-rice");rice_bowl.visible=rice_qty>0;var rice_ratio:=clampf(float(rice_qty)/350.,.10,1.);rice_fill.scale=Vector3(pow(rice_ratio,.39),pow(rice_ratio,.30),pow(rice_ratio,.39));omelette.visible=engine.ledger.stock("kitchen-output","omelette")>0
 mixer_dough.visible=engine.jobs.has("bakery-mixer") or engine.ledger.stock("bakery-prep","mixed-dough")>0
 proof_dough.visible=engine.jobs.has("bakery-bench") or engine.ledger.stock("bakery-prep","proofed-dough")>0
 stove_material.emission=Color("#ef883e") if str(engine.progress("kitchen-stove").status)=="running" else Color("#415b49");stove_material.emission_energy_multiplier=.8 if str(engine.progress("kitchen-stove").status)=="running" else .08
 oven_material.emission=Color("#ef883e") if str(engine.progress("bakery-oven").status)=="running" else Color("#415b49");oven_material.emission_energy_multiplier=.8 if str(engine.progress("bakery-oven").status)=="running" else .08
 var qty:int=engine.ledger.stock("bakery-output","bread-roll")
 for i in range(bread.size()):bread[i].visible=i<qty
