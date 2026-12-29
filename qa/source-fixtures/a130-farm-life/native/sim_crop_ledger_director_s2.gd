extends RefCounted
class_name SimCropLedgerDirectorS2
## First real shared-clock crop -> storage transaction coordinator.
## No independent clock, no fake inventory, no production scene edits.
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Crop=preload("res://sim_crop_growth_s2.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
var climate:Climate
var crops:Crop=Crop.new()
var goods:Ledger=Ledger.new()
var last_game_ms:int=0
var events:Dictionary={}
var physical_registry # optional source gated S8 lane, canonical events own lifecycle
var registry_operation:bool=false
func setup(actual_climate:Climate,items:Dictionary,zones:Dictionary,cash:int)->bool:
 if actual_climate==null or not actual_climate.source_ready or not crops.setup() or not goods.setup(items,zones,cash):return false
 climate=actual_climate;last_game_ms=climate.clock.game_ms;events={};return true
func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _public_event(tx:String,kind:String,detail:Dictionary)->Dictionary:
 var result:Dictionary={"ok":true,"event_id":tx,"kind":kind,"details":detail}
 events[tx]=result.duplicate(true);return result
func process_clock(r:Dictionary,irrigation_days:Dictionary={})->Dictionary:
 if not r.has("from_ms") or not r.has("to_ms") or not r.has("from_local_unix") or not r.has("to_local_unix"):return _fail("invalid clock receipt")
 var from_ms:int=int(r.from_ms);var to_ms:int=int(r.to_ms)
 if to_ms==last_game_ms:return {"ok":true,"duplicate_or_zero":true,"updates":[]}
 if from_ms!=last_game_ms or to_ms<from_ms or to_ms!=climate.clock.game_ms:return _fail("noncontiguous or stale clock receipt")
 var weather:Dictionary={}
 var first_day:int=floori(float(r.from_local_unix)/86400.);var end_day:int=floori(float(r.to_local_unix)/86400.)
 if not crops.plots.is_empty():
  for stamp in range(first_day,end_day):
   var hours:Array=[]
   for h in range(24):
    var start:float=float(stamp)*86400.+float(h)*3600.
    var m:Dictionary=climate.history.sample(start+1800.,climate.seed_value)
    if not m.has("temperature_c") or not m.has("solar_wm2"):return _fail("historical row missing")
    var rain_mm:float=climate.history.integrate_rain(start,start+3600.,climate.seed_value)
    hours.append({"rain_mm":rain_mm,"temp_c":m.temperature_c,"solar_w_m2":m.solar_wm2,"relative_humidity_pct":m.relative_humidity_pct,"wind_m_s":m.wind_speed_mps})
   weather[stamp]=hours
 var before:=crops.state()
 var inputs:=irrigation_days.duplicate(true)
 if physical_registry!=null:
  # Authenticated debits in the same canonical goods store, not free water.
  for day in inputs:
   for uid in inputs[day]:
    if physical_registry.belongs(str(uid)):return _fail("registered irrigation requires goods ledger debit")
  var charged:Dictionary=physical_registry.irrigation_for_receipt(r)
  for day in charged:
   if not inputs.has(day):inputs[day]={}
   inputs[day].merge(charged[day],true)
 var applied:=crops.process_receipt(r,weather,inputs)
 if not applied.ok:
  assert(crops.restore(before));return applied
 last_game_ms=to_ms
 return applied
func sow(tx:String,plot_id:String,crop_id:String,area_m2:float,seed_zone:String,seed_item:String,seed_qty:int,nutrients:Array,greenhouse:bool=false)->Dictionary:
 # Trusted actual field interaction must establish plot/seed/tool reach before this action.
 if physical_registry!=null and physical_registry.owns_id(plot_id) and not registry_operation:return _fail("registered plot requires registry action")
 if tx.is_empty() or events.has(tx):return _fail("duplicate sow event")
 var before_goods:=goods.state();var old_crop:=crops.state()
 var debit:=goods.consume(tx+":seed",seed_zone,seed_item,seed_qty,"real crop sowing fixture")
 if not debit.ok:return debit
 if not crops.sow(plot_id,crop_id,area_m2,climate.clock.local_unix(),greenhouse,nutrients):
  assert(goods.restore(before_goods) and crops.restore(old_crop));return _fail("sow rejected")
 return _public_event(tx,"sow",{"plot":plot_id,"crop":crop_id,"area_m2":area_m2,"seed_qty_base":seed_qty,"seed_item":seed_item})
func harvest(tx:String,plot_id:String,method:String,work_seconds:float,capacity_m2_per_h:float,destination:String,reserve_seed:bool)->Dictionary:
 # Actual tool/plot adapter supplies measured labour and reach; not a UI free harvest.
 if physical_registry!=null and physical_registry.owns_id(plot_id) and not registry_operation:return _fail("registered plot requires registry action")
 if tx.is_empty() or events.has(tx):return _fail("duplicate harvest event")
 var before_crop:=crops.state();var before_goods:=goods.state()
 var h:=crops.harvest(plot_id,tx+":crop",method,work_seconds,capacity_m2_per_h,reserve_seed)
 if not h.ok:return h
 var deposit:Array=[];var loss_dry:int=0;var total_dry:int=0
 for b in h.lots:
  total_dry+=int(b.dry_g)
  if b.item_id=="harvest_loss":loss_dry+=int(b.dry_g)
  else:deposit.append(b)
 if deposit.is_empty():
  assert(crops.restore(before_crop));return _fail("no depositable crop")
 var stored:=goods.produce_bundle(tx+":deposit",destination,deposit,climate.clock.local_unix(),"crop:"+str(h.event_id))
 if not stored.ok:
  assert(crops.restore(before_crop) and goods.restore(before_goods));return stored
 return _public_event(tx,"harvest",{"crop_receipt":h,"storage_receipt":stored,"total_dry_g":total_dry,"loss_dry_g":loss_dry,"destination":destination})
func state()->Dictionary:return {"version":1,"last_game_ms":last_game_ms,"crop":crops.state(),"goods":goods.state(),"events":events.duplicate(true)}
func restore(data:Dictionary)->bool:
 if int(data.get("version",0))!=1 or int(data.get("last_game_ms",-1))!=climate.clock.game_ms or not data.get("events") is Dictionary:return false
 var old_crop:=crops.state();var old_goods:=goods.state()
 if not crops.restore(data.get("crop",{})) or not goods.restore(data.get("goods",{})):
  assert(crops.restore(old_crop) and goods.restore(old_goods));return false
 last_game_ms=int(data.last_game_ms);events=data.events.duplicate(true);return true
