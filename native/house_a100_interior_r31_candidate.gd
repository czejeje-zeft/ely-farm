extends "res://house_a100_interior_r3_candidate.gd"
## R3.1: exact R2 floorplan, R3 contact repairs, measured additional furniture.
## Existing shell/rail/canopy geometry and all downstairs colliders preserved.
var roof_furniture:Array[Dictionary]=[]
var operation_facings:Dictionary={}

func furnish(r:Dictionary)->void:
 var row:=r.duplicate(true)
 if str(row.id) in ["work-server","electronics-station"]:row["custom_yaw"]=180.
 if str(row.id)=="printer-unit":row["custom_yaw"]=90.
 super.furnish(row)
 if str(row.id) in ["work-server","electronics-station","printer-unit"]:
  var a:Dictionary=anchor_a100(str(row.id));var direction:Vector3=(a.basis as Basis)*Vector3.BACK
  var expected:Vector3=Vector3.RIGHT if str(row.id)=="printer-unit" else Vector3.FORWARD
  assert(direction.dot(expected)>.99,"equipment face must point towards real work aisle")
  operation_facings[str(row.id)]={"front_dir":str(direction),"expected":str(expected),"aabb":str(a.aabb)}

func sink_flange_r31(root:Node3D)->void:
 # Rectangular sink cutout previously left uncovered corners around oval
 # basin. Real stamped stainless annular flange joins four corners to rim.
 var m:StandardMaterial3D=mats.steel.duplicate();m.cull_mode=BaseMaterial3D.CULL_DISABLED
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(m)
 var ring:Array[Vector3]=[];var outer:Array[Vector3]=[]
 # Include exact corner azimuths so intersection reaches corners rather than
 # cutting short with a circular angular sampling.
 var angles:Array[float]=[]
 for i in range(64):angles.append(TAU*float(i)/64.)
 var c:float=atan2(.337,.235)
 for a in [c,PI-c,PI+c,TAU-c]:angles.append(a)
 angles.sort()
 for a in angles:
  var cs:float=cos(a);var sn:float=sin(a);var scale:float=1./maxf(absf(cs)/.235,absf(sn)/.337)
  ring.append(Vector3(.218*cs,.172,.316*sn));outer.append(Vector3(cs*scale,.172,sn*scale))
 for i in range(angles.size()):
  var k:int=(i+1)%angles.size()
  for v in [ring[i],outer[i],outer[k],ring[i],outer[k],ring[k]]:st.set_normal(Vector3.UP);st.add_vertex(v)
 var n:=MeshInstance3D.new();n.name="Fitted stainless sink flange";n.mesh=st.commit();root.add_child(n)

func custom_furniture(root:Node3D,kind:String,w:float,d:float,h:float,r:Dictionary)->void:
 super.custom_furniture(root,kind,w,d,h,r)
 if kind=="sink":sink_flange_r31(root)
 elif kind=="electronics tools":
  mats["esd_r31"]=plain(Color("#3c6469"),.88)
  mats["pcb_r31"]=plain(Color("#416344"),.68)
  mats["display_r31"]=plain(Color("#18323a"),.31)
  cub(root,.77,.004,.39,0,.003,0,"esd_r31",.002)
  # Scale-accurate scope fascia, dark glass, push buttons and BNC ports;
  # display is standby/static equipment, no fake operating measurement.
  cub(root,.272,.105,.008,-.22,.070,.119,"metal",.006)
  cub(root,.146,.083,.008,-.266,.077,.124,"display_r31",.004)
  for k in range(4):cub(root,.012,.013,.006,-.137+.020*float(k),.104,.126,"steel",.002)
  for xx in [-.13,-.09]:
   var knob:=disc_r3(root,.014,.014,Vector3(xx,.059,.13),mats.dark);knob.rotation.x=PI*.5
   var port:=disc_r3(root,.008,.010,Vector3(xx,.026,.130),mats.steel);port.rotation.x=PI*.5
  # Real PCB and chips on a bench mat, no floor obstruction.
  cub(root,.165,.004,.105,.23,.045,0,"pcb_r31",.002)
  cub(root,.055,.008,.044,.235,.051,0,"dark",.001)
  for side in [-1.,1.]:
   for j in range(7):cub(root,.010,.003,.002,.235+side*.032,.049,-.018+float(j)*.006,"steel",0.)
  for j in range(6):cub(root,.007,.004,.004,.16+float(j)*.022,.051,.036,"metal",.001)
 elif kind=="server rack":
  # Network/airflow face toward actual aisle. Rack units already exist;
  # metal front inserts, fan perforation and port faces remain within width.
  for j in range(16):
   var y:float=.19+float(j)*.095
   for ix in range(6):
    for iz in range(3):cub(root,.009,.009,.002,-.19+float(ix)*.014,y-.018+float(iz)*.014,d*.435,"metal",.001)
   for ix in range(4):cub(root,.018,.012,.003,.015+float(ix)*.031,y-.013,d*.434,"dark",.001)
 elif kind=="3D printer":
  # Visible physical print head, nozzle, two rails, spool rims and screen.
  var z:float=0.
  for xx in [-w*.35,w*.35]:pipe(root,Vector3(xx,.115,-d*.36),Vector3(xx,.115,d*.36),.005,mats.steel)
  pipe(root,Vector3(-w*.39,h*.66,z),Vector3(w*.39,h*.66,z),.006,mats.steel)
  cub(root,.034,.036,.033,.05,h*.46,0,"steel",.004)
  var nozzle:=CylinderMesh.new();nozzle.top_radius=.010;nozzle.bottom_radius=.002;nozzle.height=.020;nozzle.radial_segments=12;nozzle.material=mats.steel
  var n:=MeshInstance3D.new();n.mesh=nozzle;n.position=Vector3(.05,h*.40,0);root.add_child(n)
  for side in [-1.,1.]:
   var rim:=disc_r3(root,.092,.010,Vector3(.17+side*.038,.46,0),mats.steel);rim.rotation.z=PI*.5
  cub(root,.073,.039,.006,-.12,.07,d*.50,"screen",.003)

