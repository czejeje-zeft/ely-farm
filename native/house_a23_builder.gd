extends HouseA15Builder
class_name HouseA23Builder
# Independent exterior revision; inherited measured rooms, doors, furniture, stair and route.
func material_setup()->void:
 super.material_setup()
 var plaster:StandardMaterial3D=mats["plaster"];plaster.albedo_color=Color("#c8c0af");plaster.normal_enabled=true;plaster.normal_texture=load(BASE+"house-a15/materials/white_plaster_02/nor_gl.jpg");plaster.normal_scale=.12
 var timber:StandardMaterial3D=mats["timber"];timber.albedo_color=Color("#ad8b69");timber.normal_scale=.30;timber.roughness=.72
 var masonry:=MasonryA23.new();var stone:StandardMaterial3D=masonry.material.duplicate();stone.uv1_triplanar=true;stone.uv1_world_triplanar=true;stone.uv1_scale=Vector3.ONE/1.5;mats["stoneface"]=stone
 var glass:StandardMaterial3D=mats["glass"];glass.albedo_color=Color(.22,.33,.30,.17);glass.roughness=.075;glass.metallic=.10;glass.metallic_specular=.7
 var metal:StandardMaterial3D=mats["metal"];metal.albedo_color=Color("#262a27");metal.roughness=.52
 var roofing:StandardMaterial3D=mats["roof"];roofing.albedo_color=Color("#353b38");roofing.roughness=.62;roofing.metallic=.42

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
 var lounge1:=prop("mid_century_lounge_chair",at(9.1,11.8,roof_y+.03),Vector3(.85,.95,.90),PI,false);lounge1.reparent(roof)
 var lounge2:=prop("mid_century_lounge_chair",at(11.5,11.8,roof_y+.03),Vector3(.85,.95,.90),PI,false);lounge2.reparent(roof)
 var table:=prop("modern_coffee_table_01",at(10.3,12.5,roof_y+.03),Vector3(1.25,.45,.65),0,false);table.reparent(roof)

func decorate()->void:
 super.decorate()
 var masonry:=MasonryA23.new();var high:bool="--courtyard-detail" in OS.get_cmdline_user_args()
 var front:=masonry.column(.30,.25,2.84,high)
 var small:=masonry.column(.22,.22,2.82,high)
 for x in [.14,6.86]:
  var n:=MeshInstance3D.new();n.mesh=front;n.position=at(x,9.1,1.54);shell.add_child(n)
 for z in [9.15,13.05,14.58,17.90]:
  var n:=MeshInstance3D.new();n.mesh=small;n.position=at(6.90,z,1.53);shell.add_child(n)
