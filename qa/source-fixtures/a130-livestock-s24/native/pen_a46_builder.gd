extends Node3D
class_name PenA46Builder
const BASE:="res://assets/generated/"
var fence_gate:PenGateA46
var steel:StandardMaterial3D
var concrete:StandardMaterial3D
var wood:StandardMaterial3D
var roof:StandardMaterial3D
var wall:StandardMaterial3D
var wire:StandardMaterial3D
var water:StandardMaterial3D
var batch:Dictionary={}
var colliders:int=0
var physical_shelters:int=0
var furnishing_count:int=0
# S23: retain the actual transforms passed into the source box batch; dummy
# headless renderer cannot read MultiMesh transforms back. No geometry change.
var nest_source_receipts:Dictionary={}
func plain(c:Color,rough:float,metal:float=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=rough;m.metallic=metal;return m
func photo(c:Color,name:String,normal:String,scale:float,rough:float,metal:float=0.)->StandardMaterial3D:
 var m:=plain(c,rough,metal);m.albedo_texture=load(BASE+name);m.normal_enabled=true;m.normal_texture=load(BASE+normal);m.normal_scale=.43;m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*scale;return m
func setup_materials()->void:
 steel=plain(Color("#485653"),.61,.54);concrete=photo(Color("#c0bdb0"),"crop-a16/concrete-neutral.jpg","crop-a16/concrete_floor-nor_gl.jpg",.57,.91)
 wood=photo(Color("#ad9876"),"house-materials/brown_planks_08/diffuse.jpg","house-materials/brown_planks_08/nor_gl.jpg",.80,.88)
 roof=photo(Color("#6b7572"),"workshop-a17/materials/corrugated_iron-diffuse.jpg","workshop-a17/materials/corrugated_iron-nor_gl.jpg",.68,.72,.44)
 wall=photo(Color("#a5aca0"),"workshop-a17/materials/corrugated_iron-diffuse.jpg","workshop-a17/materials/corrugated_iron-nor_gl.jpg",.76,.84,.30)
 water=plain(Color("#63796b"),.27,.10)
 var im:=Image.create(128,128,true,Image.FORMAT_RGBA8)
 for y in range(128):
  for x in range(128):
   var a:float=1. if x%16<1 or y%16<1 else 0.;im.set_pixel(x,y,Color(.46,.52,.50,a))
 im.generate_mipmaps();wire=plain(Color.WHITE,.68,.56);wire.albedo_texture=ImageTexture.create_from_image(im);wire.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;wire.alpha_scissor_threshold=.25;wire.cull_mode=BaseMaterial3D.CULL_DISABLED
func box(pos:Vector3,size:Vector3,mat:Material,solid:bool=false,rot:Basis=Basis.IDENTITY)->void:
 if not batch.has(mat):batch[mat]=[]
 batch[mat].append(Transform3D(rot.scaled_local(size),pos))
 if solid:
  var body:=StaticBody3D.new();body.transform=Transform3D(rot,pos);body.collision_layer=1;body.collision_mask=0;var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;cs.shape=sh;body.add_child(cs);add_child(body);colliders+=1
func beam(a:Vector3,b:Vector3,w:float,mat:Material)->void:
 var y:Vector3=(b-a).normalized();var f:=Vector3.FORWARD if absf(y.dot(Vector3.FORWARD))<.9 else Vector3.RIGHT;var x:=y.cross(f).normalized();box((a+b)*.5,Vector3(w,a.distance_to(b),w),mat,false,Basis(x,y,x.cross(y).normalized()))
func mesh_panel(a:Vector3,b:Vector3,h:float)->void:
 var d:=b-a;var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(d.length(),h-.12);var m:=wire.duplicate() as StandardMaterial3D;m.uv1_scale=Vector3(d.length()/.50,h/.50,1.);q.material=m;n.mesh=q;n.position=(a+b)*.5+Vector3.UP*(h*.5+.06);n.rotation.y=atan2(-d.z,d.x);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)
