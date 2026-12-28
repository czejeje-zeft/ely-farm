extends "res://sim_estate_runtime_s4.gd"
class_name SimEstateRuntimeS5
## Candidate composition with one S4 director/goods and same S0 climate clock.
## Year1 no active feeding/production; explicit Year2 arrival after supply audit.
const LivestockSchema=preload("res://sim_livestock_schema_s5.gd")
const Livestock=preload("res://sim_livestock_s5.gd")
var livestock=Livestock.new()
var livestock_arrived:bool=false
var arrival_event:Dictionary={}
const REQUIRED_FEED_DAYS:int=365
const REQUIRED_WATER_DAYS:int=3
func initialize(shared_climate:Climate,saved:Dictionary={})->bool:
 if shared_climate==null or not shared_climate.source_ready:return false
 climate=shared_climate
 if not director.setup(climate,LivestockSchema.extend_catalog(Catalog.catalog()),LivestockSchema.extend_zones(Catalog.zones()),Catalog.INITIAL_CASH):return false
 if not kitchen.setup(director.goods,climate.clock) or not livestock.setup(director.goods,climate.clock):return false
 if saved.is_empty():
  if not Catalog.bootstrap_new_game(director.goods,climate.clock.local_unix()):return false
 else:
  if int(saved.get("version",0))!=2 or int(saved.get("shared_game_ms",-1))!=climate.clock.game_ms:return false
  if not director.restore(saved.get("director",{})) or not kitchen.restore(saved.get("kitchen",{})) or not livestock.restore(saved.get("livestock_s5",{})):return false
  if typeof(saved.get("livestock_arrived"))!=TYPE_BOOL or not saved.get("arrival_event") is Dictionary:return false
  livestock_arrived=bool(saved.livestock_arrived);arrival_event=saved.arrival_event.duplicate(true)
  if livestock_arrived and arrival_event.is_empty():return false
 ready=true;halted_reason="";return true
func anniversary_unix()->int:
 var d:Dictionary=Time.get_datetime_dict_from_unix_time(climate.clock.start_local_unix)
 d.year=int(d.year)+1
 if int(d.month)==2 and int(d.day)==29:d.day=28
 return int(Time.get_unix_time_from_datetime_dict(d))
func arrival_readiness()->Dictionary:
 var shortages:Dictionary={};var feed_dm_need:int=0;var water_need:int=0
 for species in LivestockSchema.PROFILES:
  var p:Dictionary=LivestockSchema.PROFILES[species]
  var dry:int=int(p.count)*int(p.dm_day_g)*REQUIRED_FEED_DAYS
  var stock:int=0
  for batch in director.goods.lots.get("feedbank",[]):
   if batch.item_id==p.ration and batch.has("dry_g") and int(batch.dry_g)>0 and int(batch.dry_g)<=int(batch.qty_base):stock+=int(batch.dry_g)
  feed_dm_need+=dry;water_need+=roundi(float(p.count)*float(p.water_day_ml)*float(REQUIRED_WATER_DAYS)*1.5)
  shortages[species]={"need_dry_g":dry,"verified_stock_dry_g":stock,"short_dry_g":maxi(0,dry-stock)}
 var completed_year:bool=climate.clock.local_unix()>=anniversary_unix()
 var water_stock:int=director.goods.stock(LivestockSchema.WATER_ZONE,LivestockSchema.WATER_ITEM)
 var roster_ready:bool=true
 for a in livestock.animals.values():
  if a.sex=="unknown" or int(a.age_days)<0:roster_ready=false;break
 var feed_ready:bool=true
 for q in shortages.values():
  if int(q.short_dry_g)>0:feed_ready=false;break
 return {"ready":completed_year and feed_ready and water_stock>=water_need and roster_ready and not livestock_arrived,"year1_completed":completed_year,"feed_ready":feed_ready,"roster_ready":roster_ready,"feed_need_dm_g":feed_dm_need,"feed_shortages":shortages,"water_target_ml":water_need,"water_stock_ml":water_stock,"requires_actual_utility_treatment":true}
func request_arrival(tx:String,operator_confirmed:bool,utility_verified:bool)->Dictionary:
 if tx.is_empty() or livestock_arrived or not operator_confirmed or not utility_verified:return {"ok":false,"reason":"explicit arrival approval and operational measured potable supply required"}
 var audit:=arrival_readiness()
 if not audit.ready:return {"ok":false,"reason":"Year1 preparation or feed/water/lifecycle roster incomplete","readiness":audit}
 livestock_arrived=true;livestock.day_hours=0
 arrival_event={"event_id":tx,"game_ms":climate.clock.game_ms,"readiness":audit}
 return {"ok":true,"event":arrival_event.duplicate(true)}
func consume_receipt(receipt:Dictionary)->Dictionary:
 var r:Dictionary=super.consume_receipt(receipt)
 if not r.ok:return r
 if not livestock_arrived:
  livestock.last_game_ms=climate.clock.game_ms;return r
 if int(receipt.get("to_ms",-1))==livestock.last_game_ms:return r
 var hours:Dictionary={}
 for h in range(floori(float(receipt.from_local_unix)/3600.)+1,floori(float(receipt.to_local_unix)/3600.)+1):
  var w:Dictionary=climate.history.sample(float(h)*3600.-1800.,climate.seed_value)
  if not w.has("temperature_c"):
   halted_reason="livestock weather cache missing";return {"ok":false,"reason":halted_reason}
  hours[h]={"temp_c":w.temperature_c}
 var animal_result:Dictionary=livestock.process_receipt(receipt,hours)
 if not animal_result.ok:
  halted_reason=str(animal_result.get("reason","livestock receipt failed"));return animal_result
 r["livestock"]=animal_result;return r
func state()->Dictionary:
 var d:Dictionary=super.state()
 if d.is_empty() or livestock.last_game_ms!=climate.clock.game_ms:return {}
 d.version=2;d["livestock_s5"]=livestock.state();d["livestock_arrived"]=livestock_arrived;d["arrival_event"]=arrival_event.duplicate(true);return d
