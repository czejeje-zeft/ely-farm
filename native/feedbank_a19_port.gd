extends EstateInteractable
class_name FeedBankA19Port
var ledger:FeedBankA19Ledger
var bin_id:String
var is_deposit:bool
var display:Label3D
var lamp:MeshInstance3D
func configure(led:FeedBankA19Ledger,id:String,deposit:bool)->void:
 ledger=led;bin_id=id;is_deposit=deposit
 name=id+("_Deposit" if deposit else "_Withdraw")
func _ready()->void:
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var b:=BoxShape3D.new();b.size=Vector3(.38,.45,.13);var c:=CollisionShape3D.new();c.shape=b;body.add_child(c)
 box(body,b.size,Vector3.ZERO,Color("#35443e"),.55)
 box(body,Vector3(.29,.21,.02),Vector3(0,.07,.075),Color("#141d1a"),.2)
 lamp=box(body,Vector3(.17,.10,.021),Vector3(0,-.135,.08),Color("#6fbd76") if is_deposit else Color("#dfaa49"),.1)
 display=Label3D.new();display.font_size=52;display.double_sided=false;display.pixel_size=.0016;display.outline_size=4;display.position=Vector3(0,.075,.09);display.modulate=Color("#d9e8c9");display.no_depth_test=false;add_child(display)
 ledger.changed.connect(update_display);update_display()
func box(p:Node3D,s:Vector3,pos:Vector3,color:Color,metal:float)->MeshInstance3D:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=s;n.mesh=b;var mat:=StandardMaterial3D.new();mat.albedo_color=color;mat.metallic=metal;mat.roughness=.64;n.material_override=mat;n.position=pos;p.add_child(n);return n
func update_display()->void:
 display.text=("IN" if is_deposit else "OUT")+" 25kg\n"+str(ledger.mass(bin_id))+" kg"
func prompt()->String:
 return ("Store 25 kg into " if is_deposit else "Withdraw 25 kg from ")+bin_id
func toggle(_actor_world:Vector3)->bool:
 var kind:String=ledger.stores[bin_id].kind
 var ok:bool=ledger.transfer("receive-"+kind,bin_id,25) if is_deposit else ledger.transfer(bin_id,"out-"+kind,25)
 last_message=("Transferred 25 kg" if ok else ledger.last_error);return ok
func state()->Dictionary:return {"bin":bin_id,"deposit":is_deposit,"kg":ledger.mass(bin_id),"total":ledger.totals()}