func fence_line(a:Vector3,b:Vector3,h:float,poultry:bool)->void:
 var span:=a.distance_to(b);if span<.08:return
 var d:Vector3=(b-a).normalized();var angle:=atan2(-d.z,d.x);var rot:=Basis(Vector3.UP,angle);var n:=ceili(span/2.6)
 for i in range(n+1):
  var p:=a.lerp(b,float(i)/n);box(p+Vector3.UP*(h*.5),Vector3(.075,h+.10,.075),steel);box(p+Vector3.UP*.065,Vector3(.24,.13,.24),concrete)
 for i in range(n):
  var p0:=a.lerp(b,float(i)/n);var p1:=a.lerp(b,float(i+1)/n);var mid:=(p0+p1)*.5;var l:=p0.distance_to(p1)
  for y in ([.13,h-.04] if poultry else [.28,h*.58,h-.04]):box(mid+Vector3.UP*y,Vector3(l,.045,.045),steel,false,rot)
  if poultry:mesh_panel(p0,p1,h)
 # Collision is sized to the fence, not the entire pen.
 var c:Vector3=(a+b)*.5+Vector3.UP*h*.5
 var body:=StaticBody3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(span,h,.10);var cs:=CollisionShape3D.new();cs.shape=sh;body.transform=Transform3D(rot,c);body.collision_layer=1;body.collision_mask=0;body.add_child(cs);add_child(body);colliders+=1
func build_fence(size:Vector2,poultry:bool,east_gate:bool=false)->void:
 setup_materials()
 var x:=size.x;var z:=size.y;var h:=1.75 if poultry else 1.42
 var gate_z:float=minf(z*.36,14.)
 fence_line(Vector3.ZERO,Vector3(x,0,0),h,poultry);fence_line(Vector3(x,0,z),Vector3(0,0,z),h,poultry)
 var gate_x:float=x if east_gate else 0.
 var closed_x:float=0. if east_gate else x
 fence_line(Vector3(closed_x,0,0),Vector3(closed_x,0,z),h,poultry)
 fence_line(Vector3(gate_x,0,0),Vector3(gate_x,0,gate_z-PenGateA46.WIDTH*.5),h,poultry);fence_line(Vector3(gate_x,0,gate_z+PenGateA46.WIDTH*.5),Vector3(gate_x,0,z),h,poultry)
 fence_gate=PenGateA46.new();fence_gate.height=h;fence_gate.poultry=poultry;fence_gate.material=steel
 var m:=wire.duplicate() as StandardMaterial3D;m.uv1_scale=Vector3(PenGateA46.WIDTH/.50,h/.50,1.);fence_gate.mesh_material=m;fence_gate.position=Vector3(gate_x,0,gate_z);fence_gate.rotation.y=PI if east_gate else 0.;add_child(fence_gate)
 flush()
