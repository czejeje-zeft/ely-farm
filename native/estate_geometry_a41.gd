extends EstateGeometryA40
class_name EstateGeometryA41
var tractor:FarmTractorA41
func batch_model(n:String,sites:Array)->void:
 if n=="tractor":
  assert(sites.size()==1)
  var a:Dictionary=sites[0]
  tractor=FarmTractorA41.new();tractor.position=v(float(a.x),float(a.z),.07);tractor.rotation.y=float(a.rot);tractor.name="CanonicalWorkingTractor";add_child(tractor)
  return
 super.batch_model(n,sites)
