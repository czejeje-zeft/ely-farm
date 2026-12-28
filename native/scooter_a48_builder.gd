extends Node3D
class_name ScooterA48Builder
# Original angular commuter bodywork on the retained licensed Vinish.Dev
# wheel/fork/swingarm/seat mechanisms; not a Honda replica or branded asset.
var model:Node3D
var hull:MeshInstance3D
var fork:Node3D
var wheel_front:Node3D
var wheel_rear:Node3D
var paint:StandardMaterial3D
var matte:StandardMaterial3D
var dark:StandardMaterial3D
var lens:StandardMaterial3D
var tail_lens:StandardMaterial3D
var body_parts:Node3D
func mat(c:Color,r:float,m:float=0.)->StandardMaterial3D:
 var v:=StandardMaterial3D.new();v.albedo_color=c;v.roughness=r;v.metallic=m;v.cull_mode=BaseMaterial3D.CULL_DISABLED;return v
func build()->void:
 var pack:=load("res://assets/generated/vehicles-a38/city-scooter.glb") as PackedScene;assert(pack)
 model=pack.instantiate() as Node3D;add_child(model);hull=model.find_child("Hull",true,false) as MeshInstance3D;assert(hull)
 # Do not hide the ancestor: this keeps the actual moving mechanical
 # children. Remove only the retro visible body mesh and rear carrier lid.
 hull.mesh=null
 for name in ["Glove_Box_Flap","Rear_Case_Lid","Glow_Headlight","Glow_Tail","Signal_Front_L","Signal_Front_R","Signal_Rear_L","Signal_Rear_R"]:
  var n:=model.find_child(name,true,false) as MeshInstance3D;if n:n.mesh=null
 fork=model.find_child("Fork",true,false) as Node3D;wheel_front=model.find_child("Wheel_Front",true,false) as Node3D;wheel_rear=model.find_child("Wheel_Rear",true,false) as Node3D
 assert(fork and wheel_front and wheel_rear)
 paint=mat(Color("#42576a"),.33,.34);paint.clearcoat_enabled=true;paint.clearcoat=.6;paint.clearcoat_roughness=.21
 matte=mat(Color("#282e30"),.82);dark=mat(Color("#333a3e"),.38,.38)
 lens=mat(Color("#dce6ec"),.19,.13);lens.emission_enabled=true;lens.emission=Color("#d7e7f0");lens.emission_energy_multiplier=.20
 tail_lens=mat(Color("#b52624"),.23,.16);tail_lens.emission_enabled=true;tail_lens.emission=Color("#b61b13");tail_lens.emission_energy_multiplier=.18
 body_parts=Node3D.new();body_parts.name="ModernOriginalBodyPanels";hull.add_child(body_parts)
 # Tail side panels below actual seat: continuous chamfered shape; taper
 # at rear lamp; seat, suspension and wheel remain source moving nodes.
 loft("RearPaintedBody",[[-.97,.60,.71,.085],[-.86,.44,.745,.155],[-.69,.40,.765,.195],[-.44,.385,.765,.213],[-.19,.39,.765,.178],[-.10,.43,.70,.115]],paint)
 loft("RearUndertray",[[-.95,.55,.62,.075],[-.79,.39,.58,.13],[-.42,.31,.55,.176],[-.15,.36,.56,.13]],matte)
 loft("SeatUnderside",[[-.74,.705,.757,.085],[-.67,.70,.760,.16],[-.38,.70,.760,.176],[-.15,.704,.759,.125]],matte)
 # Flat running board and central underbone frame with physical floor
 # clearance for the retained 12-inch-class wheels.
 loft("StepThroughFloor",[[-.29,.20,.31,.12],[-.15,.205,.33,.195],[.02,.215,.33,.210],[.18,.23,.34,.197],[.30,.27,.36,.13]],matte)
 for x in [-.13,.13]:
  for z in [-.15,-.10,-.05,0.,.05,.10,.15]:box(body_parts,Vector3(.115,.008,.022),Vector3(x,.335,z),dark)
 # Angular leg shield and nose, with a separated matte instrument shell.
 loft("FrontCowl",[[.10,.29,.48,.085],[.19,.29,.72,.15],[.27,.35,.86,.196],[.36,.42,.91,.225],[.47,.49,.88,.212],[.56,.61,.86,.173],[.645,.70,.80,.09]],paint)
 loft("InnerLegPanel",[[.09,.29,.49,.09],[.15,.31,.70,.14],[.20,.40,.85,.16]],matte)
 loft("HeadlightHousing",[[.46,.66,.81,.155],[.56,.69,.81,.165],[.655,.715,.785,.085]],dark)
 for sign in [-1.,1.]:
  panel("AngularLED",[
   Vector3(sign*.065,.745,.659),Vector3(sign*.182,.811,.550),Vector3(sign*.174,.772,.585),Vector3(sign*.068,.727,.654)
  ],lens)
  panel("SideCowlTrim",[Vector3(sign*.206,.735,.46),Vector3(sign*.193,.565,.475),Vector3(sign*.178,.48,.295),Vector3(sign*.211,.645,.29)],matte)
  panel("TailLamp",[Vector3(sign*.035,.674,-.978),Vector3(sign*.126,.725,-.902),Vector3(sign*.151,.689,-.87),Vector3(sign*.065,.647,-.963)],tail_lens)
 # Retain the articulated source fender and suspension, recoloring only
 # the original paint and saddle trim. Avoid overlapping duplicate fenders.
 for part_name in ["Fork","Fork_Lower","Seat","Wheel_Front","Wheel_Rear"]:
  var part:=model.find_child(part_name,true,false) as MeshInstance3D
  if not part or not part.mesh:continue
  for i in range(part.mesh.get_surface_count()):
   var src:=part.mesh.surface_get_material(i) as StandardMaterial3D
   if not src:continue
   if "Coat_Coral" in src.resource_name:part.set_surface_override_material(i,paint)
   elif "Tyre_White" in src.resource_name:part.set_surface_override_material(i,matte)
   elif "Coat_Cream" in src.resource_name or "Seat_Tan" in src.resource_name or (part_name=="Seat" and "Seam" in src.resource_name):part.set_surface_override_material(i,matte)

