extends "res://house_a100_interior_r31_candidate.gd"
## R4 isolated residential composition. Only four approved lounge furniture
## shapes move; identical structural shell, door IDs, all station anchors.
## Outdoor furniture uses original metric geometry and existing licensed
## scanned wood/linen + botanical assets. No imported binaries.
var measured_decoration:Array[Dictionary]=[]
var roof_r4_records:Array[Dictionary]=[]

func material_setup()->void:
 super.material_setup()
 var teak:StandardMaterial3D=mats.timber.duplicate();teak.albedo_color=Color("#b09671");teak.normal_scale=.14;teak.roughness=.63;mats["outdoor_teak_r4"]=teak
 var outer:StandardMaterial3D=mats.fabric.duplicate();outer.albedo_color=Color("#d0c8b4");outer.normal_scale=.07;outer.roughness=.86;mats["outdoor_canvas_r4"]=outer
 var moss:StandardMaterial3D=outer.duplicate();moss.albedo_color=Color("#7d8b77");mats["outdoor_moss_r4"]=moss
 mats["artpaper_r4"]=plain(Color("#ebe4d6"),.88)
 mats["charcoal_r4"]=plain(Color("#363e39"),.76)
 mats["warmwhite_r4"]=plain(Color("#d6d4cb"),.74)
 mats["organizer_r4"]=plain(Color("#46565b"),.70)
 mats["drawer_r4"]=plain(Color("#a8b2b0"),.62)

func build()->void:
 source_anchors.clear();interior_layout_revision="A100-R4"
 plan=JSON.parse_string(FileAccess.get_file_as_string(BASE+"house-interior-a100/house-plan-r4.json"))
 floor_y=float(plan["floor_level"]);roof_y=float(plan["roof_level"]);material_setup()
 shell=Node3D.new();shell.name="Measured shell";add_child(shell)
 interior=Node3D.new();interior.name="Functionally arranged furniture";add_child(interior)
 roof=Node3D.new();roof.name="Roof / terrace";add_child(roof)
 for r in plan["footprint_rects"]:
  body_box(shell,Vector3(r[2],floor_y,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,floor_y*.5),mats["base"])
 for room in plan["rooms"]:
  var category:String=room["category"]
  var mat:Material=mats["tile"] if category in ["wet","food","support"] or room["id"] in ["workshop","stairs"] else mats["wood"]
  if room["id"]=="hall" or room["id"]=="access":mat=mats["wood"]
  for r in room["rects"]:
   visual_box(shell,Vector3(r[2],.014,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,floor_y+.007),mat,.004)
 for w in plan["walls"]:build_wall(w)
 # Timber courtyard entry deck, coherent step and natural light.
 body_box(shell,Vector3(7.0,.12,2.4),at(3.5,10.2,.06),mats["timber"],.009)
 body_box(shell,Vector3(2.5,.12,1.2),at(8.25,13.8,.06),mats["timber"],.008)
 for x in [.25,6.75]:visual_box(shell,Vector3(.19,2.8,.19),at(x,11.15,1.52),mats["timber"],.01)
 visual_box(shell,Vector3(7.25,.21,.18),at(3.5,11.15,2.86),mats["timber"],.008)
 for x in range(13):visual_box(shell,Vector3(.085,.15,2.43),at(.17+float(x)*.55,10.16,2.94),mats["timber"],.006)
 for row in plan["furniture"]:furnish(row)
 build_roof()
 decorate()
 lighting()
 beveler.free()
 print("HOUSE_A100_R4_INTERIOR_BUILT doors=",doors.size()," wallSegments=",wall_count," windows=",window_count," furniture=",furniture_count)

