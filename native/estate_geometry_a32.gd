extends EstateGeometryA31
class_name EstateGeometryA32
var greenhouse:GreenhouseA16Builder
var greenhouse_replacement:Dictionary={}
func build(progress:Callable)->void:
 await super.build(progress)
 var replacement:=EstateProxyReplacementA32.new(Rect2(69.65,74.65,10.7,25.7))
 replacement.apply(roots["greenhouse"],read_data(WM+"models/greenhouse-instances.json"))
 greenhouse_replacement=replacement.audit()
 print("A32_PROXY_AUDIT ",greenhouse_replacement)
 assert(replacement.cleared_instances>0 and replacement.cleared_triangles>0,"old first bay was not actually replaced")
 greenhouse=GreenhouseA16Builder.new()
 greenhouse.estate_mode=true
 greenhouse.name="CanonicalSourceGreenhouseA16"
 greenhouse.position=v(75,87.5,.04)
 add_child(greenhouse);greenhouse.build(DisplayServer.get_name()!="headless")
 print("A32_GREENHOUSE_PROXY_REPLACED ",greenhouse_replacement)
