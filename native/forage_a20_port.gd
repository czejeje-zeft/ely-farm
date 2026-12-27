extends EstateInteractable
class_name ForageA20Port
var system:ForageA20State
var id:String
var action:String
var panel:Label3D
var lock_holder:Node3D
func setup(s:ForageA20State,key:String,op:String,lock_node:Node3D=null)->void:
 system=s;id=key;action=op;lock_holder=lock_node;name=key+"_"+op
func _ready()->void:
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var shape:=BoxShape3D.new();shape.size=Vector3(.37,.33,.12);var c:=CollisionShape3D.new();c.shape=shape;body.add_child(c)
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=shape.size;n.mesh=b;var m:=StandardMaterial3D.new();m.albedo_color=Color("#38433a");m.metallic=.4;m.roughness=.68;n.material_override=m;body.add_child(n)
 panel=Label3D.new();panel.font_size=56;panel.pixel_size=.0019;panel.outline_size=2;panel.double_sided=false;panel.position=Vector3(0,0,.07);add_child(panel);system.changed.connect(refresh);refresh()
func refresh()->void:
 var kg:=system.ledger.mass(id)
 panel.text=("SEAL" if action=="seal" and not system.sealed.get(id,false) else "OPEN" if action=="seal" else "IN" if action=="in" else "OUT")+"\n"+str(kg)+" kg"
 panel.modulate=Color("#ddebcf") if not system.sealed.get(id,false) or action=="seal" else Color("#e7ac7d")
func prompt()->String:
 if action=="seal":return ("Uncover " if system.sealed.get(id,false) else "Seal ")+id
 return ("Receive " if action=="in" else "Withdraw ")+("150 kg straw" if id=="hay-bank" else "250 kg silage")
func toggle(_actor_world:Vector3)->bool:
 if is_instance_valid(lock_holder) and lock_holder.busy:last_message="Cover moving";return false
 var ok:bool=system.toggle_seal(id) if action=="seal" else system.move(id,action=="in")
 last_message="Done" if ok else system.last_error;return ok
func state()->Dictionary:return {"id":id,"action":action,"mass_kg":system.ledger.mass(id),"sealed":system.sealed.get(id,false),"totals":system.ledger.totals(),"last_message":last_message}