func decorate()->void:
 # Material composition: stone plinths/columns, timber accent planes around
 # courtyard entry, not an unbroken grimy plaster bunker.
 for x in [.14,6.86]:
  visual_box(shell,Vector3(.30,2.84,.25),at(x,9.1,1.54),mats["stoneface"],.012)
 for x in [2.77,3.95]:
  visual_box(shell,Vector3(.19,2.82,.15),at(x,9.1,1.53),mats["timber"],.008)
 for z in [9.15,13.05,14.58,17.90]:
  visual_box(shell,Vector3(.22,2.82,.22),at(6.90,z,1.53),mats["stoneface"],.009)
 # Warm timber slat sections sit outside the clear glazing.
 for i in range(9):
  var z:float=3.87+float(i)*.12
  visual_box(shell,Vector3(.075,2.8,.055),at(-.16,z,1.52),mats["timber"],.004)
 for i in range(10):
  var z:float=12.0+float(i)*.115
  visual_box(shell,Vector3(.075,2.8,.045),at(6.85,z,1.52),mats["timber"],.004)
 # Preserve A23 actual exterior masonry models, not a new facade.
 var masonry:=MasonryA23.new();var high:bool="--courtyard-detail" in OS.get_cmdline_user_args()
 var front:=masonry.column(.30,.25,2.84,high);var small:=masonry.column(.22,.22,2.82,high)
 for x in [.14,6.86]:
  var n:=MeshInstance3D.new();n.mesh=front;n.position=at(x,9.1,1.54);shell.add_child(n)
 for z in [9.15,13.05,14.58,17.90]:
  var n:=MeshInstance3D.new();n.mesh=small;n.position=at(6.90,z,1.53);shell.add_child(n)
 # Soft furnishings/functional accessories positioned using source furniture rows.
 visual_box(interior,Vector3(2.88,.016,2.45),at(1.64,6.75,floor_y+.024),mats.linen,.006)
 for w in plan.walls:
  for o in w.openings:
   if str(o.id) in ["master-north","bed2-north","bed3-north"]:
    curtain(float(o.start)+.12,.16,2.20,.32);curtain(float(o.end)-.12,.16,2.20,.32)
 populate_shelves_r3()
 prop("desk_lamp_arm_01",at(13.85,.65,.88),Vector3(.45,.62,.45),0,false)
 for id in ["master-bed","bed2-bed","bed3-bed"]:
  var b:Dictionary=source_row_a100(id);var c:=at(float(b.x)-float(b.w)*.27,float(b.z)-float(b.d)*.38,floor_y+1.02)
  visual_box(interior,Vector3(.19,.05,.12),c,mats.timber,.008);pipe(interior,c,c+Vector3.UP*.16,.015,mats.metal)
  var shade:=CylinderMesh.new();shade.top_radius=.07;shade.bottom_radius=.10;shade.height=.12;shade.material=mats.fabric;var lamp:=MeshInstance3D.new();lamp.mesh=shade;lamp.position=c+Vector3.UP*.19;interior.add_child(lamp)
 # Pendants align with actual new table and worktop, original source models.
 prop("modern_ceiling_lamp_01",at(5.90,6.95,2.05),Vector3(.45,.80,.45),0,false)
 prop("modern_ceiling_lamp_01",at(8.20,11.15,2.05),Vector3(.45,.80,.45),0,false)
 # Warm material composition, actual small plant specimens out of walkways.
 for p in [[10.45,8.48],[14.42,3.45]]:
  var n:=Node3D.new();n.position=at(p[0],p[1],floor_y+.02);interior.add_child(n);bowl(n,[[.12,0],[.15,.04],[.18,.34],[.18,.36],[.16,.36],[.15,.32]],1.0,mats.planter)
  var scene:=load(BASE+"plant-a12/calathea_orbifolia_01_c-mid.glb") as PackedScene;var plant:=scene.instantiate() as Node3D;n.add_child(plant);plant.position.y=.35;plant.scale=Vector3.ONE*.70
 # Real stove hood aligned over canonical stove, visual only above reach.
 var stove:=source_row_a100("kitchen-stove");var hx:float=stove.x;var hz:float=stove.z
 visual_box(interior,Vector3(.78,.12,.46),at(hx,hz+.10,2.08),mats.steel,.012);visual_box(interior,Vector3(.31,.63,.23),at(hx,hz+.24,2.46),mats.steel,.008)
 for i in range(9):visual_box(interior,Vector3(.053,.012,.22),at(hx-.24+.06*float(i),hz+.02,2.012),mats.dark,.002)


 decor_r4()

