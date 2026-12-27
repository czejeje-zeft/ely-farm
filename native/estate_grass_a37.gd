extends EstateGrassA31
class_name EstateGrassA37
func vegetated(x:float,z:float)->bool:
 var p:=Vector2(x+200.,z+125.)
 for r in [Rect2(175.,152.,30.,10.),Rect2(174.7,131.7,10.6,20.6),Rect2(184.7,131.7,15.6,20.6)]:
  if r.has_point(p):return false
 for sx in [201.,208.,214.]:
  for sz in [134.,140.,146.]:
   if Rect2(sx-.1,sz-.1,5.2,4.2).has_point(p):return false
 return super.vegetated(x,z)
