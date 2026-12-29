extends Node3D
class_name FarmApiaryA111
## Original reference-based empty Apis cerana frame hive + H. itama log
## hive with honey super, rain shelter and stand. No real construction plan,
## living stock, autonomous pollination or honey production claim.
var placements:Array=[]
var plank:StandardMaterial3D
var painted:StandardMaterial3D
var metal:StandardMaterial3D
var dark:StandardMaterial3D
var bark:StandardMaterial3D
var resin:StandardMaterial3D
func mat(c:Color,rough:float=.8,met:float=.0)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=rough;m.metallic=met;return m
func prepare()->void:
 plank=mat(Color("#b69e75"),.83)
 plank.albedo_texture=load("res://assets/generated/house-materials/wood_floor_deck/diffuse.jpg")
 plank.normal_enabled=true;plank.normal_texture=load("res://assets/generated/house-materials/wood_floor_deck/nor_gl.jpg");plank.normal_scale=.36
 plank.uv1_scale=Vector3(1.5,1.5,1.5);plank.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 painted=plank.duplicate();painted.albedo_color=Color("#9ab4ae");painted.roughness=.78
 metal=mat(Color("#8e9797"),.42,.65);dark=mat(Color("#252820"),.83);resin=mat(Color("#42301e"),.75)
 bark=mat(Color("#74624e"),.9);bark.albedo_texture=load("res://assets/generated/tree-a89-r3/ketapang-bark.jpg");bark.normal_enabled=true;bark.normal_texture=load("res://assets/generated/tree-a89-r3/ketapang-bark-normal.png");bark.normal_scale=.7;bark.cull_mode=BaseMaterial3D.CULL_DISABLED
func block(parent:Node3D,size:Vector3,at:Vector3,m:Material,rotation:Vector3=Vector3.ZERO)->MeshInstance3D:
 var b:=BoxMesh.new();b.size=size;var n:=MeshInstance3D.new();n.mesh=b;n.material_override=m;n.position=at;n.rotation=rotation;parent.add_child(n);return n
func cylinder(parent:Node3D,r:float,h:float,at:Vector3,m:Material,rotation:Vector3=Vector3.ZERO,tip_ratio:float=1.)->void:
 var c:=CylinderMesh.new();c.top_radius=r*tip_ratio;c.bottom_radius=r;c.height=h;c.radial_segments=16;var n:=MeshInstance3D.new();n.mesh=c;n.material_override=m;n.position=at;n.rotation=rotation;parent.add_child(n)
func stand(parent:Node3D,w:float,d:float,h:float)->void:
 for x in [-w*.38,w*.38]:
  for z in [-d*.38,d*.38]:
   block(parent,Vector3(.047,h,.047),Vector3(x,h*.5,z),plank)
   cylinder(parent,.045,.025,Vector3(x,.08,z),metal)
 block(parent,Vector3(w,.05,d),Vector3(0,h,0),plank)
 block(parent,Vector3(w,.04,.04),Vector3(0,h*.48,-d*.38),plank)
func roof(parent:Node3D,w:float,d:float,y:float)->void:
 var theta:=.12;var half:=w*.5
 for sign in [-1.,1.]:
  for i in range(9):
   var z:float=-d*.5+(i+.5)*d/9.
   block(parent,Vector3(half+.026,.013,d/9.+.006),Vector3(sign*half*.5,y-half*.5*sin(theta),z),metal,Vector3(0,0,-sign*theta))
 block(parent,Vector3(.045,.026,d+.04),Vector3(0,y+.006,0),metal)
