extends EstateGeometryA50
class_name EstateGeometryA51
var bikes:Dictionary={}
var vehicle_lods:Array[VehicleLodA51]=[]
func build(progress:Callable)->void:
 await super.build(progress)
 for entry in garage.actual_bays:
  var id:String=entry.id
  if not PrivateBikeA51.SPECS.has(id):continue
  var bike:=PrivateBikeA51.new();bike.name="Rideable_"+id;bike.configure(id,garage.fleet[id],Vector3(entry.size_m[0],entry.size_m[1],entry.size_m[2]));garage.add_child(bike);garage.fleet[id]=bike;bikes[id]=bike
  if id=="modern-commuter":bike.position.z+=1.45 # staggered bay permits actual rider access
 assert(bikes.size()==4);print("A51_RIDEABLE_BIKES ",bikes.keys())
 if DisplayServer.get_name()!="headless":
  for id in VehicleLodA51.TRIANGLES:
   var vehicle:Node3D=garage.fleet[id];var lod:=VehicleLodA51.new();lod.configure(vehicle,vehicle.model,id);vehicle.add_child(lod);vehicle_lods.append(lod)
