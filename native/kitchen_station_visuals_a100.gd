extends "res://kitchen_station_visuals_s4.gd"
# R2 physical food props resolved from actual source model bounds.
func build(h:HouseA15Builder,processor:SimKitchenJobsS4)->Dictionary:
 house=h;engine=processor
 mats={"steel":plain(Color("#b7c2c4"),.34,.72),"steel-dark":plain(Color("#485753"),.55,.55),"wood":house.mats.timber,"paper":plain(Color("#e7e1c9"),.96),"cream":plain(Color("#f0e9d6"),.79),"rice":plain(Color("#eee8cf"),.88),"egg":plain(Color("#daae54"),.66),"tray":plain(Color("#444c48"),.58,.52),"dough":plain(Color("#ddc99b"),.88),"black":plain(Color("#2a302c"),.70)}
 var gl:=plain(Color(.86,.92,.90,.18),.12,.0);gl.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;gl.cull_mode=BaseMaterial3D.CULL_DISABLED;mats.glass=gl
 var crust:=plain(Color.WHITE,.86);crust.vertex_color_use_as_albedo=true;mats.bread=crust
 stove_material=plain(Color("#58635b"),.45);oven_material=plain(Color("#58635b"),.45)
 stove_material.emission_enabled=true;oven_material.emission_enabled=true
 # Actual existing stove top source height measured from imported geometry.
 var stove:Dictionary=h.call("anchor_a100","kitchen-stove");var sb:AABB=stove.aabb;var sc:=sb.get_center();actual_stove_top=surface_top("stovetop",stove.plan_center)
 var pot:=Node3D.new();pot.name="PhysicalRicePot";pot.position=Vector3(sc.x,actual_stove_top+.006,sc.z-.055);add_child(pot)
 lathe(pot,[Vector2(.065,0),Vector2(.105,.008),Vector2(.125,.025),Vector2(.138,.132),Vector2(.138,.145),Vector2(.131,.145),Vector2(.120,.038),Vector2(.095,.017),Vector2(.064,.017)],Vector3.ZERO,mats.steel)
 cylinder(pot,.102,.009,Vector3(0,.018,0),mats.steel)
 for sign in [-1.,1.]:
  box(pot,Vector3(.040,.027,.10),Vector3(sign*.153,.105,0),mats["steel-dark"]);box(pot,Vector3(.036,.032,.063),Vector3(sign*.181,.105,0),mats.black)
 cylinder(pot,.125,.013,Vector3(0,.148,0),mats.steel);sphere(pot,Vector3(0,.171,0),Vector3(.034,.021,.034),mats.black)
 stove_indicator=box(self,Vector3(.062,.024,.018),Vector3(sc.x,actual_stove_top+.015,sb.position.z-.012),stove_material)
 # Board/rice bowl/egg plate sit on the real west kitchen counter clear of sink.
 var counter:Dictionary=h.call("anchor_a100","kitchen-counter");var cb:AABB=counter.aabb;var cc:=cb.get_center();var top:float=cb.end.y
 box(self,Vector3(.40,.026,.36),Vector3(cc.x,top+.013,cc.z+.40),mats.wood)
 rice_bowl=Node3D.new();rice_bowl.position=Vector3(cc.x,top+.006,cc.z+.88);add_child(rice_bowl)
 lathe(rice_bowl,[Vector2(.050,0),Vector2(.075,.015),Vector2(.111,.055),Vector2(.125,.071),Vector2(.118,.075),Vector2(.103,.050),Vector2(.058,.012)],Vector3.ZERO,mats.cream)
 cylinder(rice_bowl,.058,.009,Vector3(0,.013,0),mats.cream)
 rice_fill=Node3D.new();rice_fill.position=Vector3(0,.038,0);rice_bowl.add_child(rice_fill)
 sphere(rice_fill,Vector3.ZERO,Vector3(.101,.025,.101),mats.rice)
 var rng:=RandomNumberGenerator.new();rng.seed=413
 var grain_mesh:=SphereMesh.new();grain_mesh.radius=1.;grain_mesh.height=2.;grain_mesh.radial_segments=8;grain_mesh.rings=4;grain_mesh.material=mats.rice
 var grain_mm:=MultiMesh.new();grain_mm.transform_format=MultiMesh.TRANSFORM_3D;grain_mm.mesh=grain_mesh;grain_mm.use_colors=true;grain_mm.instance_count=460;rice_grains=MultiMeshInstance3D.new();rice_grains.multimesh=grain_mm;rice_fill.add_child(rice_grains);var grain_mat:=plain(Color.WHITE,.86);grain_mat.vertex_color_use_as_albedo=true;grain_mesh.material=grain_mat
 for i in range(460):
  var rad:=sqrt(rng.randf())*.097;var theta:=rng.randf()*TAU;var pos:=Vector3(cos(theta)*rad,.002+sqrt(maxf(0.,1.-pow(rad/.101,2.)))*.025,sin(theta)*rad);var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(rng.randf_range(.0034,.0048),.0018,rng.randf_range(.0015,.0020)));grain_mm.set_instance_transform(i,Transform3D(basis,pos));grain_mm.set_instance_color(i,Color(1.,rng.randf_range(.93,.99),rng.randf_range(.80,.93)))
 # Same serving dish holds alternate omelette product, not simulated mass.
 var landing:Dictionary=h.call("anchor_a100","kitchen-stove-landing-south");var lb:AABB=landing.aabb;var lc:=lb.get_center();omelette=Node3D.new();omelette.position=Vector3(lc.x,lb.end.y+.007,lc.z);add_child(omelette)
 lathe(omelette,[Vector2(.07,0),Vector2(.13,.012),Vector2(.145,.025),Vector2(.14,.03),Vector2(.105,.024),Vector2(.07,.008)],Vector3.ZERO,mats.cream)
 sphere(omelette,Vector3(0,.036,0),Vector3(.100,.012,.085),mats.egg)
 # Existing bakery mixer bowl actual source y=.93 above room's floor.
 var mixer:Dictionary=h.call("anchor_a100","bakery-mixer");mixer_dough=Node3D.new();mixer_dough.position=Vector3(mixer.position)+Vector3.UP*.155;add_child(mixer_dough);sphere(mixer_dough,Vector3.ZERO,Vector3(.115,.054,.11),mats.dough)
 var proof_bench:Dictionary=h.call("anchor_a100","bakery-second-prep");var pb:AABB=proof_bench.aabb;var pc:=pb.get_center();proof_dough=Node3D.new();proof_dough.position=Vector3(pc.x,pb.end.y+.007,pc.z);add_child(proof_dough)
 lathe(proof_dough,[Vector2(.07,0),Vector2(.115,.025),Vector2(.153,.09),Vector2(.159,.11),Vector2(.151,.11),Vector2(.105,.025),Vector2(.065,.013)],Vector3.ZERO,mats.steel)
 sphere(proof_dough,Vector3(0,.090,0),Vector3(.127,.065,.123),mats.dough)
 var oven:Dictionary=h.call("anchor_a100","bakery-oven");var ob:AABB=oven.aabb;var oc:=ob.get_center();oven_indicator=box(self,Vector3(.012,.035,.070),Vector3(ob.position.x-.007,ob.position.y+1.28,oc.z),oven_material)
 # Existing rack is source Poly Haven model. Its measured shelf surfaces are
 # at source y .43/.92/1.41/1.90m, uniform fit .70/.915; honor exact surface
 # heights rather than floating generic food objects.
 var rack:Dictionary=h.call("anchor_a100","bakery-rack");var rb:AABB=rack.aabb;var rc:=rb.get_center();var fit:float=rb.size.y/1.90;for y in [.43,.92,1.41,1.90]:shelf_levels.append(rb.position.y+float(y)*fit+.003)
 jar("flour",Vector3(rc.x,shelf_levels[1],rc.z-.145),Color("#ded7bf"),"bakery-rack",2000)
 jar("sugar",Vector3(rc.x,shelf_levels[1],rc.z+.145),Color("#e5e2d5"),"bakery-rack",500)
 jar("yeast",Vector3(rc.x,shelf_levels[2],rc.z-.145),Color("#ba9971"),"bakery-rack",80)
 jar("salt",Vector3(rc.x,shelf_levels[2],rc.z+.145),Color("#e5ece2"),"bakery-rack",100)
 box(self,Vector3(.36,.020,.52),Vector3(rc.x,shelf_levels[3]+.010,rc.z),mats.tray)
 for i in range(6):bread.append(bread_roll(Vector3(rc.x+(float(i%2)-.5)*.15,shelf_levels[3]+.023,rc.z+(floori(float(i)/2.)-1)*.145),i))
 refresh()
 return {"actual_stove_top_y":actual_stove_top,"stove_source_bounds":str(sb),"counter_source_bounds":str(cb),"proof_bench_source_bounds":str(pb),"rack_source_bounds":str(rb),"food_anchor_positions":{"pot":str(pot.position),"rice_bowl":str(rice_bowl.position),"omelette":str(omelette.position),"proof_dough":str(proof_dough.position),"mixer_dough":str(mixer_dough.position)},"layout_revision":"A100-R2","rack_shelf_y":shelf_levels,"source_rack_fit":fit,"physical_bread_roll_models":bread.size(),"actual_house_furniture_preserved":true,"new_colliders":0,"no_a55_material_change":true}
func refresh()->void:
 super.refresh()
 if is_instance_valid(rice_fill):rice_fill.position.y=.013+.025*rice_fill.scale.y
