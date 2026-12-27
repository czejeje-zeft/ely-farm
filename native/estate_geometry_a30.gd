extends EstateGeometry
class_name EstateGeometryA30
var homestead:EstateHomesteadA30
func wants_hydrography()->bool:
 return true
func wants_gate()->bool:
 return true
func load_scene_model(n:String)->Node3D:
 if n=="home":
  homestead=EstateHomesteadA30.new();homestead.request_detail=quality>=2;return homestead
 return super.load_scene_model(n)
func collider(x:float,z:float,w:float,d:float,h:float,base:float=0.)->void:
 # Remove only the two old solid-box residential footprints. Physical source
 # wall/window/door colliders replace them at identical canonical coordinates.
 if is_equal_approx(h,3.4) and ((is_equal_approx(x,122.) and is_equal_approx(z,26.) and w==15. and d==9.) or (is_equal_approx(x,129.) and is_equal_approx(z,35.) and w==8. and d==9.)):return
 super.collider(x,z,w,d,h,base)
func plane_rect(x:float,z:float,w:float,d:float,h:float,mat:Material)->MeshInstance3D:
 var n:=super.plane_rect(x,z,w,d,h,mat);n.layers=PlanarReflectionA29.GROUND_LAYER;return n