func beam_r4(root:Node3D,a:Vector3,b:Vector3,width:float,depth:float,mat:String)->MeshInstance3D:
 var n:=cub(root,width,a.distance_to(b),depth,0,0,0,mat,.007);n.position=(a+b)*.5
 var y:Vector3=(b-a).normalized();var x:Vector3=y.cross(Vector3.BACK).normalized()
 if x.length_squared()<.1:x=y.cross(Vector3.RIGHT).normalized()
 n.basis=Basis(x,y,x.cross(y).normalized());return n

func outdoor_seat_r4(n:Node3D)->void:
 # Stable 4-leg teak chair, angled back, open side frame and real padded
 # outdoor canvas. Front +Z; all parts inside .80 x .88 x .90 envelope.
 for x in [-.32,.32]:
  beam_r4(n,Vector3(x,.018,.32),Vector3(x,.36,.29),.055,.055,"outdoor_teak_r4")
  beam_r4(n,Vector3(x,.018,-.34),Vector3(x,.84,-.39),.055,.055,"outdoor_teak_r4")
  beam_r4(n,Vector3(x,.37,-.33),Vector3(x,.37,.33),.050,.055,"outdoor_teak_r4")
  beam_r4(n,Vector3(x,.63,-.37),Vector3(x,.59,.26),.070,.055,"outdoor_teak_r4")
  beam_r4(n,Vector3(x,.33,.26),Vector3(x,.60,.26),.043,.045,"outdoor_teak_r4")
 for z in [-.29,.29]:cub(n,.68,.057,.052,0,.36,z,"outdoor_teak_r4",.008)
 for i in range(7):cub(n,.64,.026,.075,0,.398,-.28+float(i)*.09,"outdoor_teak_r4",.006)
 cub(n,.64,.105,.63,0,.461,-.005,"outdoor_canvas_r4",.047)
 for z in [-.309,.297]:cub(n,.61,.008,.010,0,.491,z,"outdoor_canvas_r4",.002)
 for y in [.45,.79]:beam_r4(n,Vector3(-.32,y,-.36-(y-.45)*.11),Vector3(.32,y,-.36-(y-.45)*.11),.045,.055,"outdoor_teak_r4")
 for x in [-.25,-.15,-.05,.05,.15,.25]:beam_r4(n,Vector3(x,.45,-.36),Vector3(x,.79,-.397),.055,.025,"outdoor_teak_r4")
 var back:=cub(n,.61,.35,.10,0,.67,-.286,"outdoor_canvas_r4",.045);back.rotation.x=-.11
 var pillow:=cub(n,.40,.21,.10,.03,.56,-.215,"outdoor_moss_r4",.035);pillow.rotation.x=-.10
 # Discrete weatherproof fasteners, recessed in real frame.
 for x in [-.35,.35]:
  for y in [.35,.62]:
   var bolt:=disc_r3(n,.009,.004,Vector3(x,y,-.31),mats.metal);bolt.rotation.z=PI*.5

func outdoor_table_r4(n:Node3D)->void:
 for x in [-.49,.49]:
  for z in [-.26,.26]:beam_r4(n,Vector3(x,.015,z),Vector3(x,.408,z),.055,.055,"outdoor_teak_r4")
 for z in [-.26,.26]:cub(n,1.02,.06,.048,0,.37,z,"outdoor_teak_r4",.008)
 for x in [-.49,.49]:cub(n,.048,.06,.54,x,.37,0,"outdoor_teak_r4",.008)
 for i in range(8):cub(n,1.10,.034,.070,0,.425,-.276+.079*float(i),"outdoor_teak_r4",.006)

