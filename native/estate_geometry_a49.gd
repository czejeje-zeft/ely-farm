extends EstateGeometryA47
class_name EstateGeometryA49
var garage:GarageA49Builder
var old_garage_visuals:int=0
func box_visual(x:float,z:float,w:float,d:float,h:float,y:float,mat:Material)->MeshInstance3D:
 if (x==130. and z==50. and w==12. and d==8. and is_equal_approx(h,2.8)) or (is_equal_approx(x,129.7) and is_equal_approx(z,49.7) and is_equal_approx(w,12.6) and is_equal_approx(d,8.6) and is_equal_approx(h,.24)):
  var n:=MeshInstance3D.new();n.name="RemovedOldGarageBox";add_child(n);old_garage_visuals+=1;return n
 return super.box_visual(x,z,w,d,h,y,mat)
func collider(x:float,z:float,w:float,d:float,h:float,base:float=0.)->void:
 if x==130. and z==50. and w==12. and d==8. and is_equal_approx(h,2.8):return
 super.collider(x,z,w,d,h,base)
func build(progress:Callable)->void:
 await super.build(progress)
 assert(old_garage_visuals==2)
 garage=GarageA49Builder.new();garage.name="PrivateGarageAndMotorcycleCanopy";garage.position=v(136.,54.,.04);add_child(garage);garage.build(true)
 print("A49_GARAGE_BUILT ",garage.actual_bays)
