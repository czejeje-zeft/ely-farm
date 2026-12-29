extends EstateInteractable
class_name FeedPreservationGrainPortS7D
## Reuse exact retired maize-1 control bodies and source panel; maize-2
## seed/dispatch controls and all original warehouse geometry stay intact.
var source:FeedBankA19Port
var body:StaticBody3D
var original_transform:Transform3D
var role:String
var sim:SimFeedPreservationS7
var player:EstatePlayer
var guard:Callable
var last_result:Dictionary={}
func setup(old:FeedBankA19Port,op:String,processor:SimFeedPreservationS7,actor:EstatePlayer,allowed:Callable)->bool:
 if not is_instance_valid(old) or old.bin_id!="maize-1" or not op in ["in","out"] or old.is_deposit!=(op=="in") or not is_instance_valid(old.display):return false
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
 if not is_instance_valid(source.display):return
 if role=="in":source.display.text="DRY MAIZE\nSTART"
 else:
  var tx:String=sim.active_tx(SimFeedPreservationS7.GRAIN_BANK)
  source.display.text="CHECK\nDRY STOCK" if tx.is_empty() else "CHECK\nDRYING" if sim.clock.game_ms<int(sim.jobs[tx].due_ms) else "STORE\nDRY MAIZE"
func prompt()->String:
 if role=="in":return "Dry actual harvested maize grain from dispatch (2 game days, finite electricity)"
 return "Check or store dried maize in maize-1; ingredient, not complete ration"
func toggle(who:Vector3)->bool:
 if not is_instance_valid(player) or not player.control_enabled or not guard.is_valid() or not guard.call() or who.distance_to(global_position)>3.8 or player.global_position.distance_to(global_position)>3.8:
  last_result={"ok":false,"reason":"Out of reach or close active menu"};last_message=last_result.reason;return false
 if role=="in":
  last_result=sim.start_grain("s7d-grain:"+str(sim.goods.transactions.size())+":"+str(sim.clock.game_ms))
  last_message="Maize drying started / 2 game days" if last_result.ok else str(last_result.get("reason","Unavailable"))
 else:
  if sim.active_tx(SimFeedPreservationS7.GRAIN_BANK).is_empty():
   var stats:Dictionary=sim.goods.stats(SimFeedPreservationS7.GRAIN_BANK)
   last_result={"ok":true,"inspection_only":true,"destination":SimFeedPreservationS7.GRAIN_BANK,"stored_dm_g":int(stats.known_dry_g.get(SimFeedPreservationS7.GRAIN_FORM+":"+SimFeedPreservationS7.GRAIN_ITEM,0))}
  else:last_result=sim.finish_grain()
  last_message=("Dry maize storage inspected" if bool(last_result.get("inspection_only",false)) else "Measured dry maize stored / ingredient only") if last_result.ok else str(last_result.get("reason","Unavailable"))
 refresh();return last_result.ok