func roof_prop_r31(asset:String,site:Vector2,desired:Vector3,angle:float)->void:
 var n:=Node3D.new();n.name=("OutdoorTeakChairR4_%02d"%roof_r4_records.size()) if asset=="mid_century_lounge_chair" else "OutdoorTeakSlatTableR4";n.position=at(site.x,site.y,roof_y+.006);n.rotation.y=angle;roof.add_child(n)
 if asset=="mid_century_lounge_chair":outdoor_seat_r4(n)
 else:outdoor_table_r4(n)
 var b:=model_bounds(n);n.position.y-=b.position.y-roof_y-.002;b=model_bounds(n)
 var min_plan:=Vector2(b.position.x+7.5,b.position.z+9.);var max_plan:=Vector2(b.end.x+7.5,b.end.z+9.)
 assert(min_plan.x>7.15 and max_plan.x<12.45 and min_plan.y>9.15 and max_plan.y<15.3 and absf(b.position.y-roof_y-.002)<.001)
 var hit:=body_box(roof,b.size,b.get_center());hit.name="Measured outdoor furniture collision";roof_nodes.append(n);roof_nodes.append(hit)
 var row={"asset":n.name,"source":"original measured teak seating geometry, existing scanned timber/linen materials","bounds":str(b),"min_plan":str(min_plan),"max_plan":str(max_plan),"physical":true,"floor_contact":b.position.y-roof_y};roof_furniture.append(row);roof_r4_records.append(row)

func fitted_plant_r4(parent:Node3D,source:String,origin:Vector3,desired:Vector3)->AABB:
 var pivot:=Node3D.new();parent.add_child(pivot);var scene:=load(BASE+"plant-a12/"+source+"-mid.glb") as PackedScene;assert(scene)
 var plant:=scene.instantiate() as Node3D;pivot.add_child(plant)
 var first:bool=true;var bounds:=AABB()
 for v in plant.find_children("*","MeshInstance3D",true,false):
  var m:=v as MeshInstance3D;var b:AABB=pivot.global_transform.affine_inverse()*m.global_transform*m.get_aabb();bounds=b if first else bounds.merge(b);first=false
 assert(not first and bounds.size.length()>.01 and bounds.size.y>.01)
 var fit:float=minf(desired.x/bounds.size.x,minf(desired.y/bounds.size.y,desired.z/bounds.size.z));pivot.scale=Vector3.ONE*fit
 pivot.position=origin-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*fit
 return model_bounds(pivot)

func roof_planter_r31(site:Vector2)->void:
 var n:=Node3D.new();n.name="Outdoor planted vessel R4";n.position=at(site.x,site.y,roof_y+.004);roof.add_child(n)
 bowl(n,[[0.,0.],[.20,0.],[.23,.025],[.285,.46],[.28,.48],[.245,.48],[.23,.43]],1.,mats.planter)
 disc_r3(n,.247,.018,Vector3(0,.436,0),mats.wood)
 var source:String="calathea_orbifolia_01_a" if site.y<13. else "anthurium_botany_01_b"
 var b:=fitted_plant_r4(n,source,Vector3(0,.443,0),Vector3(.78,.88,.78))
 var hit:=body_box(roof,Vector3(.57,.48,.57),n.position+Vector3.UP*.24);hit.name="Measured planter collision";roof_nodes.append(n);roof_nodes.append(hit)
 roof_furniture.append({"asset":source,"source_foliage_bounds":str(b),"site":str(site),"physical":true,"floor_contact":.004})
 roof_r4_records.append({"plant":source,"actual_bounds":str(b)})

