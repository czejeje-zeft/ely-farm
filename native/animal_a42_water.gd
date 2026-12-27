extends EstateInteractable
class_name AnimalA42Water
var herd:AnimalA21Herd
var tank_ml:int=500000
func _ready()->void:
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#526e79");mat.metallic=.25;mat.roughness=.56
 var b:=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0;b.add_to_group("estate_interactable");add_child(b)
 var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(.80,1.18,.66);cs.shape=sh;cs.position.y=.59;b.add_child(cs)
 var n:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=sh.size;box.material=mat;n.mesh=box;n.position=cs.position;b.add_child(n)
 var pipe:=MeshInstance3D.new();var c:=CylinderMesh.new();c.height=.26;c.top_radius=.052;c.bottom_radius=.052;c.material=mat;pipe.mesh=c;pipe.position=Vector3(.16,.98,.40);pipe.rotation.x=PI*.5;add_child(pipe)
 var label:=Label3D.new();label.font_size=44;label.pixel_size=.003;label.position=Vector3(0,.78,.345);label.text="WATER\n20 L";add_child(label)
func prompt()->String:return "Supply 20 litres (%d L tank left)"%(tank_ml/1000)
func toggle(_actor:Vector3)->bool:
 if tank_ml<20000:last_message="Water tank empty";return false
 if not herd.receive_water(20000):return false
 tank_ml-=20000;last_message="Water supplied";return true
func state()->Dictionary:return {"version":1,"tank_ml":tank_ml}
func restore(d:Dictionary)->bool:
 var x:Variant=d.get("tank_ml",-1)
 if d.get("version")!=1 or typeof(x) not in [TYPE_FLOAT,TYPE_INT] or x<0 or x>500000 or x!=roundf(x) or int(x)%20000!=0:return false
 tank_ml=int(x);return true
