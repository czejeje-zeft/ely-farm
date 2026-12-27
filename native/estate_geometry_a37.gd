extends EstateGeometryA35
class_name EstateGeometryA37
var forage:ForageA20Builder
var forage_replacement:Dictionary={}
func collider(x:float,z:float,w:float,d:float,h:float,base:float=0.)->void:
 if is_equal_approx(x,185.) and is_equal_approx(z,132.) and w==15. and d==20. and is_equal_approx(h,5.6):return
 super.collider(x,z,w,d,h,base)
func build(progress:Callable)->void:
 await super.build(progress)
 # Adjacent hay barn, its eaves and nine silo cells; source exact canon.
 var replacement:=EstateProxyReplacementA32.new(Rect2(184.2,131.25,35.6,21.5))
 replacement.apply(roots["farm"],read_data(WM+"models/farm-instances.json"))
 forage_replacement=replacement.audit();assert(replacement.cleared_triangles>0,"old forage structures must be removed")
 forage=ForageA20Builder.new();forage.estate_mode=true;forage.name="CanonicalHayAndSilageBank";forage.position=v(192.5,142.,.04);add_child(forage)
 assert(forage.stock.bind_shared(grain.ledger));assert(forage.stock.ledger==grain.ledger);forage.build(DisplayServer.get_name()!="headless")
 print("A37_FORAGE_REPLACED ",forage_replacement)
