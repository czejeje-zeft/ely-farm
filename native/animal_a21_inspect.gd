extends EstateInteractable
class_name AnimalA21Inspect
var herd:AnimalA21Herd
var identity:String
var radius:float
var height:float
func setup(h:AnimalA21Herd,id:String,r:float,hh:float)->void:
 herd=h;identity=id;radius=r;height=hh;name=id+"_inspect"
func _ready()->void:
 var body:=AnimatableBody3D.new();body.sync_to_physics=false;body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var shape:=BoxShape3D.new();shape.size=Vector3(radius*.66,height,radius*1.65);var c:=CollisionShape3D.new();c.shape=shape;c.position.y=height*.52;body.add_child(c)
func prompt()->String:return "Inspect "+identity
func toggle(_who:Vector3)->bool:
 var a:Dictionary=herd.animals[identity];last_message="%s | hunger %.0f%% | thirst %.0f%%"%[identity,a.hunger/10.,a.thirst/10.];return true
func state()->Dictionary:return {"id":identity,"stats":herd.animals[identity].duplicate()}
func interaction_animation()->String:return "Interact"
func interaction_audio()->String:return ""
