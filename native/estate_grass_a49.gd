extends EstateGrassA45
class_name EstateGrassA49
func vegetated(x:float,z:float)->bool:
 var p:=Vector2(x+200.,z+125.)
 if Rect2(124.55,50.95,5.4,7.35).has_point(p) or Rect2(130.,50.,12.,8.85).has_point(p):return false
 return super.vegetated(x,z)
