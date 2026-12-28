extends RefCounted
class_name SimEstateRuntimeS4
## Root composition: climate clock is the only time source and director
## owns the only goods object. Physical adapters and menus share that object.
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Director=preload("res://sim_crop_ledger_director_s2.gd")
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Kitchen=preload("res://sim_kitchen_jobs_s4.gd")
var climate:Climate
var director:Director=Director.new()
var kitchen:Kitchen=Kitchen.new()
var ready:bool=false
var halted_reason:String=""
func initialize(shared_climate:Climate,saved:Dictionary={})->bool:
 if shared_climate==null or not shared_climate.source_ready:return false
 climate=shared_climate
 if not director.setup(climate,Catalog.catalog(),Catalog.zones(),Catalog.INITIAL_CASH):return false
 if not kitchen.setup(director.goods,climate.clock):return false
 if saved.is_empty():
  if not Catalog.bootstrap_new_game(director.goods,climate.clock.local_unix()):return false
 else:
  if int(saved.get("version",0))!=1 or int(saved.get("shared_game_ms",-1))!=climate.clock.game_ms:return false
  if not director.restore(saved.get("director",{})) or not kitchen.restore(saved.get("kitchen",{})):return false
 ready=true;halted_reason="";return true
func consume_receipt(receipt:Dictionary)->Dictionary:
 if not ready or not halted_reason.is_empty():return {"ok":false,"reason":"runtime not ready or halted: "+halted_reason}
 if receipt.is_empty() and director.last_game_ms==climate.clock.game_ms:return {"ok":true,"unchanged":true}
 var from_ms:int=int(receipt.get("from_ms",-1));var to_ms:int=int(receipt.get("to_ms",-1))
 if to_ms==director.last_game_ms:return {"ok":true,"unchanged":true}
 if from_ms!=director.last_game_ms or to_ms!=climate.clock.game_ms:
  halted_reason="clock receipt chain broken";return {"ok":false,"reason":halted_reason}
 var growth:=director.process_clock(receipt)
 if not growth.ok:
  halted_reason=str(growth.get("reason","crop update failed"));return growth
 # Kitchen completion derives from the same absolute clock, no timer or
 # extra advance. Explicit sleep is handled by the caller exactly once.
 var cooked:=kitchen.update()
 return {"ok":true,"growth":growth.updates,"kitchen_receipts":cooked,"game_ms":to_ms}
func state()->Dictionary:
 if not ready or not halted_reason.is_empty() or director.last_game_ms!=climate.clock.game_ms:return {}
 return {"version":1,"shared_game_ms":climate.clock.game_ms,"director":director.state(),"kitchen":kitchen.state()}
