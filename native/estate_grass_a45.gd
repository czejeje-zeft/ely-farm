extends EstateGrassA43
class_name EstateGrassA45
func vegetated(x:float,z:float)->bool:
 var p:=Vector2(x+200.,z+125.)
 for r in EstateGeometryA45.PONDS:
  if r.grow(.05).has_point(p):return false
 if Rect2(288.,201.,24.,12.).has_point(p) or Rect2(329.,201.,17.,12.).has_point(p):return true
 return super.vegetated(x,z)
