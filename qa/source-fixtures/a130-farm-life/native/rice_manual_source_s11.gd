extends RefCounted
class_name RiceManualSourceS11
## Exact registered source cell interface for sow/prep. Existing actual actor
## position, equipped spade, carried seed, shared clock only.
const Registry=preload("res://sim_crop_plot_registry_s8.gd")
const CENTER=Vector3(-150.,.05,-72.)
var runtime
var actor:EstatePlayer
var mode:bool=false
var last_ms:int=-1
func setup(shared,p:EstatePlayer)->bool:
 if shared==null or not shared.ready or not is_instance_valid(p):return false
 runtime=shared;actor=p;last_ms=runtime.climate.clock.game_ms;return true
func authorized()->bool:
 if not is_instance_valid(actor) or not actor.input_available() or actor.inventory==null or actor.global_position.distance_to(CENTER)>3.8:return false
 var item:Dictionary=actor.inventory.items.get(actor.inventory.equipped,{})
 return item.get("kind")=="rusted_spade_01" and item.get("location")=="inventory"
func sow(tx:String,crop:String)->Dictionary:
 if not authorized():return {"ok":false,"reason":"reach source plot with physical spade"}
 return runtime.registry.sow(tx,Registry.RICE,crop,60,"house-carried")
func start_prepare()->bool:
 var q:Dictionary=runtime.registry.active_record(Registry.RICE)
 if not authorized() or q.is_empty() or not q.ended or runtime.registry.prepared(q.id):return false
 mode=true;last_ms=runtime.climate.clock.game_ms;return true
func observe(receipt:Dictionary,sleep:bool=false)->bool:
 if receipt!=runtime.climate.last_receipt or int(receipt.get("to_ms",-1))!=runtime.director.last_game_ms:return false
 var after:int=int(receipt.to_ms);var before:int=int(receipt.from_ms)
 if after<=last_ms:return true
 if before!=last_ms or after-before>10000 or sleep or not authorized():
  mode=false;last_ms=after;return false
 last_ms=after
 if not mode:return true
 var uid:String=runtime.registry.active(Registry.RICE)
 var q:Dictionary=runtime.registry.active_record(Registry.RICE)
 var worked:float=runtime.registry.prep_worked(uid)
 var target:float=float(q.area)*3600./Registry.MANUAL_M2_H
 var seconds:float=minf(float(after-before)/1000.,target-worked)
 if seconds<=0:return false
 var tx:="rice-prep:"+uid+":"+str(after)
 var result:Dictionary=runtime.registry.prep_work(tx,Registry.RICE,seconds)
 if not result.ok:return false
 if runtime.registry.prep_worked(uid)+.000001>=target:
  mode=false
  return runtime.registry.prepare(tx+":complete",Registry.RICE,runtime.registry.prep_worked(uid)).ok
 return true
