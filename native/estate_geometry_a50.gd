extends EstateGeometryA49
class_name EstateGeometryA50
var cars:Dictionary={}
func build(progress:Callable)->void:
 await super.build(progress)
 # The canonical 5m service lane runs x135-140 from z60 to z120,
 # connects to the shared 6m farm road. Only its existing private-zone
 # apron is paved, not a new dedicated road or a change to farm plots.
 var drive_surface:=surface("gravel").duplicate() as ShaderMaterial;drive_surface.set_shader_parameter("surface_gain",.56);road_materials.append(drive_surface)
 plane_rect(124.55,58.0,17.45,6.8,.064,drive_surface)
 plane_rect(135.,64.8,5.,55.2,.064,drive_surface)
 plane_rect(5.,120.,390.,6.,.064,drive_surface)
 # Real roof collision for chase camera clearance. Same existing geometry.
 var slope:=atan2(.56,9.3)
 for def in [[Vector3(0,3.23,0),Vector3(13.2,.16,9.3)],[Vector3(-8.75,2.93,.22),Vector3(5.9,.13,7.1)]]:
  var body:=StaticBody3D.new();body.position=def[0];body.basis=Basis(Vector3.RIGHT,slope);var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=def[1];c.shape=sh;body.add_child(c);garage.add_child(body)
 for entry in garage.actual_bays:
  var id:String=entry.id
  if not PrivateCarA50.SPECS.has(id):continue
  var car:=PrivateCarA50.new();car.name="Driveable_"+id;car.configure(id,garage.fleet[id],Vector3(entry.size_m[0],entry.size_m[1],entry.size_m[2]),garage.panels[id]);garage.add_child(car);garage.fleet[id]=car;cars[id]=car
 assert(cars.size()==3);print("A50_DRIVEABLE_CARS ",cars.keys())
