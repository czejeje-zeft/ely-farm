extends Node3D
class_name SedanA36Builder
# Original unbranded, real-meter parametric sedan. Exterior panels, glass,
# wheels/steering axes, seats and doors are separate physical geometry.
const LENGTH:float=4.72
const WIDTH:float=1.86
const WHEEL_R:float=.335
const WHEEL_W:float=.225
const AXLES:Array=[-1.38,1.39]
var mats:Dictionary={}
var wheels:Array[Node3D]=[]
var steering:Array[Node3D]=[]
var doors:Array[Node3D]=[]
var body_parts:Node3D
var cabin:Node3D
var front_lamps:Array[StandardMaterial3D]=[]
var rear_lamps:Array[StandardMaterial3D]=[]
var stations:Array=[
 [-2.36,.73,.64],[-2.30,.76,.68],[-2.18,.85,.74],[-1.90,.90,.79],[-1.35,.94,.83],[-.83,.93,.86],[-.35,.92,.86],[.35,.92,.86],[.92,.93,.84],[1.40,.94,.79],[1.87,.90,.77],[2.18,.85,.73],[2.32,.74,.66],[2.36,.73,.63]]
func material(c:Color,rough:float,metal:float=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=rough;m.metallic=metal;m.metallic_specular=.45;return m
func build()->void:
 var paint:=material(Color("#355571"),.31,.32);paint.clearcoat_enabled=true;paint.clearcoat=.74;paint.clearcoat_roughness=.24
 mats={"paint":paint,"rubber":material(Color("#242729"),.87),"black":material(Color("#181d21"),.65),"trim":material(Color("#40464a"),.48,.32),"alloy":material(Color("#a3aeb5"),.31,.82),"brake":material(Color("#66696a"),.58,.76),"seat":material(Color("#34363b"),.76),"interior":material(Color("#333a43"),.72),"seam":material(Color("#152027"),.78),"chrome":material(Color("#bdc5c9"),.21,.93)}
 var glass:=material(Color(.27,.36,.39,.42),.15,.08);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.cull_mode=BaseMaterial3D.CULL_DISABLED;mats["glass"]=glass
 var head:=material(Color("#e0edf0"),.16,.12);head.emission_enabled=true;head.emission=Color("#e8f2f5");head.emission_energy_multiplier=.16;mats["head"]=head;front_lamps.append(head)
 var red:=material(Color("#b71f27"),.28,.2);red.emission_enabled=true;red.emission=Color("#cf2530");red.emission_energy_multiplier=.12;mats["red"]=red;rear_lamps.append(red)
 body_parts=Node3D.new();body_parts.name="BodyPanels";add_child(body_parts)
 cabin=Node3D.new();cabin.name="CabinAndInterior";add_child(cabin)
 # Visible body surface with wheel cut-outs; split the four side-door panels.
 for side in [-1.,1.]:
  side_panel(body_parts,side,-2.36,-.77,0.)
  side_panel(body_parts,side,1.26,2.36,0.)
  for r in [[-.764,.22],[.228,1.254]]:
   var pivot:=Node3D.new();pivot.name=("Left" if side<0 else "Right")+("FrontDoor" if r[0]<0 else "RearDoor")
   pivot.position=Vector3(side*.86,.65,r[0]);body_parts.add_child(pivot);doors.append(pivot)
   side_panel(pivot,side,r[0],r[1],side*.86)
   # Functional door sill/interior surface, window side glazing attached to the door node.
   var z0:float=r[0]+.015;var z1:float=r[1]-.012
   var inner_z:float=(z0+z1)*.5-r[0];beveled_box(pivot,Vector3(.10,.30,z1-z0),Vector3(-side*.07,.03,inner_z),mats.interior,.08)
   var upper0:float=maxf(z0,-.22);var upper1:float=minf(z1,.70)
   var glasspts:Array=[Vector3(side*.885,.86,z0),Vector3(side*.885,.86,z1),Vector3(side*.745,roof_height(z1)-.055,z1),Vector3(side*.717,1.37,upper1),Vector3(side*.717,1.37,upper0)]
   polygon(pivot,glasspts,mats.glass,pivot.position)
   var rimline:=PackedVector3Array();for point in glasspts:rimline.append(point-pivot.position)
   rimline.append(glasspts[0]-pivot.position);tube(pivot,rimline,.014,mats.black,10)
   var handle_z:float=z1-.15;beveled_box(pivot,Vector3(.035,.041,.15),Vector3(side*(width_at(handle_z)-.86)+.012*side,.12,handle_z-r[0]),mats.chrome,.02)
  # Curved lower side sill, arch edge cladding, and wheel well without fake disks.
  for axle in AXLES:
   var arc:PackedVector3Array=[]
   for k in range(33):
    var a:float=PI*float(k)/32.;var z:float=axle+cos(a)*.407;arc.append(Vector3(side*width_at(z)*.981,.337+sin(a)*.407,z))
   tube(body_parts,arc,.022,mats.black,8)
  beveled_box(body_parts,Vector3(.095,.12,1.62),Vector3(side*.855,.282,.20),mats.black,.035)
 # Hood and trunk top surfaces, smoothly curved roof skin.
 deck(-2.36,-.77,.043,mats.paint)
 deck(1.26,2.36,.027,mats.paint)
 # Cabin floor plus separately shaped dashboard, center console, wheel and seats.
 beveled_box(cabin,Vector3(1.48,.14,2.05),Vector3(0,.48,.22),mats.interior,.08)
 beveled_box(cabin,Vector3(1.45,.24,.30),Vector3(0,.82,-.61),mats.interior,.10)
 beveled_box(cabin,Vector3(.30,.26,1.08),Vector3(0,.64,.10),mats.black,.08)
 for s in [-1.,1.]:
  for z in [-.18,.72]:seat(cabin,s*.42,z)
 for x in [-.38,-.12,.12,.38]:
  beveled_box(cabin,Vector3(.16,.045,.025),Vector3(x,.84,-.44),mats.black,.008)
  for k in range(3):beveled_box(cabin,Vector3(.14,.005,.008),Vector3(x,.829+k*.012,-.423),mats.chrome,.002)
 beveled_box(cabin,Vector3(.23,.16,.04),Vector3(0,.91,-.435),mats.black,.016)
 beveled_box(cabin,Vector3(.19,.12,.009),Vector3(0,.92,-.409),mats.glass,.008)
 beam(cabin,Vector3(0,.76,.03),Vector3(0,.90,-.01),.023,mats.chrome);ellipsoid(cabin,Vector3(0,.92,-.01),Vector3(.045,.05,.042),mats.black)
 var wheel:=Node3D.new();wheel.position=Vector3(-.42,.99,-.42);wheel.rotation.x=-.30;cabin.add_child(wheel)
 torus(wheel,Vector3.ZERO,.147,.018,mats.black,Vector3(0,0,1))
 for a in [PI*.25,PI*.75,PI*1.5]:
  beam(wheel,Vector3.ZERO,Vector3(cos(a)*.135,sin(a)*.135,0),.023,mats.trim)
 beveled_box(wheel,Vector3(.095,.08,.055),Vector3.ZERO,mats.black,.03)
 # Glass and roof are separated; pillars trace the glazing with smooth tubes.
 var windshield:Array=[Vector3(-.88,.855,-.765),Vector3(.88,.855,-.765),Vector3(.70,1.385,-.23),Vector3(-.70,1.385,-.23)]
 var backglass:Array=[Vector3(-.70,1.386,.69),Vector3(.70,1.386,.69),Vector3(.88,.842,1.255),Vector3(-.88,.842,1.255)]
 surface_quad(cabin,windshield,mats.glass);surface_quad(cabin,backglass,mats.glass)
 for side in [-1.,1.]:
  for path in [[Vector3(side*.88,.855,-.765),Vector3(side*.71,1.38,-.23)],[Vector3(side*.72,1.38,-.23),Vector3(side*.72,1.38,.69)],[Vector3(side*.72,1.386,.69),Vector3(side*.88,.842,1.255)],[Vector3(side*.89,.86,.22),Vector3(side*.72,1.44,.22)]]:
   var arr:=PackedVector3Array(path);tube(cabin,arr,.035,mats.paint,10)
 roof()
 for side in [-1.,1.]:
  polygon(cabin,[Vector3(side*.88,.86,-.765),Vector3(side*.82,.86,-.68),Vector3(side*.715,1.39,-.19),Vector3(side*.705,1.40,-.25)],mats.paint)
  polygon(cabin,[Vector3(side*.72,1.40,.64),Vector3(side*.735,1.38,.78),Vector3(side*.88,.84,1.255),Vector3(side*.87,.84,1.12)],mats.paint)
  beveled_box(cabin,Vector3(.09,.065,.99),Vector3(side*.708,1.40,.23),mats.paint,.024)
  beveled_box(cabin,Vector3(.032,.54,.075),Vector3(side*.77,1.13,.224),mats.black,.012)
 front_rear()
 for side in [-1.,1.]:
  for axle in AXLES:wheel_assembly(side,axle)
 # Actual mechanical body dimensions; rideable controller is separate work.
func sample(z:float,index:int)->float:
 for i in range(stations.size()-1):
  var a:Array=stations[i];var b:Array=stations[i+1]
  if z<=b[0]:
   var dx:float=float(b[0])-float(a[0]);var t:float=clampf((z-float(a[0]))/dx,0.,1.)
   var slope:float=(float(b[index])-float(a[index]))/dx;var left:float=slope;var right:float=slope
   if i>0:
    var prev:Array=stations[i-1];var sp:float=(float(a[index])-float(prev[index]))/(float(a[0])-float(prev[0]))
    left=0. if sp*slope<=0. else (2.*sp*slope/(sp+slope))
   if i+2<stations.size():
    var nx:Array=stations[i+2];var sn:float=(float(nx[index])-float(b[index]))/(float(nx[0])-float(b[0]))
    right=0. if sn*slope<=0. else (2.*sn*slope/(sn+slope))
   var t2:float=t*t;var t3:float=t2*t
   return (2.*t3-3.*t2+1.)*float(a[index])+(t3-2.*t2+t)*dx*left+(-2.*t3+3.*t2)*float(b[index])+(t3-t2)*dx*right
 return float(stations[-1][index])
func width_at(z:float)->float:return sample(z,1)
func belt(z:float)->float:return sample(z,2)
func roof_height(z:float)->float:
 if z<-.23:return lerpf(.86,1.42,smoothstep(-.77,-.23,z))
 if z>.69:return lerpf(1.42,.85,smoothstep(.69,1.26,z))
 return 1.43
func low(z:float)->float:
 var h:float=.255
 for a in AXLES:
  var d:float=absf(z-a)
  if d<.41:h=maxf(h,.337+sqrt(maxf(0.,.41*.41-d*d)))
 return minf(h,belt(z)-.045)
func side_pt(side:float,z:float,t:float)->Vector3:
 var y:float=lerpf(low(z),belt(z),t);var x:float=width_at(z)*(.91+.07*sin(t*PI*.8)+.035*t)
 return Vector3(side*x,y,z)
func side_panel(parent:Node3D,side:float,start:float,end:float,local_x:float)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var steps:int=maxi(3,ceili((end-start)*60.));var pivot:Vector3=parent.position if parent!=body_parts else Vector3.ZERO
 for j in range(steps):
  var z0:float=lerpf(start,end,float(j)/steps);var z1:float=lerpf(start,end,float(j+1)/steps)
  for i in range(8):
   var t0:float=float(i)/8.;var t1:float=float(i+1)/8.
   var a:=side_pt(side,z0,t0)-pivot;var b:=side_pt(side,z1,t0)-pivot;var c:=side_pt(side,z1,t1)-pivot;var d:=side_pt(side,z0,t1)-pivot
   quad_tri(st,a,b,c,d,side<0)
 st.generate_normals();st.generate_tangents();finish(parent,st,mats.paint)
func deck(start:float,end:float,arch:float,m:Material)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var count:int=ceili((end-start)*52)
 for j in range(count):
  var z0:float=lerpf(start,end,float(j)/count);var z1:float=lerpf(start,end,float(j+1)/count)
  for i in range(20):
   var u0:float=-1.+2.*float(i)/20.;var u1:float=-1.+2.*float(i+1)/20.
   var a:=Vector3(width_at(z0)*u0,belt(z0)+arch*(1.-u0*u0),z0);var b:=Vector3(width_at(z1)*u0,belt(z1)+arch*(1.-u0*u0),z1);var c:=Vector3(width_at(z1)*u1,belt(z1)+arch*(1.-u1*u1),z1);var d:=Vector3(width_at(z0)*u1,belt(z0)+arch*(1.-u1*u1),z0)
   quad_tri(st,a,b,c,d,true)
 st.generate_normals();st.generate_tangents();finish(body_parts,st,m)
func roof()->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(40):
  var z0:float=-.23+.92*j/40.;var z1:float=-.23+.92*(j+1)/40.
  for i in range(24):
   var u0:float=-1.+2.*i/24.;var u1:float=-1.+2.*(i+1)/24.
   var a:=Vector3(.725*u0,1.415+.048*(1.-u0*u0),z0);var b:=Vector3(.725*u0,1.415+.048*(1.-u0*u0),z1);var c:=Vector3(.725*u1,1.415+.048*(1.-u1*u1),z1);var d:=Vector3(.725*u1,1.415+.048*(1.-u1*u1),z0)
   quad_tri(st,a,b,c,d,true)
 st.generate_normals();st.generate_tangents();finish(cabin,st,mats.paint)
func front_rear()->void:
 # Rounded front/rear fascia skin closes the shell to the bumper.
 for side_z in [-1.,1.]:
  var end_z:float=side_z*2.35;var mat:Material=mats.paint
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for ix in range(32):
   var u0:float=-1.+2.*ix/32.;var u1:float=-1.+2.*(ix+1)/32.
   for iy in range(10):
    var t0:float=float(iy)/10.;var t1:float=float(iy+1)/10.
    var pts:Array=[]
    for uv in [Vector2(u0,t0),Vector2(u1,t0),Vector2(u1,t1),Vector2(u0,t1)]:
     var u:float=uv.x;var t:float=uv.y
     pts.append(Vector3(u*(.74+.045*sin(t*PI)),lerpf(.29,belt(end_z)+.018,t),end_z+side_z*(.025*sin(t*PI)-.040*u*u)))
    quad_tri(st,pts[0],pts[1],pts[2],pts[3],side_z>0.)
  st.generate_normals();st.generate_tangents();finish(body_parts,st,mat)
 # Sculpted fascia closes deck ends. Wide dark cooling intake with 3D slats.
 for sign in [-1.,1.]:
  var z:float=sign*2.19
  beveled_box(body_parts,Vector3(1.44,.38,.18),Vector3(0,.515,z),mats.paint,.13)
  beveled_box(body_parts,Vector3(1.48,.14,.20),Vector3(0,.305,z),mats.black,.06)
  for side in [-1.,1.]:
   var lamp_m:Material=mats.head if sign<0 else mats.red
   var housing:=beveled_box(body_parts,Vector3(.43,.145,.10),Vector3(side*.55,.665,z+sign*.10),mats.black,.045)
   beveled_box(body_parts,Vector3(.39,.107,.064),Vector3(side*.55,.68,z+sign*.15),lamp_m,.038)
   if sign<0:
    for x in [-.06,.06]:ellipsoid(body_parts,Vector3(side*.55+x,.68,z-.192),Vector3(.046,.046,.022),mats.head)
  if sign<0:
   beveled_box(body_parts,Vector3(.96,.245,.065),Vector3(0,.46,z-.16),mats.black,.05)
   for i in range(6):beveled_box(body_parts,Vector3(.87,.015,.025),Vector3(0,.375+i*.031,z-.198),mats.trim,.006)
  else:
   beveled_box(body_parts,Vector3(.46,.145,.023),Vector3(0,.51,z+.135),mats.black,.03)
 for side in [-1.,1.]:
  beam(body_parts,Vector3(side*.88,.90,-.57),Vector3(side*1.02,.98,-.55),.045,mats.black)
  ellipsoid(body_parts,Vector3(side*1.00,.99,-.55),Vector3(.11,.074,.125),mats.paint)
  beveled_box(body_parts,Vector3(.16,.10,.015),Vector3(side*1.00,.99,-.43),mats.chrome,.02)
func seat(p:Node3D,x:float,z:float)->void:
 beveled_box(p,Vector3(.45,.16,.47),Vector3(x,.65,z),mats.seat,.09)
 var back:=beveled_box(p,Vector3(.44,.53,.15),Vector3(x,.90,z+.19),mats.seat,.085);back.rotation.x=-.12
 beveled_box(p,Vector3(.235,.18,.14),Vector3(x,1.245,z+.23),mats.seat,.065)
 for side in [-1.,1.]:
  beveled_box(p,Vector3(.07,.37,.17),Vector3(x+side*.175,.87,z+.16),mats.seat,.035)
  tube(p,PackedVector3Array([Vector3(x+side*.132,.73,z-.18),Vector3(x+side*.132,.74,z+.13),Vector3(x+side*.132,.92,z+.132),Vector3(x+side*.132,1.12,z+.19)]),.003,mats.trim,6)
func wheel_assembly(side:float,axle:float)->void:
 var s:=Node3D.new();s.name="SteeringPivot";s.position=Vector3(side*.79,WHEEL_R,axle);add_child(s);steering.append(s)
 var w:=Node3D.new();w.name="RollingWheel";s.add_child(w);wheels.append(w)
 # Tire profile across width around rolling X axis; curved 3D shoulder.
 var profile:Array=[[-.119,.236],[-.118,.285],[-.101,.317],[-.075,.332],[0.,.337],[.075,.332],[.101,.317],[.118,.285],[.119,.236]]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(100):
  var a0:float=TAU*i/100.;var a1:float=TAU*(i+1)/100.
  for j in range(profile.size()-1):
   var q:Array=profile[j];var q2:Array=profile[j+1]
   quad_tri(st,Vector3(q[0],cos(a0)*q[1],sin(a0)*q[1]),Vector3(q[0],cos(a1)*q[1],sin(a1)*q[1]),Vector3(q2[0],cos(a1)*q2[1],sin(a1)*q2[1]),Vector3(q2[0],cos(a0)*q2[1],sin(a0)*q2[1]),true)
 st.generate_normals();st.generate_tangents();finish(w,st,mats.rubber)
 # Real tread ribs sit on the rolling assembly, not baked onto body.
 var tread_mesh:=BoxMesh.new();tread_mesh.size=Vector3(.075,.008,.025);tread_mesh.material=mats.rubber
 var treads:=MultiMesh.new();treads.transform_format=MultiMesh.TRANSFORM_3D;treads.mesh=tread_mesh;treads.instance_count=128
 for i in range(64):
  var a:float=TAU*i/64.
  for j in range(2):
   var side_sign:float=-1. if j==0 else 1.
   treads.set_instance_transform(i*2+j,Transform3D(Basis(Vector3.RIGHT,a),Vector3(side_sign*.062,cos(a)*.335,sin(a)*.335)))
 var tread_batch:=MultiMeshInstance3D.new();tread_batch.multimesh=treads;w.add_child(tread_batch)
 var rim:=Node3D.new();rim.position.x=side*.113;w.add_child(rim)
 torus(rim,Vector3.ZERO,.218,.018,mats.alloy,Vector3.RIGHT)
 torus(rim,Vector3(-side*.025,0,0),.172,.012,mats.trim,Vector3.RIGHT)
 var disc:=CylinderMesh.new();disc.top_radius=.143;disc.bottom_radius=.143;disc.height=.02;disc.radial_segments=64;var dn:=MeshInstance3D.new();dn.mesh=disc;dn.material_override=mats.brake;dn.rotation.z=PI*.5;dn.position.x=-side*.04;rim.add_child(dn)
 for i in range(5):
  var a:float=TAU*i/5.;beam(rim,Vector3.ZERO,Vector3(0,cos(a)*.196,sin(a)*.196),.045,mats.alloy)
  ellipsoid(rim,Vector3(side*.012,cos(a)*.045,sin(a)*.045),Vector3(.018,.012,.012),mats.chrome)
 ellipsoid(rim,Vector3(side*.015,0,0),Vector3(.032,.067,.067),mats.alloy)
func torus(p:Node3D,pos:Vector3,r:float,w:float,m:Material,axis:Vector3)->void:
 var t:=TorusMesh.new();t.inner_radius=r-w;t.outer_radius=r+w;t.rings=64;t.ring_segments=12;var n:=MeshInstance3D.new();n.mesh=t;n.material_override=m;n.position=pos;n.basis=Basis(Quaternion(Vector3.UP,axis.normalized()));p.add_child(n)
func ellipsoid(p:Node3D,pos:Vector3,sc:Vector3,m:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new();var s:=SphereMesh.new();s.radius=1.;s.height=2.;s.radial_segments=32;s.rings=16;n.mesh=s;n.material_override=m;n.position=pos;n.scale=sc;p.add_child(n);return n
func beveled_box(p:Node3D,size:Vector3,pos:Vector3,m:Material,r:float)->MeshInstance3D:
 # Rounded cuboid generated by projecting a subdivided segmented box toward
 # its interior rounded core: bevel geometry, not a hard primitive cube.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var half:=size*.5;var rad:float=minf(r,minf(half.x,minf(half.y,half.z))*.92);var core:=half-Vector3.ONE*rad
 var nseg:int=6
 for axis in range(3):
  for sign in [-1.,1.]:
   var a1:int=(axis+1)%3;var a2:int=(axis+2)%3
   for i in range(nseg):
    for j in range(nseg):
     var verts:Array=[]
     for uv in [Vector2(i,j),Vector2(i+1,j),Vector2(i+1,j+1),Vector2(i,j+1)]:
      var v:=Vector3.ZERO;v[axis]=half[axis]*sign;v[a1]=lerpf(-half[a1],half[a1],uv.x/nseg);v[a2]=lerpf(-half[a2],half[a2],uv.y/nseg)
      var c:=v.clamp(-core,core);verts.append(c+(v-c).normalized()*rad)
     quad_tri(st,verts[0],verts[1],verts[2],verts[3],sign>0)
 st.generate_normals();st.generate_tangents();var n:=finish(p,st,m);n.position=pos;return n
func beam(parent:Node3D,a:Vector3,b:Vector3,r:float,m:Material)->void:
 var d:=b-a;var n:=MeshInstance3D.new();var c:=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r;c.height=d.length();c.radial_segments=12;n.mesh=c;n.material_override=m;n.position=(a+b)*.5;n.basis=Basis(Quaternion(Vector3.UP,d.normalized()));parent.add_child(n)
func tube(p:Node3D,points:PackedVector3Array,r:float,m:Material,seg:int)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings:Array=[]
 for i in range(points.size()):
  var forward:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
  var right:Vector3=forward.cross(Vector3.UP).normalized()
  if right.length()<.1:right=forward.cross(Vector3.RIGHT).normalized()
  var up:Vector3=forward.cross(right).normalized();var ring:PackedVector3Array=[]
  for j in range(seg):
   var a:float=TAU*j/seg;ring.append(points[i]+r*(right*cos(a)+up*sin(a)))
  rings.append(ring)
 for i in range(rings.size()-1):
  for j in range(seg):
   quad_tri(st,rings[i][j],rings[i+1][j],rings[i+1][(j+1)%seg],rings[i][(j+1)%seg],false)
 st.generate_normals();st.generate_tangents();finish(p,st,m)
func polygon(parent:Node3D,points:Array,m:Material,shift:Vector3=Vector3.ZERO)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(1,points.size()-1):
  for v in [points[0],points[i],points[i+1]]:
   st.set_uv(Vector2(v.x,v.y));st.add_vertex(v-shift)
 st.generate_normals();finish(parent,st,m)
func surface_quad(parent:Node3D,points:Array,m:Material,shift:Vector3=Vector3.ZERO)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);quad_tri(st,points[0]-shift,points[1]-shift,points[2]-shift,points[3]-shift,false);st.generate_normals();st.generate_tangents();finish(parent,st,m)
func quad_tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,reverse:bool)->void:
 var vs:Array=[a,b,c,a,c,d] if not reverse else [a,c,b,a,d,c];var uv:Array=[Vector2.ZERO,Vector2(1,0),Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2(0,1)] if not reverse else [Vector2.ZERO,Vector2.ONE,Vector2(1,0),Vector2.ZERO,Vector2(0,1),Vector2.ONE]
 for i in range(6):st.set_uv(uv[i]);st.add_vertex(vs[i])
func finish(parent:Node3D,st:SurfaceTool,m:Material)->MeshInstance3D:
 var v:=MeshInstance3D.new();v.mesh=st.commit();v.material_override=m;parent.add_child(v);return v
