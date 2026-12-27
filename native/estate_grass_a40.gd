extends EstateGrassA37
class_name EstateGrassA40
func vegetated(x:float,z:float)->bool:
 if Rect2(335.9,26.35,10.2,13.55).has_point(Vector2(x+200.,z+125.)):return false
 return super.vegetated(x,z)
