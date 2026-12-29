extends Node3D
class_name RiceBankPortsS13
## Exact original retired rice-2 OUT/IN controls; no relocated source shape,
## no remote transfer, no invented rice grain or direct private tank release.
class Port extends EstateInteractable:
 var actor:EstatePlayer
 var runtime
 var source:FeedBankA19Port
 var body:StaticBody3D
 var role:String
 var before:Transform3D
 var body_id:int
 var last_revision:int=-1
 func bind(shared,p:EstatePlayer,old:FeedBankA19Port,which:String,retired:Dictionary)->bool:
  if shared==null or not shared.ready or not is_instance_valid(p) or not is_instance_valid(old) or not which in ["rice-seed","rice-grain-dispatch"]:return false
  if old.bin_id!="rice-2" or old.is_deposit!=(which=="rice-grain-dispatch") or old.ledger.changed.is_connected(old.update_display):return false
  var found:Array=[]
  for child in old.get_children():
   if child is StaticBody3D:found.append(child)
  if found.size()!=1:return false
  body=found[0];before=body.global_transform;body_id=body.get_instance_id()
  if body.collision_layer!=0 or body.is_in_group("estate_interactable") or int(retired.get("body_id",-1))!=body_id or str(retired.get("transform",""))!=str(before) or str(retired.get("old_path",""))!=str(old.get_path()) or not str(retired.get("role","?")).is_empty():return false
  runtime=shared;actor=p;source=old;role=which;return true
 func _ready()->void:
  assert(is_instance_valid(body));global_transform=source.global_transform
  body.reparent(self,true);body.collision_layer=1;body.add_to_group("estate_interactable")
  assert(body.get_instance_id()==body_id and body.global_transform.is_equal_approx(before));refresh_panel()
 func goods():return runtime.director.goods
 func prompt()->String:return "Collect rice seed packet (60 g)" if role=="rice-seed" else "Unload carried rice grain"
 func allowed(caller:Vector3)->bool:
  return is_instance_valid(actor) and actor.input_available() and caller.distance_to(actor.global_position)<.1 and actor.global_position.distance_to(global_position)<3.8
 func toggle(caller:Vector3)->bool:
  if not allowed(caller):last_message="Reach actual rice bank control";return false
  var item:String="rice_grain_seed" if role=="rice-seed" else "rice_grain"
  var from:String="seedbank" if role=="rice-seed" else "house-carried"
  var dest:String="house-carried" if role=="rice-seed" else "farm"
  var qty:int=60 if role=="rice-seed" else goods().stock(from,item)
  if qty<=0 or goods().stock(from,item)<qty:last_message="No available stock";return false
  var tx:String="rice-bank-s13:"+role+":"+str(runtime.climate.clock.game_ms)+":"+str(goods().transactions.size())
  var r:Dictionary=goods().transfer(tx,from,dest,item,qty)
  last_message="Transfer complete" if r.ok else str(r.get("reason","Transfer rejected"));refresh_panel();return r.ok
 func refresh_panel()->void:
  if not is_instance_valid(source.display):return
  last_revision=goods().transactions.size()
  source.display.text="RICE SEED\n%.2f kg"%(float(goods().stock("seedbank","rice_grain_seed"))/1000.) if role=="rice-seed" else "RICE IN\n%.2f kg"%(float(goods().stock("farm","rice_grain"))/1000.)
 func _process(_dt:float)->void:
  if goods().transactions.size()!=last_revision:refresh_panel()
var rice_seed:Port
var rice_dispatch:Port
var receipt:Dictionary={}
# Install both only after exact original A100 retirement proof. If either
# source is absent, fail before changing the first body.
func install(shared,p:EstatePlayer,grain:FeedBankA19Builder,retired:Array)->bool:
 if not receipt.is_empty() or not is_instance_valid(grain):return false
 var source_out:FeedBankA19Port=grain.ports.get("rice-2-out")
 var source_in:FeedBankA19Port=grain.ports.get("rice-2-in")
 var out_receipt:Dictionary={};var in_receipt:Dictionary={}
 for r in retired:
  if r.get("key")=="rice-2-out":out_receipt=r
  elif r.get("key")=="rice-2-in":in_receipt=r
 var a:=Port.new();var b:=Port.new()
 if not a.bind(shared,p,source_out,"rice-seed",out_receipt) or not b.bind(shared,p,source_in,"rice-grain-dispatch",in_receipt):a.free();b.free();return false
 a.name="ActualRiceSeedSource";b.name="ActualRiceGrainDispatch";add_child(a);add_child(b);rice_seed=a;rice_dispatch=b
 receipt={"ok":true,"rice_seed_body_id":a.body_id,"rice_dispatch_body_id":b.body_id,"rice_seed_original_transform":str(a.before),"rice_dispatch_original_transform":str(b.before),"original_body_identity_and_transform_preserved":true,"private_tank_unload_enabled":false}
 return true
