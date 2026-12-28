extends "res://crop_cell_visual_s2.gd"
class_name CropCellPlayableS4
## One exact work cell. Shared composition owns all clock, goods and growth.
## R2 source row visuals are retained; no auto sow, no bootstrap outside runtime.
const FIELD_ZONE="field-maize-159-118"
const CARRIED_ZONE="house-carried"
const SEED_ITEM="maize_grain_seed"
const SEED_G=20 # illustrative 8m² cell packet; not a real rate recommendation
var runtime
var sow_receipt:Dictionary={}
var action_results:Array=[]
func setup_playable(src:CropFieldA47,shared_runtime,player:EstatePlayer)->bool:
 if shared_runtime==null or not shared_runtime.ready:return false
 runtime=shared_runtime;field=src;crop=runtime.director.crops;actor=player;ledger_director=runtime.director;destination=FIELD_ZONE
 if not runtime.director.goods.zones.has(FIELD_ZONE):return false
 var expected:=Vector3((SITE_A.x+SITE_B.x)*.5-200.,.05,(SITE_A.y+SITE_B.y)*.5-125.)
 source_before=field.source_count
 for row in field.rows:
  if row.point.distance_to(expected)<.002 and int(row.points)==2 and row.model=="corn-row":exact_row=row;break
 if exact_row.is_empty():return false
 if crop.plots.has(PLOT_ID):
  var q:Dictionary=crop.plots[PLOT_ID]
  if q.crop!="maize_lamuru" or absf(float(q.area)-AREA_M2)>.0001:return false
 position=exact_row.point;field.rows.erase(exact_row)
 for key in field.spatial:field.spatial[key].erase(exact_row)
 preserved_other_rows=field.rows.size()
 var sum:int=0
 for row in field.rows:sum+=int(row.points)
 assert(sum+2==source_before and field.source_count==source_before)
 if field.rendered:field.refresh()
 if crop.plots.has(PLOT_ID) and bool(crop.plots[PLOT_ID].ended):
  for event in runtime.director.events.values():
   if event.kind=="harvest" and event.details.crop_receipt.plot_id==PLOT_ID:harvested_receipt=event.details.crop_receipt.duplicate(true)
 return true
func selected_phase()->String:
 if not crop.plots.has(PLOT_ID):return "empty"
 return super.selected_phase()
func has_equipped(kind:String)->bool:
 if not is_instance_valid(actor) or not actor.inventory:return false
 var k:String=actor.inventory.equipped
 if k.is_empty() or not actor.inventory.items.has(k):return false
 var item:Dictionary=actor.inventory.items[k]
 return item.location=="inventory" and item.kind==kind
func bucket_equipped()->bool:return has_equipped("wooden_bucket_01")
func sow_tool_equipped()->bool:return has_equipped("rusted_spade_01")
func prompt()->String:
 if phase_name=="empty":return "Sow maize - 20g seed + equipped spade"
 if phase_name=="harvested":return "Harvested - collect actual crop at field crate"
 return super.prompt()
func toggle(actor_world:Vector3)->bool:
 if phase_name!="empty":
  var result:bool=super.toggle(actor_world)
  action_results.append({"op":"harvest-work","ok":result,"reason":last_message})
  return result
 input_calls+=1
 if actor_world.distance_to(global_position)>MAX_REACH or not in_reach():
  last_message="Reach empty maize cell";action_results.append({"op":"sow","ok":false,"reason":last_message});return false
 if not sow_tool_equipped():
  last_message="Equip the actual physical spade";action_results.append({"op":"sow","ok":false,"reason":last_message});return false
 if runtime.director.goods.stock(CARRIED_ZONE,SEED_ITEM)<SEED_G:
  last_message="Insufficient carried maize seed";action_results.append({"op":"sow","ok":false,"reason":last_message});return false
 var tx:String=PLOT_ID+":sow:"+str(runtime.climate.clock.local_unix())
 var r:Dictionary=runtime.director.sow(tx,PLOT_ID,"maize_lamuru",AREA_M2,CARRIED_ZONE,SEED_ITEM,SEED_G,[3.,1.2,3.])
 if not r.ok:
  last_message=str(r.get("reason","sow rejected"));action_results.append({"op":"sow","ok":false,"reason":last_message});return false
 sow_receipt=r;last_message="Maize sown";sync_visual();action_results.append({"op":"sow","ok":true});return true
func consume_live_receipt(receipt:Dictionary,explicit_sleep:bool=false)->void:
 # Composition first consumes exactly same receipt for growth/kitchen. Cell
 # consumes only labour after shared runtime has reached this exact time.
 if int(receipt.get("to_ms",-1))!=runtime.director.last_game_ms:return
 if not crop.plots.has(PLOT_ID):return
 super.consume_live_receipt(receipt,explicit_sleep)
