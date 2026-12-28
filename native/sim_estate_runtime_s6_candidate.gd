extends "res://sim_estate_runtime_s5.gd"
class_name SimEstateRuntimeS6Candidate
## Same S0/S1 clock, one S4 ledger; no additional phantom power/stock.
const UtilityS6=preload("res://sim_utility_s6.gd")
const UTILITY_PROFILE:Dictionary={"pv_area_m2":472.8,"pv_efficiency":.20,"system_derate":.78,"inverter_w":60000.,"battery_capacity_wh":200000,"roof_catchment_m2":207.,"rain_capture_efficiency":.80,"raw_tank_capacity_ml":20000000,"treatment_wh_per_ml":.002,"abstract_treatment_enabled":true}
var utility=UtilityS6.new()
func initialize(shared_climate:Climate,saved:Dictionary={})->bool:
 var base:=saved.duplicate(true)
 if not base.is_empty():
  if int(base.get("version",0))!=3 or not base.get("utility_s6") is Dictionary:return false
  base.version=2
 if not super.initialize(shared_climate,base):return false
 if not utility.setup(climate,director.goods,UTILITY_PROFILE):ready=false;return false
 if not saved.is_empty() and not utility.restore(saved.utility_s6):ready=false;return false
 return true
func consume_receipt(receipt:Dictionary)->Dictionary:
 var r:Dictionary=super.consume_receipt(receipt)
 if not r.ok:return r
 if utility.last_game_ms==climate.clock.game_ms:return r
 var u:Dictionary=utility.process_receipt(receipt)
 if not u.ok:halted_reason=str(u.get("reason","utility receipt failed"));return u
 r["utility"]=u;return r
func state()->Dictionary:
 var d:=super.state()
 if d.is_empty() or utility.last_game_ms!=climate.clock.game_ms or not utility.mass_balanced():return {}
 d.version=3;d["utility_s6"]=utility.state();return d