func roof_prop_r31(asset:String,site:Vector2,desired:Vector3,angle:float)->void:
 var n:=prop(asset,at(site.x,site.y,roof_y+.006),desired,angle,false);n.reparent(roof)
 var b:=model_bounds(n);var min_plan:=Vector2(b.position.x+7.5,b.position.z+9.);var max_plan:=Vector2(b.end.x+7.5,b.end.z+9.)
 assert(absf(b.position.y-roof_y-.006)<.012 and min_plan.x>7.15 and max_plan.x<12.45 and min_plan.y>9.15 and max_plan.y<15.3)
 var hit:=body_box(roof,b.size,b.get_center());hit.name="Roof furniture collision"
 roof_furniture.append({"asset":asset,"bounds":str(b),"min_plan":str(min_plan),"max_plan":str(max_plan),"physical":true,"floor_contact":b.position.y-roof_y})
 roof_nodes.append(n);roof_nodes.append(hit)

func roof_planter_r31(site:Vector2)->void:
 var n:=Node3D.new();n.name="Roof planted container";n.position=at(site.x,site.y,roof_y+.004);roof.add_child(n)
 bowl(n,[[0.,0.],[.17,0.],[.23,.04],[.25,.38],[.245,.40],[.215,.40],[.20,.34]],1.,mats.planter)
 disc_r3(n,.212,.019,Vector3(0,.35,0),mats.wood)
 var scene:=load(BASE+"plant-a12/calathea_orbifolia_01_c-mid.glb") as PackedScene
 var leaf:=scene.instantiate() as Node3D;n.add_child(leaf);leaf.position.y=.35;leaf.scale=Vector3.ONE*.65
 var b:=body_box(roof,Vector3(.50,.40,.50),n.position+Vector3.UP*.20);b.name="Planter physical collision";roof_nodes.append(n);roof_nodes.append(b)
 roof_furniture.append({"asset":"measured planter with existing calathea source","site":str(site),"physical":true,"floor_contact":.004})