func apis(parent:Node3D)->void:
 stand(parent,.50,.47,.65)
 var h:float=.65
 # Separate bottom board, genuinely recessed entrance gap and landing board.
 block(parent,Vector3(.43,.028,.39),Vector3(0,h+.04,0),plank)
 block(parent,Vector3(.36,.016,.11),Vector3(0,h+.048,.238),plank)
 block(parent,Vector3(.31,.017,.02),Vector3(0,h+.076,.189),dark)
 for j in range(2):
  var y:float=h+.095+.187*j
  # Separate slatted sides and darker shallow lift recess, not one cube.
  block(parent,Vector3(.40,.178,.36),Vector3(0,y+.087,0),painted)
  block(parent,Vector3(.409,.012,.369),Vector3(0,y+.006,0),plank)
  for side in [-1.,1.]:
   block(parent,Vector3(.018,.028,.112),Vector3(side*.205,y+.105,0),dark)
   block(parent,Vector3(.022,.012,.124),Vector3(side*.209,y+.125,0),plank)
  for x in [-.17,.17]:
   for z in [-.183,.183]:cylinder(parent,.003,.008,Vector3(x,y+.145,z),metal,Vector3(PI*.5,0,0))
 block(parent,Vector3(.43,.035,.40),Vector3(0,h+.49,0),plank)
 roof(parent,.49,.46,h+.56)
func kelulut(parent:Node3D)->void:
 stand(parent,.55,.50,.58)
 var h:=.61
 # Log chamber naturally irregular tapered bark surface; timber honey
 # topping above, small brown resin tube entrance, roof on independent rack.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var side:int=26;var height:float=.35;var r:float=.155
 var ring:Array=[]
 for i in range(side+1):
  var a:float=TAU*i/side;var rr:float=r*(1.+.07*sin(a*5.)+.04*cos(a*9.))
  ring.append(Vector3(rr*cos(a),0,rr*sin(a)))
 for i in range(side):
  var a:Vector3=ring[i]+Vector3.UP*h;var b:Vector3=ring[i+1]+Vector3.UP*h
  var c:Vector3=a*.96+Vector3.UP*(height+h*.04);var d:Vector3=b*.96+Vector3.UP*(height+h*.04)
  var u:float=float(i)/side;var uu:float=float(i+1)/side
  for pair in [[a,Vector2(u,1.)],[b,Vector2(uu,1.)],[c,Vector2(u,0.)],[c,Vector2(u,0.)],[b,Vector2(uu,1.)],[d,Vector2(uu,0.)]]:
   st.set_uv(pair[1]);st.add_vertex(pair[0])
 st.generate_normals();var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();mesh.material_override=bark;parent.add_child(mesh)
 cylinder(parent,.151,.018,Vector3(0,h+.35,0),plank)
 block(parent,Vector3(.34,.12,.32),Vector3(0,h+.42,0),plank)
 block(parent,Vector3(.35,.018,.33),Vector3(0,h+.489,0),dark)
 block(parent,Vector3(.38,.026,.36),Vector3(0,h+.511,0),plank)
 cylinder(parent,.012,.06,Vector3(.022,h+.21,.169),resin,Vector3(PI*.5,0,0),.7)
 cylinder(parent,.007,.002,Vector3(.022,h+.21,.202),dark,Vector3(PI*.5,0,0))
 for x in [-.24,.24]:
  for z in [-.20,.20]:block(parent,Vector3(.035,.69,.035),Vector3(x,h+.35,z),plank)
 roof(parent,.65,.58,h+.76)
func build(sites:Array)->void:
 prepare()
 for p in sites:
  var node:=Node3D.new();var species:String=p.species
  node.name="ApisCeranaEmptyHive" if species=="Apis cerana" else "KelulutEmptyLogHive"
  node.position=Vector3(float(p.x)-200.,.04,float(p.y)-125.)
  # Original Apis entrance away from residence eastward; points exact.
  node.rotation.y=-PI*.5 if species=="Apis cerana" else PI
  add_child(node)
  if species=="Apis cerana":apis(node)
  else:kelulut(node)
  placements.append({"species":species,"x":p.x,"z":p.y,"empty_hive":true})
 assert(placements.size()==18)

