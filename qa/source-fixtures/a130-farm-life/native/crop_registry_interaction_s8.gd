extends RefCounted
class_name CropRegistryInteractionS8
## Adapter owns input/position authority only. Physical node and actor are
## actual existing objects; canonical director owns all stock and crop state.
const Registry=preload("res://sim_crop_plot_registry_s8.gd")
const FIELD_ZONE="field-maize-159-118"
const CARRIED="house-carried"
const SOURCE_CENTER=Vector3(-41.0975,.05,-7.0315)
const REACH=3.8
const IRRIGATION_ML=1000
const MAX_LIVE_GAME_MS=10000
var registry:Registry
var runtime
var actor:EstatePlayer
var field:Node3D
var mode:String=""
var pending:float=0.
var last_ms:int=-1
var message:String=""
func bind(shared,reg:Registry,player:EstatePlayer,source_field:Node3D)->bool:
 if shared==null or not shared.ready or reg==null or reg.director!=shared.director or not is_instance_valid(player) or not is_instance_valid(source_field) or not source_field.is_inside_tree():return false
 if source_field.global_position.distance_to(SOURCE_CENTER)>.002:return false
 if not shared.director.goods.zones.has(FIELD_ZONE):return false
 runtime=shared;registry=reg;actor=player;field=source_field;last_ms=shared.climate.clock.game_ms;return true
func reachable(caller:Vector3)->bool:
 return is_instance_valid(actor) and is_instance_valid(field) and actor.input_available() and actor.interaction_enabled and actor.global_position.distance_to(field.global_position)<=REACH and caller.distance_to(actor.global_position)<.1
func equipped(kind:String)->bool:
 if not is_instance_valid(actor) or actor.inventory==null:return false
 var id:String=actor.inventory.equipped
 var item:Dictionary=actor.inventory.items.get(id,{})
 return item.get("location")=="inventory" and item.get("kind")==kind
func tx(kind:String)->String:return "s8-field:"+kind+":"+str(runtime.climate.clock.game_ms)+":"+str(runtime.director.events.size())
func reject(reason:String)->bool:message=reason;return false
func action(caller:Vector3)->bool:
 if not reachable(caller):return reject("Reach the real work cell")
 if not mode.is_empty():return pause()
 var q:Dictionary=registry.active_record(Registry.MAIZE)
 if q.is_empty() or (q.ended and registry.prepared(str(q.id))):
  if not equipped("rusted_spade_01"):return reject("Equip physical spade")
  var s:Dictionary=registry.sow(tx("sow"),Registry.MAIZE,"maize_lamuru",20,CARRIED)
  message="Maize sown" if s.ok else str(s.get("reason","sowing rejected"))
  return s.ok
 if q.ended:
  if not equipped("rusted_spade_01"):return reject("Equip physical spade to prepare")
  mode="prepare";message="Preparing soil; stay within reach";return true
 if runtime.director.crops.stage(q.id)=="harvestable":
  if not equipped("wooden_bucket_01"):return reject("Equip physical bucket to harvest")
  mode="harvest";message="Harvest work started";return true
 if not equipped("wooden_bucket_01"):return reject("Equip physical bucket and carry water")
 var r:Dictionary=registry.irrigate(tx("irrigate"),Registry.MAIZE,IRRIGATION_ML,CARRIED)
 message="1 L carried water delivered to field" if r.ok else str(r.get("reason","water unavailable"))
 return r.ok
func flush()->bool:
 if pending<=.0000001:return true
 var q:Dictionary=registry.active_record(Registry.MAIZE)
 var r:Dictionary={}
 if mode=="harvest":r=registry.work(tx("harvest-work"),Registry.MAIZE,pending)
 elif mode=="prepare":r=registry.prep_work(tx("prep-work"),Registry.MAIZE,pending)
 if not r.get("ok",false):return reject(str(r.get("reason","labour rejected")))
 pending=0.;return true
func pause()->bool:
 if not flush():return false
 mode="";message="Work paused";return true
func consume_live_receipt(receipt:Dictionary,explicit_sleep:bool=false)->bool:
 if not is_instance_valid(field):return false
 var before:=int(receipt.get("from_ms",-1));var after:=int(receipt.get("to_ms",-1))
 if after<=last_ms:return true
 if runtime.director.last_game_ms!=after or runtime.climate.last_receipt!=receipt or before!=last_ms or after-before>MAX_LIVE_GAME_MS:
  last_ms=runtime.director.last_game_ms
  pause();return reject("Non-live/discontinuous receipt: work paused")
 last_ms=after
 if mode.is_empty():return true
 if explicit_sleep or not reachable(actor.global_position) or not equipped("wooden_bucket_01" if mode=="harvest" else "rusted_spade_01"):
  return pause()
 var q:Dictionary=registry.active_record(Registry.MAIZE)
 if q.is_empty():return pause()
 var seconds:float=registry.worked(q.id) if mode=="harvest" else registry.prep_worked(q.id)
 var target:float=float(q.area)*3600./Registry.MANUAL_M2_H
 var remaining:=maxf(0.,target-seconds-pending)
 pending+=minf(float(after-before)/1000.,remaining)
 if pending>=30. or seconds+pending+1e-7>=target:
  if not flush():mode="";return false
 if (registry.worked(q.id) if mode=="harvest" else registry.prep_worked(q.id))+1e-7>=target:
  var result:Dictionary={}
  if mode=="harvest":result=registry.harvest(tx("harvest"),Registry.MAIZE,FIELD_ZONE)
  else:result=registry.prepare(tx("prepare"),Registry.MAIZE,registry.prep_worked(q.id))
  mode="";message="Work complete" if result.ok else str(result.get("reason","completion rejected"))
  return result.ok
 return true
func work_seconds()->float:
 var uid:=registry.active(Registry.MAIZE)
 return registry.worked(uid)+(pending if mode=="harvest" else 0.)
func prompt()->String:
 var q:Dictionary=registry.active_record(Registry.MAIZE)
 if q.is_empty() or (q.ended and registry.prepared(str(q.id))):return "Sow maize / spade + 20 g seed"
 if q.ended:return "Prepare soil / spade"
 if runtime.director.crops.stage(q.id)=="harvestable":return "Harvest maize / bucket"
 return "Irrigate maize / bucket + 1 L carried water"