func build_shelter(center:Vector3,w:float,d:float,h:float,poultry:bool,kind:String)->void:
 var y:=center.y;var floor:=y+.11;var eave:=y+h*.80;var rise:=h*.22;var ridge:=eave+rise
 box(center+Vector3.UP*.055,Vector3(w,.11,d),concrete,true)
 entry_ramp(center,w,d)
 # Portal frames, roof pitch and extended eaves. Position in metres.
 var left:float=center.x-w*.5+.12;var right:float=center.x+w*.5-.12
 for j in range(ceili(d/3.3)+1):
  var z:float=center.z-d*.5+float(j)/ceili(d/3.3)*d
  for x in [left,right]:
   box(Vector3(x,(floor+eave)*.5,z),Vector3(.12,eave-floor,.12),steel)
   beam(Vector3(x,eave,z),Vector3(center.x,ridge,z),.095,steel)
  beam(Vector3(left,eave,z),Vector3(right,eave,z),.088,steel)
 var angle:=atan2(rise,w*.5+.25);var sw:float=(w*.5+.30)/cos(angle)
 for sign in [-1.,1.]:
  var p:=Vector3(center.x+sign*(w*.25+.14),eave+rise*.50,center.z);box(p,Vector3(sw,.07,d+.75),roof,false,Basis(Vector3.FORWARD,-sign*angle))
  box(Vector3(center.x+sign*(w*.5+.29),eave-.07,center.z),Vector3(.10,.12,d+.75),steel)
 var back:=center.z-d*.5+.06;var lower:=1.20 if poultry else .86
 box(Vector3(center.x,floor+lower*.5,back),Vector3(w,lower,.13),wood,true)
 if poultry:
  box(Vector3(center.x,floor+(eave-floor+lower)*.5,back),Vector3(w,eave-floor-lower,.07),wall)
  for x in [left,right]:
   box(Vector3(x,floor+.47,center.z),Vector3(.095,.94,d),wood,true)
   mesh_panel(Vector3(x,floor+.94,center.z-d*.5),Vector3(x,floor+.94,center.z+d*.5),eave-floor-.94)
  # Real nest boxes and perches on rear side, central floor clear.
  for j in range(maxi(2,floori(w/.7))):
   var x:=center.x-w*.5+.40+j*.64
   var boards:Array[Transform3D]=[]
   box(Vector3(x,floor+.43,back+.40),Vector3(.58,.07,.63),wood)
   boards.append(batch[wood].back())
   box(Vector3(x-.28,floor+.61,back+.40),Vector3(.055,.40,.63),wood)
   boards.append(batch[wood].back())
   box(Vector3(x,floor+.82,back+.40),Vector3(.58,.07,.63),wood);furnishing_count+=1
   boards.append(batch[wood].back())
   if not nest_source_receipts.has(kind):nest_source_receipts[kind]={}
   nest_source_receipts[kind][j]=boards
  for z in [back+1.25,back+2.0]:
   if z<center.z+d*.5-.5:box(Vector3(center.x,floor+.67,z),Vector3(w*.70,.055,.07),wood);furnishing_count+=1
 else:
  # Open ruminant sleeping/feeding bay, no closed solid box.
  for x in [left,right]:
   box(Vector3(x,floor+.44,center.z),Vector3(.11,.88,d),wood,true)
  var trough_w:float=w*.70;var z:=back+.72
  box(Vector3(center.x,floor+.15,z),Vector3(trough_w,.27,.65),concrete,true)
  for offset in [-.31,.31]:box(Vector3(center.x,floor+.39,z+offset),Vector3(trough_w,.25,.09),concrete)
  box(Vector3(center.x,floor+.29,z),Vector3(trough_w-.10,.035,.52),wood);furnishing_count+=1
 # Separate water trough, physically bounded.
 var p:=Vector3(center.x+w*.33,floor+.17,center.z+d*.22);box(p,Vector3(.70,.32,1.18),concrete,true)
 box(p+Vector3.UP*.17,Vector3(.59,.02,1.02),water);furnishing_count+=1
 physical_shelters+=1
 flush()
func flush()->void:
 for m in batch:
  var b:=BoxMesh.new();b.size=Vector3.ONE;b.material=m;var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=b;mm.instance_count=batch[m].size()
  for i in range(mm.instance_count):mm.set_instance_transform(i,batch[m][i])
  var n:=MultiMeshInstance3D.new();n.multimesh=mm;add_child(n)
 batch.clear()

func entry_ramp(c:Vector3,w:float,d:float)->void:
 var half:float=minf(w*.5-.20,1.70);var z:float=c.z+d*.5
 var a:=Vector3(c.x-half,c.y+.11,z);var b:=Vector3(c.x+half,c.y+.11,z);var cc:=Vector3(c.x+half,c.y+.001,z+.61);var e:=Vector3(c.x-half,c.y+.001,z+.61)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(concrete)
 for v in [a,b,cc,a,cc,e]:st.set_uv(Vector2(v.x,v.z));st.add_vertex(v)
 st.generate_normals();st.generate_tangents();var n:=MeshInstance3D.new();n.mesh=st.commit();add_child(n);n.create_trimesh_collision();colliders+=1
