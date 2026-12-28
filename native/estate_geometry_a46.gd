extends EstateGeometryA45
class_name EstateGeometryA46
var pens:Dictionary={}
var pen_replacements:Array=[]
const SHELTERS:Array=[
 ["sapi",137,177,14,20,4.2,false],["sapi",151,177,8,8,3.2,false],["sapi",151,187,6,6,2.4,false],
 ["domba",187,182,10,12,3.4,false],["domba",198,182,6,6,2.3,false],
 ["ayam",267,137,10,6,2.6,true],["kalkun",242,190,5,3,2.25,true],["itik",287,192,8,6,2.8,true],["angsa",327,192,6,5,2.8,true],
 ["isolation",352,173,7,7,2.8,false],["isolation",362,173,6,7,2.8,true]]
func collider(x:float,z:float,w:float,d:float,h:float,base:float=0.)->void:
 for a in SHELTERS:
  if is_equal_approx(x,float(a[1])) and is_equal_approx(z,float(a[2])) and is_equal_approx(w,float(a[3])) and is_equal_approx(d,float(a[4])) and is_equal_approx(h,float(a[5])):return
 super.collider(x,z,w,d,h,base)
func build_fences()->void:
 # Same measured perimeter and main gate gap; livestock fences now have
 # actual gate openings and collision instead of legacy visual-only rails.
 build_wire_perimeter()
 collider(-.12,0,.24,250,1.2);collider(0,-.12,400,.24,1.2);collider(0,249.88,400,.24,1.2);collider(399.88,0,.24,119,1.2);collider(399.88,127,.24,123,1.2)
 for kind in ["sapi","domba","ayam","kalkun","itik","angsa","isolation"]:
  var a:Array=plan.zones[kind];var pen:=PenA46Builder.new();pen.name="Pen_"+kind;pen.position=v(float(a[0]),float(a[1]),.04);add_child(pen)
  pen.build_fence(Vector2(a[2],a[3]),kind in ["ayam","kalkun","itik","angsa"],kind=="sapi");pens[kind]=pen
func build(progress:Callable)->void:
 await super.build(progress)
 for a in SHELTERS:
  var r:=Rect2(float(a[1]),float(a[2]),float(a[3]),float(a[4]))
  var replacer:=EstateProxyReplacementA32.new(r.grow(.65));replacer.min_height=.02;replacer.apply(roots["farm"],read_data(WM+"models/farm-instances.json"))
  pen_replacements.append({"kind":a[0],"area":[r.position.x,r.position.y,r.size.x,r.size.y],"proxy":replacer.audit()})
  var pen:PenA46Builder=pens[a[0]];var c:=r.get_center()
  pen.build_shelter(pen.to_local(v(c.x,c.y,.04)),r.size.x,r.size.y,float(a[5]),bool(a[6]),a[0])
 print("A46_PENS_BUILT ",pens.size()," shelters ",SHELTERS.size())
