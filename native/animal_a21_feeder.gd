extends EstateInteractable
class_name AnimalA21Feeder
var supply:AnimalA21Supply
var type_id:String
var commodity:String
var display:Label3D
func setup(s:AnimalA21Supply,kind:String)->void:
 supply=s;type_id=kind;commodity=AnimalA21Herd.SPECIES[kind].commodity;name=kind+"_feed_station"
func _ready()->void:
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var shape:=BoxShape3D.new();shape.size=Vector3(.75,.62,.48);var col:=CollisionShape3D.new();col.shape=shape;col.position.y=.70;body.add_child(col)
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#556457");mat.metallic=.4;mat.roughness=.7
 var m:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=shape.size;m.mesh=b;m.position=col.position;m.material_override=mat;body.add_child(m)
 display=Label3D.new();display.font_size=56;display.pixel_size=.003;display.double_sided=false;display.position=Vector3(0,.93,.25);display.text=type_id.to_upper()+"\nFEED DELIVERY";add_child(display)
func prompt()->String:return "Deliver "+commodity.replace("_"," ")+" to "+type_id
func toggle(_who:Vector3)->bool:
 var ok:=supply.deliver(commodity);last_message="Feed delivered" if ok else "No available dispatched feed";return ok
func state()->Dictionary:return {"kind":type_id,"commodity":commodity,"available_g":supply.herd.feed_g[commodity],"delivered_g":supply.herd.delivered_g[commodity],"conserved":supply.valid()}