func build_roof()->void:
 # Actual walking roof over service wing: leave the stair opening.
 for r in [[7,9,6.7,9],[13.7,9,1.3,5.0],[13.7,17.35,1.3,.65]]:
  var item:=body_box(roof,Vector3(r[2],.20,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,roof_y-.10),mats["timber"],.008)
  roof_nodes.append(item)
 # Continuous asymmetrical timber shed roofs with real 0.85m eaves. Roof panels and gable closures share the same plane.
 for spec in [[3.325,3.70,.115,8.35],[11.675,3.82,-.087,8.35]]:
  var x:float=spec[0];var y:float=spec[1];var pitch:float=spec[2];var width:float=spec[3]
  var soffit:=visual_box(roof,Vector3(width,.14,10.80),at(x,4.5,y-.17),mats["timber"],.01);soffit.rotation.z=pitch;roof_nodes.append(soffit)
  var slab:=visual_box(roof,Vector3(width,.13,10.85),at(x,4.5,y),mats["roof"],.008);slab.rotation.z=pitch;roof_nodes.append(slab)
  for z in [-.9,9.9]:
   var rim:=visual_box(roof,Vector3(width,.21,.15),at(x,z,y-.07),mats["timber"],.008);rim.rotation.z=pitch;roof_nodes.append(rim)
  for k in range(19):
   var dx:float=-4.0+float(k)*.445
   var seam:=visual_box(roof,Vector3(.022,.025,10.84),at(x+dx,4.5,y+.079+sin(pitch)*dx),mats["metal"]);seam.rotation.z=pitch;roof_nodes.append(seam)
 roof_nodes.append(visual_box(roof,Vector3(.22,.105,10.88),at(7.5,4.5,4.21),mats["metal"],.009))
 for r in [[7,9,7.95,0],[7,18,7.95,0],[7,9,0,9],[15,9,0,9]]:
  var horizontal:bool=r[2]>0
  var length:float=r[2] if horizontal else r[3]
  var center:=at(r[0]+r[2]*.5,r[1]+r[3]*.5,roof_y+.55)
  var size:=Vector3(length,1.10,.055) if horizontal else Vector3(.055,1.10,length)
  roof_nodes.append(body_box(roof,size,center,mats["glass"]))
  roof_nodes.append(visual_box(roof,Vector3(size.x,.055,size.z),center+Vector3.UP*.55,mats["metal"],.004))
 # Full stair side rail and physical sloping collision; visual treads are
 # actual 16 risers but ramp collision provides smooth player traversal.
 var z0:=13.85;var run:=3.50;var rise:=roof_y-floor_y
 for i in range(16):
  var step_y:=floor_y+rise*float(i+1)/16.0
  visual_box(shell,Vector3(1.10,.17,run/16.0),at(14.35,z0+run*float(i+.5)/16.0,step_y-.085),mats["timber"],.006)
 var a:=at(13.80,z0,floor_y);var b:=at(14.90,z0,floor_y);var c:=at(14.90,z0+run,roof_y);var d:=at(13.80,z0+run,roof_y)
 var ramp:=StaticBody3D.new();shell.add_child(ramp);var tri:=ConcavePolygonShape3D.new();tri.set_faces(PackedVector3Array([a,b,c,a,c,d]));tri.backface_collision=true
 var cs:=CollisionShape3D.new();cs.shape=tri;ramp.add_child(cs)
 for i in range(5):
  var f:=float(i)/4;var bottom:=at(14.88,z0+run*f,floor_y+rise*f)
  pipe(shell,bottom,bottom+Vector3.UP*.95,.025,mats["metal"])
 pipe(shell,at(14.88,z0,floor_y+.95),at(14.88,z0+run,roof_y+.95),.036,mats["metal"])
 # White interior ceilings keep glossy roof underside out of every room.
 for r in plan["footprint_rects"]:
  if r[1]==0:
   roof_nodes.append(visual_box(roof,Vector3(r[2],.07,r[3]),at(r[0]+r[2]*.5,r[1]+r[3]*.5,2.96),mats["plaster"],.005))
  else:
   roof_nodes.append(visual_box(roof,Vector3(6.7,.06,9),at(10.35,13.5,2.96),mats["plaster"],.004))
 # Close each end with geometry following the panel slope (no triangular gaps).
 for spec in [[0.,7.5,3.325,3.70,.115],[7.5,15.,11.675,3.82,-.087]]:
  for z in [0.0,9.0]:
   var x0:float=spec[0];var x1:float=spec[1];var top0:float=spec[3]+sin(spec[4])*(x0-spec[2])-.24;var top1:float=spec[3]+sin(spec[4])*(x1-spec[2])-.24
   var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
   var pts:=[at(x0,z,2.96),at(x0,z,top0),at(x1,z,top1),at(x1,z,2.96)]
   for k in [0,1,2,0,2,3,2,1,0,3,2,0]:st.set_uv(Vector2(pts[k].x,pts[k].y));st.add_vertex(pts[k])
   st.generate_normals();st.generate_tangents();var panel:=MeshInstance3D.new();panel.mesh=st.commit();panel.material_override=mats["timber"];roof.add_child(panel);roof_nodes.append(panel)
 # Roof lounge: real furniture with a simple timber shade canopy, not an
 # empty roof. Attachment to roof node lets review cutaways hide the terrace.
 for x in [7.7,12.8]:
  for z in [10.0,15.5]:
   roof_nodes.append(visual_box(roof,Vector3(.13,2.3,.13),at(x,z,roof_y+1.15),mats["timber"],.012))
 for i in range(11):roof_nodes.append(visual_box(roof,Vector3(.10,.16,5.75),at(7.75+i*.5,12.75,roof_y+2.3),mats["timber"],.006))
 # Four real seating positions face a common table. Clear 1.15m+
 # east aisle remains between seating and stair opening.
 for seating in [[9.15,11.25,0.],[11.45,11.25,0.],[9.15,13.75,PI],[11.45,13.75,PI]]:
  roof_prop_r31("mid_century_lounge_chair",Vector2(seating[0],seating[1]),Vector3(.85,.95,.90),seating[2])
 roof_prop_r31("modern_coffee_table_01",Vector2(10.30,12.50),Vector3(1.25,.45,.65),0.)
 roof_planter_r31(Vector2(7.60,11.80))
 roof_planter_r31(Vector2(7.60,14.75))
