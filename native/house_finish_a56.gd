extends Node3D
class_name HouseFinishA56
const BASE="res://assets/generated/"
var plaster:StandardMaterial3D
var wood:StandardMaterial3D
var stone:StandardMaterial3D
var backing:StandardMaterial3D
var boards:Array[Dictionary]=[]
var stone_triangles:int=0
var board_count:int=0
var depth_map:Image
func setup_materials()->void:
 plaster=StandardMaterial3D.new();plaster.albedo_texture=load(BASE+"house-a56/mineral-plaster-albedo.png");plaster.normal_enabled=true;plaster.normal_texture=load(BASE+"house-a15/materials/white_plaster_02/nor_gl.jpg");plaster.normal_scale=.22;plaster.roughness_texture=load(BASE+"house-a15/materials/white_plaster_02/rough.jpg");plaster.roughness=.92;plaster.uv1_triplanar=true;plaster.uv1_world_triplanar=true;plaster.uv1_scale=Vector3.ONE*.85;plaster.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 wood=StandardMaterial3D.new();wood.albedo_color=Color("#b89b7e");wood.albedo_texture=load(BASE+"house-a56/vertical-timber-albedo.jpg");wood.normal_enabled=true;wood.normal_texture=load(BASE+"house-a56/vertical-timber-normal.png");wood.normal_scale=.45;wood.roughness_texture=load(BASE+"house-a56/vertical-timber-rough.png");wood.roughness=.80;wood.uv1_triplanar=true;wood.uv1_world_triplanar=true;wood.uv1_scale=Vector3(.72,.55,.72);wood.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;wood.vertex_color_use_as_albedo=true
 stone=StandardMaterial3D.new();stone.albedo_texture=load(BASE+"house-a56/stone-neutral-albedo.jpg");stone.normal_enabled=true;stone.normal_texture=load(BASE+"house-materials/rock_wall_14/nor_gl.jpg");stone.normal_scale=.36;stone.roughness_texture=load(BASE+"house-materials/rock_wall_14/rough.jpg");stone.roughness=.89;stone.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 backing=StandardMaterial3D.new();backing.albedo_color=Color("#332c25");backing.roughness=.9
 var height:Texture2D=load(BASE+"house-materials/rock_wall_14/displacement.jpg");assert(height);depth_map=height.get_image();if depth_map.is_compressed():depth_map.decompress()
func add_board_panel(center:Vector3,width:float,height:float,rotation:float)->void:
 if width<.045 or height<.04:return
 var b:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(width,height,.012);box.material=backing;b.mesh=box;b.position=center;b.rotation.y=rotation;add_child(b)
 var n:=maxi(1,ceili(width/.146));var step:float=width/n;var basis:=Basis(Vector3.UP,rotation)
 for edge in [-1.,1.]:
  var flashing:=MeshInstance3D.new();var cap:=BoxMesh.new();cap.size=Vector3(width+.006,.023,.042);cap.material=backing;flashing.mesh=cap;flashing.position=center+basis*Vector3(0.,edge*(height*.5-.007),.014);flashing.rotation.y=rotation;add_child(flashing)
 for edge in [-1.,1.]:
  var flashing:=MeshInstance3D.new();var cap:=BoxMesh.new();cap.size=Vector3(.026,height,.040);cap.material=backing;flashing.mesh=cap;flashing.position=center+basis*Vector3(edge*(width*.5+.003),0.,.014);flashing.rotation.y=rotation;add_child(flashing)
 for i in range(n):
  var c:=center+basis*Vector3(-width*.5+(i+.5)*step,0.,.018);boards.append({"position":c,"basis":basis*Basis.from_scale(Vector3(step-.006,height,.029)),"tone":.88+.13*fposmod(sin(float(board_count)*87.41)*42852.185,1.)});board_count+=1
func bake_boards()->void:
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;var bevel:=EstateDoor.new();var mesh:=bevel.beveled_box(Vector3.ONE,.025,wood);bevel.free();mm.mesh=mesh;mm.instance_count=boards.size()
 for i in range(boards.size()):
  var a:Dictionary=boards[i];mm.set_instance_transform(i,Transform3D(a.basis,a.position));var t:float=a.tone;mm.set_instance_color(i,Color(t,t,t))
 var node:=MultiMeshInstance3D.new();node.name="PhysicalVerticalTimberCladding";node.multimesh=mm;add_child(node)
func depth_at(u:float,v:float)->float:
 var x:=posmod(int(fposmod(u,1.)*depth_map.get_width()),depth_map.get_width());var y:=posmod(int(fposmod(v,1.)*depth_map.get_height()),depth_map.get_height());return depth_map.get_pixel(x,y).r
