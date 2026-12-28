extends RefCounted
## R2 exact installed source geometry anchors. No duplicate world state and no
## collision targets created here. The station adapters consume this map.
func entry(h:HouseA15Builder,id:String,source:String,room:String,point:Vector3,size:Vector3,approach:Vector2)->Dictionary:
 var a:Dictionary=h.call("anchor_a100",source);return {"id":id,"source_id":source,"room":room,"point":point,"size":size,"approach_plan":approach,"actual_source_bounds":a.aabb,"actual_source_transform":Transform3D(a.basis,a.position)}
func build(h:HouseA15Builder)->Dictionary:
 assert(h.has_method("anchor_a100"));var s:Dictionary={};var a:Dictionary=h.call("anchor_a100","kitchen-counter");var b:AABB=a.aabb;var c:=b.get_center();var x:float=b.end.x+.030
 s["kitchen-dry"]=entry(h,"kitchen-dry","kitchen-counter","kitchen",Vector3(x,b.position.y+.65,c.z-.24),Vector3(.045,.28,.22),Vector2(8.22,10.82))
 s["kitchen-prep"]=entry(h,"kitchen-prep","kitchen-counter","kitchen",Vector3(x,b.end.y+.055,c.z+.40),Vector3(.045,.12,.24),Vector2(8.22,11.45))
 s["kitchen-output"]=entry(h,"kitchen-output","kitchen-counter","kitchen",Vector3(x,b.end.y+.055,c.z+.88),Vector3(.045,.12,.24),Vector2(8.22,11.95))
 a=h.call("anchor_a100","kitchen-tall");b=a.aabb;c=b.get_center();s["kitchen-fridge"]=entry(h,"kitchen-fridge","kitchen-tall","kitchen",Vector3(c.x,b.position.y+1.28,b.end.z+.03),Vector3(.20,.30,.045),Vector2(9.88,10.25))
 a=h.call("anchor_a100","kitchen-stove");b=a.aabb;c=b.get_center();s["kitchen-stove"]=entry(h,"kitchen-stove","kitchen-stove","kitchen",Vector3(c.x,b.end.y+.080,b.position.z-.035),Vector3(.33,.16,.045),Vector2(9.60,11.20))
 a=h.call("anchor_a100","bakery-rack");b=a.aabb;c=b.get_center();var shelf1:float=b.position.y+b.size.y*.92/1.9;var shelf3:float=b.end.y
 s["bakery-rack"]=entry(h,"bakery-rack","bakery-rack","bakery",Vector3(b.end.x+.035,shelf1+.13,c.z),Vector3(.045,.24,.40),Vector2(11.82,11.49))
 s["bakery-output"]=entry(h,"bakery-output","bakery-rack","bakery",Vector3(b.end.x+.035,shelf3+.055,c.z),Vector3(.045,.16,.40),Vector2(11.82,11.49))
 a=h.call("anchor_a100","bakery-bench");b=a.aabb;c=b.get_center();s["bakery-prep"]=entry(h,"bakery-prep","bakery-bench","bakery",Vector3(c.x,b.end.y+.065,b.end.z+.035),Vector3(.30,.14,.045),Vector2(12.65,10.30))
 a=h.call("anchor_a100","bakery-mixer");b=a.aabb;c=b.get_center();s["bakery-mixer"]=entry(h,"bakery-mixer","bakery-mixer","bakery",Vector3(c.x,c.y,b.end.z+.035),Vector3(.25,.20,.045),Vector2(11.98,10.22))
 a=h.call("anchor_a100","bakery-second-prep");b=a.aabb;c=b.get_center();s["bakery-bench"]=entry(h,"bakery-bench","bakery-second-prep","bakery",Vector3(c.x,b.end.y+.08,b.position.z-.035),Vector3(.28,.15,.045),Vector2(12.75,11.45))
 a=h.call("anchor_a100","bakery-oven");b=a.aabb;c=b.get_center();s["bakery-oven"]=entry(h,"bakery-oven","bakery-oven","bakery",Vector3(b.position.x-.035,b.position.y+.99,c.z),Vector3(.045,.28,.29),Vector2(13.45,10.55))
 a=h.call("anchor_a100","dining-table");b=a.aabb;c=b.get_center();s["main_table"]=entry(h,"main_table","dining-table","living",Vector3(b.position.x-.035,b.end.y+.025,c.z),Vector3(.045,.08,.22),Vector2(4.57,6.95))
 a=h.call("anchor_a100","master-bed");b=a.aabb;c=b.get_center();s["main_bed"]=entry(h,"main_bed","master-bed","master",Vector3(c.x,b.position.y+b.size.y*.74,b.end.z+.035),Vector3(.28,.18,.045),Vector2(3.31,2.75))
 a=h.call("anchor_a100","bath-shower");b=a.aabb;var r:Dictionary=h.call("source_row_a100","bath-shower");var valve:Vector3=Vector3(a.position)+(a.basis as Basis)*Vector3(float(r.w)*.38,1.15,-float(r.d)*.40+.04)
 s["house_shower"]=entry(h,"house_shower","bath-shower","bath",valve,Vector3(.10,.22,.055),Vector2(13.48,7.60))
 assert(s.size()==14)
 for id in s:
  for room in h.plan.rooms:
   if room.id==s[id].room:s[id]["room_rects"]=room.rects.duplicate(true)
 return s
