extends EstateGrassA49
class_name EstateGrassA50
func vegetated(x:float,z:float)->bool:
 var p:=Vector2(x+200.,z+125.)
 for rect in [Rect2(124.55,58.,17.45,6.8),Rect2(135.,64.8,5.,55.2),Rect2(5.,120.,390.,6.)]:
  if rect.has_point(p):return false
 return super.vegetated(x,z)
