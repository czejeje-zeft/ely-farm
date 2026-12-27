extends EstateGeometryA37
class_name EstateGeometryA40
var workshop:WorkshopA17Builder
var workshop_replacement:Dictionary={}
func collider(x:float,z:float,w:float,d:float,h:float,base:float=0.)->void:
 if is_equal_approx(x,336.) and is_equal_approx(z,27.) and w==10. and d==12. and is_equal_approx(h,4.2):return
 super.collider(x,z,w,d,h,base)
func build(progress:Callable)->void:
 await super.build(progress)
 var replacer:=EstateProxyReplacementA32.new(Rect2(335.2,26.2,11.6,13.6))
 replacer.apply(roots["farm"],read_data(WM+"models/farm-instances.json"));workshop_replacement=replacer.audit()
 assert(replacer.cleared_triangles>0,"workshop proxy must be replaced")
 workshop=WorkshopA17Builder.new();workshop.name="CanonicalFarmWorkshop";workshop.estate_mode=true;workshop.position=v(341.,33.,.04);add_child(workshop)
 workshop.build(DisplayServer.get_name()!="headless",false)
 print("A40_WORKSHOP_REPLACED ",workshop_replacement)
