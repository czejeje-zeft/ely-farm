extends EstateInteractable
class_name FishFeedA52
var school:FishA52School
var species:String
var canonical_s18:FishFeedAuthorityS18
var canonical_guard_s18:Callable
func _ready()->void:
 var m:=StandardMaterial3D.new();m.albedo_color=Color("#626947");m.roughness=.78;var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var n:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(.40,.60,.36);box.material=m;n.mesh=box;n.position.y=.30;body.add_child(n);var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=box.size;c.shape=sh;c.position=n.position;body.add_child(c)
 var l:=Label3D.new();l.text=species.to_upper()+" FEED";l.font_size=54;l.pixel_size=.0018;l.position=Vector3(0,.54,.187);l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(l)
func bind_canonical_s18(source:FishFeedAuthorityS18,guard:Callable)->bool:
 if canonical_s18!=null or not guard.is_valid() or source==null or source.status(species).is_empty() or not is_instance_valid(school) or not school.cells.has(species):return false
 # Never reinterpret already-consumed legacy sample stock. Historical A52
 # standalone route remains untouched; explicit migration would be needed.
 if school.feed_stock_g!=school.initial_feed_g or school.consumed_g!=0 or not school.valid():return false
 canonical_s18=source;canonical_guard_s18=guard;return true
func prompt()->String:
 if canonical_s18==null:return "Feed "+species+" | "+str(school.feed_stock_g)+" g remaining"
 var s:Dictionary=canonical_s18.status(species)
 if s.is_empty():return "Fish feed unavailable"
 var report:Dictionary=canonical_s18.growth_report(false)
 if report.is_empty():return "Fish model unavailable"
 var row:Dictionary=report.cells[species]
 var summary:String=" | modeled %.1f g/fish • water index %d/1000"%[float(row.modeled_biomass_mg)/12000.,int(row.water_quality_index_pm)]
 if s.today_offered:return species.capitalize()+" | feed pending day close"+summary
 return species.capitalize()+" | Offer "+str(s.dose_g)+" g | bank "+str(s.bank_g)+" g"+summary
func toggle(_actor:Vector3)->bool:
 if canonical_s18!=null:
  if not canonical_guard_s18.is_valid() or not bool(canonical_guard_s18.call()) or global_position.distance_to(_actor)>2.25:
   last_message="Fish feed station out of reach";return false
  var r:Dictionary=canonical_s18.offer(species)
  last_message="Pilot feed offered; intake unverified" if r.get("ok",false) else str(r.get("reason","Feed unavailable"))
  return bool(r.get("ok",false))
 var ok:=school.feed(species,300);last_message="300 g sample feed delivered" if ok else "Fish feed unavailable";return ok
