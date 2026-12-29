extends EstateInteractable
class_name FeedPreservationHayPortS7C
## Additional explicit control by canonical hay receiving stand. Does not
## reparent or steal the original carried-stover receiving/ration controls.
const OFFSET:=Vector3(-.85,0.,0.)
var source:ForageA20Port
var sim:SimFeedPreservationS7
var player:EstatePlayer
var guard:Callable
var source_transform:Transform3D
var body:StaticBody3D
var panel:Label3D
var last_result:Dictionary={}
func setup(old:ForageA20Port,processor:SimFeedPreservationS7,actor:EstatePlayer,allowed:Callable)->bool:
 if not is_instance_valid(old) or old.id!="hay-bank" or old.action!="in" or not is_instance_valid(old.panel):return false
 source=old;sim=processor;player=actor;guard=allowed;source_transform=old.global_transform
 return true
func _ready()->void:
 body=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var steel:=StandardMaterial3D.new();steel.albedo_color=Color("#38433a");steel.metallic=.4;steel.roughness=.68
 add_box(body,Vector3(.37,.33,.12),Vector3.ZERO,steel,true)
 # Real new small stand, placed behind panel. Existing hay-in and hay-out
 # bodies/labels untouched. This is not a new processing/storage volume.
 var frame:=StaticBody3D.new();frame.collision_layer=1;frame.collision_mask=0;add_child(frame)
 add_box(frame,Vector3(.075,1.08,.075),Vector3(0,-.54,-.11),steel,true)
 add_box(frame,Vector3(.24,.06,.24),Vector3(0,-1.05,-.11),steel,true)
 panel=Label3D.new();panel.font_size=54;panel.pixel_size=.0019;panel.outline_size=2;panel.double_sided=false;panel.position=Vector3(0,0,.07);panel.modulate=Color("#ddebcf");add_child(panel)
 refresh()
func add_box(parent:StaticBody3D,size:Vector3,pos:Vector3,mat:Material,physical:bool)->void:
 var mesh:=BoxMesh.new();mesh.size=size;var n:=MeshInstance3D.new();n.mesh=mesh;n.position=pos;n.material_override=mat;parent.add_child(n)
 if physical:
  var sh:=BoxShape3D.new();sh.size=size;var c:=CollisionShape3D.new();c.shape=sh;c.position=pos;parent.add_child(c)
func refresh()->void:
 if not is_instance_valid(panel):return
 var tx:String=sim.active_tx(SimFeedPreservationS7.HAY_BANK)
 if tx.is_empty():panel.text="DRY HAY\nSTART"
 elif sim.clock.game_ms<int(sim.jobs[tx].due_ms):panel.text="DRYING\nCHECK"
 else:panel.text="DRY HAY\nSTORE"
func prompt()->String:
 var tx:String=sim.active_tx(SimFeedPreservationS7.HAY_BANK)
 if tx.is_empty():return "Start calibrated maize stover drying (3 game days, finite electricity)"
 return "Check or store measured dried hay; not complete ration"
func toggle(who:Vector3)->bool:
 if not is_instance_valid(player) or not player.control_enabled or not guard.is_valid() or not guard.call() or who.distance_to(global_position)>3.8 or player.global_position.distance_to(global_position)>3.8:
  last_result={"ok":false,"reason":"Out of reach or close active menu"};last_message=last_result.reason;return false
 var tx:String=sim.active_tx(SimFeedPreservationS7.HAY_BANK)
 if tx.is_empty():last_result=sim.start_hay("s7c-hay:"+str(sim.goods.transactions.size())+":"+str(sim.clock.game_ms))
 else:last_result=sim.finish_hay()
 last_message=("Dry hay batch started / 3 game days" if tx.is_empty() else "Measured hay stored / ingredient only") if last_result.ok else str(last_result.get("reason","Unavailable"))
 refresh();return last_result.ok
func proof()->Dictionary:
 return {"actual_hay_bank":SimFeedPreservationS7.HAY_BANK,"source_anchor_path":str(source.get_path()),"source_anchor_transform":str(source_transform),"source_anchor_unchanged":source.global_transform.is_equal_approx(source_transform),"expected_offset_m":OFFSET,"actual_position":global_position,"body_id":body.get_instance_id(),"new_physical_control":true}