func ring(section:Array,a:float)->Dictionary:
 var z:float=section[0];var lo:float=section[1];var hi:float=section[2];var w:float=section[3];var c:=cos(a);var s:=sin(a)
 var x:float=signf(c)*pow(absf(c),.47)*w;var y:float=(lo+hi)*.5+signf(s)*pow(absf(s),.55)*(hi-lo)*.5
 return {"pos":Vector3(x,y,z),"normal":Vector3(c/maxf(w,.01),s/maxf((hi-lo)*.5,.01),0.).normalized()}
func surface_point(sections:Array,i:int,a:float)->Dictionary:
 var p:Vector3=ring(sections[i],a).pos
 var angular:Vector3=ring(sections[i],a+.015).pos-ring(sections[i],a-.015).pos
 var longitudinal:Vector3=ring(sections[mini(i+1,sections.size()-1)],a).pos-ring(sections[maxi(i-1,0)],a).pos
 return {"pos":p,"normal":angular.cross(longitudinal).normalized()}
func loft(label:String,sections:Array,m:Material)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(m)
 for i in range(sections.size()-1):
  for j in range(24):
   var a:float=TAU*float(j)/24.;var b:float=TAU*float(j+1)/24.;var q:=[surface_point(sections,i,a),surface_point(sections,i,b),surface_point(sections,i+1,b),surface_point(sections,i+1,a)]
   for ix in [0,2,1,0,3,2]:st.set_normal(q[ix].normal);st.add_vertex(q[ix].pos)
 for end in [0,sections.size()-1]:
  var sec:Array=sections[end];var c:=Vector3(0,(sec[1]+sec[2])*.5,sec[0]);var normal:=Vector3(0,0,-1 if end==0 else 1)
  for j in range(24):
   var a:float=TAU*float(j)/24.;var b:float=TAU*float(j+1)/24.
   var verts:Array=[c,ring(sec,a).pos,ring(sec,b).pos] if end==0 else [c,ring(sec,b).pos,ring(sec,a).pos]
   for p in verts:st.set_normal(normal);st.add_vertex(p)
 var n:=MeshInstance3D.new();n.name=label;n.mesh=st.commit();body_parts.add_child(n)
func panel(label:String,p:Array,m:Material)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(m)
 for ix in [0,1,2,0,2,3]:st.add_vertex(p[ix])
 st.generate_normals();var n:=MeshInstance3D.new();n.name=label;n.mesh=st.commit();body_parts.add_child(n)
func box(owner:Node3D,size:Vector3,pos:Vector3,m:Material)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;b.material=m;n.mesh=b;n.position=pos;owner.add_child(n)