func decor_r4()->void:
 # A quiet framed original abstract landscape print mounted on solid north
 # partition, away from TV/fenestration, not an exterior wall replacement.
 var art:=Node3D.new();art.name="Original woodland triptych";art.position=at(3.75,4.59,1.68);art.set_meta("room_id","living");interior.add_child(art)
 for i in range(3):
  var x:float=-.43+float(i)*.43
  cub(art,.405,.57,.030,x,0,0,"timber",.006);cub(art,.37,.535,.007,x,0,.019,"artpaper_r4",.002)
  for j in range(4):
   var ww:float=.24-.025*float(j);var y:float=-.16+float(j)*.086
   var line:=cub(art,ww,.016,.002,x+sin(float(j+i))*.035,y,.024,"charcoal_r4" if j%2==0 else "outdoor_moss_r4",.001);line.rotation.z=sin(float(i+j))*.14
 # Actual low tray on source coffee-table top. No unattached decorative prop.
 var b:AABB=anchor_a100("family-coffee").aabb;var c:=b.get_center();var n:=Node3D.new();n.name="Coffee table tray and reading book";n.position=Vector3(c.x,b.end.y+.001,c.z);n.set_meta("room_id","living");interior.add_child(n)
 cub(n,.25,.012,.17,0,.006,0,"outdoor_teak_r4",.004);cub(n,.16,.028,.115,-.02,.026,0,"book_r3_0",.004);cub(n,.14,.019,.103,-.02,.025,0,"paper_r3",.002)
 measured_decoration.append({"object":"reading book/tray","support":"family-coffee","top":b.end.y,"base":n.position.y})
 # Larger plant in the clear west/north corner of lounge; floor space is
 # outside the existing path, corner inside furniture envelope, not doorway.
 var plant:=Node3D.new();plant.name="Lounge corner foliage";plant.position=at(.33,5.06,floor_y+.018);plant.set_meta("room_id","living");interior.add_child(plant)
 bowl(plant,[[0.,0.],[.12,0.],[.17,.03],[.20,.31],[.19,.33],[.16,.33],[.15,.29]],1.,mats.planter);disc_r3(plant,.16,.013,Vector3(0,.292,0),mats.wood)
 var foliage:=fitted_plant_r4(plant,"calathea_orbifolia_01_c",Vector3(0,.30,0),Vector3(.46,.56,.46));measured_decoration.append({"object":"lounge plant","source":"existing calathea","bounds":str(foliage),"placement":"within corner against solid wall"})
 decorate_workbench_r4()

func decorate_workbench_r4()->void:
 var b:AABB=anchor_a100("workbench-south").aabb
 # Low parts drawer cabinet and soldering workstation are physically
 # supported by the existing top, away from its window and operator aisle.
 var n:=Node3D.new();n.name="Electronics parts workstation";n.position=Vector3(b.position.x+.44,b.end.y,b.get_center().z+.09);n.set_meta("room_id","workshop");interior.add_child(n)
 cub(n,.63,.30,.26,0,.15,0,"organizer_r4",.009)
 for y in [.058,.146,.234]:
  for x in [-.20,0.,.20]:
   cub(n,.185,.075,.024,x,y,-.137,"drawer_r4",.004);cub(n,.08,.016,.012,x,y-.012,-.153,"metal",.002)
 var box:=Node3D.new();box.name="Soldering power supply and stand";box.position=Vector3(b.end.x-.73,b.end.y,b.get_center().z+.03);box.set_meta("room_id","workshop");interior.add_child(box)
 cub(box,.29,.16,.24,-.18,.08,0,"organizer_r4",.012);cub(box,.12,.05,.006,-.21,.109,-.126,"screen",.003)
 for x in [-.105,-.065]:
  var knob:=disc_r3(box,.017,.010,Vector3(x,.085,-.13),mats.steel);knob.rotation.x=PI*.5
 cub(box,.14,.022,.16,.15,.011,0,"metal",.005);pipe(box,Vector3(.11,.035,.02),Vector3(.23,.13,-.06),.011,mats.steel);pipe(box,Vector3(.22,.12,-.06),Vector3(.26,.16,-.085),.025,mats.dark)
 # Two divided parts bins supported by existing lower shelf, no new aisle
 # contact; bin footprint inside bench target collision.
 for x in [b.position.x+.48,b.end.x-.46]:
  var bin:=Node3D.new();bin.name="Parts storage bin";bin.position=Vector3(x,b.position.y+.32,b.get_center().z);bin.set_meta("room_id","workshop");interior.add_child(bin)
  cub(bin,.46,.018,.36,0,.009,0,"organizer_r4",.003)
  for dx in [-.22,.22]:cub(bin,.018,.22,.36,dx,.11,0,"organizer_r4",.004)
  for dz in [-.17,.17]:cub(bin,.46,.22,.018,0,.11,dz,"organizer_r4",.004)
  cub(bin,.32,.035,.008,0,.15,-.182,"drawer_r4",.002)
 for item in [n,box]:
  var a:AABB=model_bounds(item);assert(a.position.x>=b.position.x and a.end.x<=b.end.x and a.position.z>=b.position.z and a.end.z<=b.end.z and absf(a.position.y-b.end.y)<.005)
  measured_decoration.append({"object":str(item.name),"support":"workbench-south","bounds":str(a),"actual_support_y":b.end.y})
