extends EstateInteractable
class_name FishFeedA52
var school:FishA52School
var species:String
func _ready()->void:
 var m:=StandardMaterial3D.new();m.albedo_color=Color("#626947");m.roughness=.78;var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var n:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(.40,.60,.36);box.material=m;n.mesh=box;n.position.y=.30;body.add_child(n);var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=box.size;c.shape=sh;c.position=n.position;body.add_child(c)
 var l:=Label3D.new();l.text=species.to_upper()+" FEED";l.font_size=54;l.pixel_size=.0018;l.position=Vector3(0,.54,.187);l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(l)
func prompt()->String:return "Feed "+species+" | "+str(school.feed_stock_g)+" g remaining"
func toggle(_actor:Vector3)->bool:
 var ok:=school.feed(species,300);last_message="300 g sample feed delivered" if ok else "Fish feed unavailable";return ok
