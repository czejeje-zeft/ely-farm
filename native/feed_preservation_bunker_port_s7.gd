extends EstateInteractable
class_name FeedPreservationBunkerPortS7
var source:ForageA20Port
var body:StaticBody3D
var original_transform:Transform3D
var role:String
var sim:SimFeedPreservationS7
var player:EstatePlayer
var guard:Callable
var last_result:Dictionary={}
func setup(old:ForageA20Port,op:String,processor:SimFeedPreservationS7,actor:EstatePlayer,allowed:Callable)->bool:
 source=old;role=op;sim=processor;player=actor;guard=allowed
 for child in old.get_children():
  if child is StaticBody3D:
   body=child;break
 if not is_instance_valid(body) or body.is_in_group("estate_interactable") or body.collision_layer!=0:return false
 original_transform=body.global_transform;return true
func _ready()->void:
 body.reparent(self,true);body.collision_layer=1;body.add_to_group("estate_interactable");body.global_transform=original_transform
 assert(body.get_parent()==self and body.global_transform.is_equal_approx(original_transform))
func refresh()->void:
 if not is_instance_valid(source.panel):return
 match role:
  "in":
   source.panel.text="LOAD\nSTOVER"
  "seal":
   source.panel.text="SEAL\n21 D"
  "out":
   source.panel.text="CHECK\nCURE"
func prompt()->String:
 match role:
  "in":return "Load actual harvested calibrated maize stover from feed receiving"
  "seal":return "Seal loaded batch; finite electricity and 21 game days"
  "out":return "Inspect or finish cured silage; not complete ration"
 return ""
func toggle(who:Vector3)->bool:
 if not is_instance_valid(player) or not player.control_enabled or not guard.is_valid() or not guard.call() or who.distance_to(global_position)>3.8 or player.global_position.distance_to(global_position)>3.8:
  last_result={"ok":false,"reason":"Out of reach or close active menu"};last_message=last_result.reason;return false
 match role:
  "in":last_result=sim.load_stover("s7:"+str(sim.goods.transactions.size())+":"+str(sim.clock.game_ms))
  "seal":last_result=sim.seal_loaded()
  "out":
   if sim.jobs.is_empty():
    var report:Dictionary=sim.reserve_report();last_result={"ok":true,"inspection_only":true,"stored_dm_g":report.by_form["forage-silage"].known_dry_g}
   else:last_result=sim.finish_curing()
 last_message="Canonical "+role+" complete" if last_result.ok else str(last_result.get("reason","Unavailable"))
 refresh();return last_result.ok
