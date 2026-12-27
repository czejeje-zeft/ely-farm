extends EstateGrass
class_name EstateGrassA30
# The measured homestead has its own source blade LOD; do not draw two lawns.
func vegetated(x:float,z:float)->bool:
 var p:=Vector2(x+200.,z+125.)
 if Rect2(112.,18.,31.,31.5).has_point(p):return false
 if p.x>1. and p.x<399. and ((p.y>1. and p.y<3.) or (p.y>247. and p.y<249.)):return false
 if p.x>1. and p.x<3. and p.y>3. and p.y<247.:return false
 if p.x>397. and p.x<399. and ((p.y>3. and p.y<120.) or (p.y>126. and p.y<247.)):return false
 return super.vegetated(x,z)