func stone_panel(center:Vector3,width:float,height:float,rotation:float)->void:
 if width<.10 or height<.07:return
 var nx:=ceili(width/.028);var ny:=ceili(height/.028);var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(stone)
 for iy in range(ny):
  for ix in range(nx):
   for q in [Vector2i(ix,iy),Vector2i(ix,iy+1),Vector2i(ix+1,iy),Vector2i(ix+1,iy),Vector2i(ix,iy+1),Vector2i(ix+1,iy+1)]:
    var p:=Vector2(float(q.x)/nx*width,float(q.y)/ny*height);var uv:=Vector2(p.x/2.5,1.-p.y/2.5);st.set_uv(uv);st.add_vertex(Vector3(p.x-width*.5,p.y-height*.5,.016+depth_at(uv.x,uv.y)*.046))
 st.index();st.generate_normals();st.generate_tangents();var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.position=center;mi.rotation.y=rotation;add_child(mi);stone_triangles+=nx*ny*2
func apply_house(home:EstateHomesteadA30)->void:
 setup_materials();var h:HouseA15Builder=home.house;var old:StandardMaterial3D=h.mats.plaster;old.albedo_texture=plaster.albedo_texture;old.albedo_color=Color.WHITE;old.normal_scale=plaster.normal_scale;old.uv1_scale=plaster.uv1_scale
 # Exact original openings, no replacement of collisions or doors/windows. Timber only on the courtyard wing; preserve mineral walls on main volume.
 for w in h.plan.walls:
  if w.id not in ["wing-west","wing-south","court-facing","main-west","north","east"]:continue
  var xaxis:bool=w.axis=="x";var rot:float=0. if w.id in ["court-facing","wing-south"] else PI if w.id=="north" else -PI*.5 if w.id in ["wing-west","main-west"] else PI*.5
  var n:=Basis(Vector3.UP,rot)*Vector3(0,0,1);var start:float=w.start;var intervals:Array=[];var op:Array=w.openings.duplicate();op.sort_custom(func(a,b):return a.start<b.start)
  for o in op:
   if float(o.start)>start:intervals.append([start,float(o.start),0.,2.8])
   if o.kind=="window":
    intervals.append([float(o.start),float(o.end),0.,float(o.sill)]);intervals.append([float(o.start),float(o.end),float(o.sill)+float(o.height),2.8])
   else:intervals.append([float(o.start),float(o.end),float(o.height),2.8])
   start=float(o.end)
  if float(w.end)>start:intervals.append([start,float(w.end),0.,2.8])
  for a in intervals:
   var length:float=a[1]-a[0];var mid:float=(a[0]+a[1])*.5;var p:=h.at(mid,w.fixed,h.floor_y) if xaxis else h.at(w.fixed,mid,h.floor_y);p+=n*(float(w.thickness)*.5+.009)
   if w.id=="wing-west" and a[3]-a[2]>.04:
    var low:float=maxf(.28,a[2]);var high:float=a[3]-.014;if high>low:add_board_panel(p+Vector3.UP*((low+high)*.5),length-.026,high-low,rot)
   if a[2]<.001:
    var high:float=minf(.27,a[3]-.012);if high>.075:stone_panel(p+Vector3.UP*(high*.5),length-.018,high,rot)
 bake_boards();print("A56_FINISH physical boards=",board_count," displaced stone triangles=",stone_triangles)

func add_warm_facade_lamps(rig:EstateLightingA55,home:EstateHomesteadA30)->void:
 # Shielded directional sconces on solid wall intervals only. Actual lighting
 # brings grain out of the courtyard wing instead of placing glowing decals.
 for z in [12.40,14.62,17.70]:
  var n:=rig.local_holder("WingWallShieldedSconce",home.house.at(6.80,z,2.20));var m:=rig.fixture_material(Color("#ffddb4"));n.rotation.y=-PI*.5
  rig.box_at(n,Vector3(0,.04,-.035),Vector3(.18,.17,.13),rig.dark_trim);rig.cylinder_at(n,Vector3(0,-.055,.018),.067,.065,.023,m);rig.fixture_count+=1;rig.spot_at(n,Vector3(0,-.076,.018),Vector3(-.33,-1.,0),Color("#ffcf9a"),.95,3.6,"outside",m);rig.omni_at(n,Vector3(0,-.10,.025),Color("#ffdba5"),.09,1.8,"outside")
 rig.apply(rig.clock.sample())
