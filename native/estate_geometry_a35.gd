extends EstateGeometryA33
class_name EstateGeometryA35
var grain:FeedBankA19Builder
var grain_replacement:Dictionary={}
var drying_replacement:Dictionary={}
func collider(x:float,z:float,w:float,d:float,h:float,base:float=0.)->void:
 # Remove just the former solid grain-warehouse collider, not the neighboring hay bank.
 if is_equal_approx(x,175.) and is_equal_approx(z,132.) and w==10. and d==20. and is_equal_approx(h,4.9):return
 super.collider(x,z,w,d,h,base)
func build(progress:Callable)->void:
 await super.build(progress)
 var replacer:=EstateProxyReplacementA32.new(Rect2(174.15,131.25,11.65,21.5))
 replacer.apply(roots["farm"],read_data(WM+"models/farm-instances.json"))
 grain_replacement=replacer.audit();assert(replacer.cleared_triangles>0,"grain structure must replace real source faces")
 # Original roof overhangs were .72m/.62m beyond walls (farm_v5.py).
 # Clean the adjacent precise 30 x 10m drying slab low geometry only,
 # not the neighboring hay barn columns or storage equipment.
 var dry:=EstateProxyReplacementA32.new(Rect2(174.9,152.,30.2,10.1));dry.max_height=.30
 dry.apply(roots["farm"],read_data(WM+"models/farm-instances.json"));drying_replacement=dry.audit()
 var floor:=StandardMaterial3D.new();floor.albedo_texture=load(BASE+"crop-a16/concrete-neutral.jpg");floor.normal_enabled=true;floor.normal_texture=load(BASE+"crop-a16/concrete_floor-nor_gl.jpg");floor.normal_scale=.40;floor.roughness_texture=load(BASE+"crop-a16/concrete_floor-rough.jpg");floor.roughness=.89;floor.albedo_color=Color("#95978d");floor.uv1_scale=Vector3(15.,5.,1.);plane_rect(175.,152.,30.,10.,.074,floor)
 grain=FeedBankA19Builder.new();grain.estate_mode=true;grain.name="CanonicalGrainFeedBank";grain.position=v(180.,142.,.04);add_child(grain);grain.build(DisplayServer.get_name()!="headless")
 print("A35_GRAIN_PROXY_REPLACED ",grain_replacement," DRYING_SLAB ",drying_replacement)
