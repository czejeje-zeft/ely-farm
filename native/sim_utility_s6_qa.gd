extends Node
const Utility=preload("res://sim_utility_s6.gd")
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Livestock=preload("res://sim_livestock_schema_s5.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
# Test calibration only: 1182m2 agrivoltaic area x assumed 40% PV cover.
const P:Dictionary={"pv_area_m2":472.8,"pv_efficiency":.20,"system_derate":.78,"inverter_w":60000.,"battery_capacity_wh":200000,"roof_catchment_m2":207.,"rain_capture_efficiency":.80,"raw_tank_capacity_ml":20000000,"treatment_wh_per_ml":.002,"abstract_treatment_enabled":true}
func _ready()->void:
 var c=Climate.new();assert(c.initialize({"version":1,"absolute_minute":600.,"seed":149217}))
 var g=Ledger.new();var zones=Livestock.extend_zones(Catalog.zones());zones["tiny"]={"capacity_mg":1,"capacity_ul":1}
 assert(g.setup(Livestock.extend_catalog(Catalog.catalog()),zones,0))
 var u=Utility.new();assert(u.setup(c,g,P))
 assert(not u.treat_water("no-water",1000,"livestock-water-utility").ok and not u.consume_electricity("no-power",1,"fixture").ok)
 c.advance_minutes(1440.*30.);var cycle=u.process_receipt(c.last_receipt)
 assert(cycle.ok and u.energy_generated_wh>0 and u.rain_captured_ml>0 and u.battery_wh<=200000 and u.raw_ml<=20000000 and u.mass_balanced())
 # Same actual source, same 30-day elapsed interval, hourly partitioning.
 var split_c=Climate.new();assert(split_c.initialize({"version":1,"absolute_minute":600.,"seed":149217}))
 var split=Utility.new();assert(split.setup(split_c,g,P))
 for i in range(720):
  split_c.advance_minutes(60.);assert(split.process_receipt(split_c.last_receipt).ok)
 assert(absi(split.energy_generated_wh-u.energy_generated_wh)<=1 and absi(split.rain_captured_ml-u.rain_captured_ml)<=1)
 var before=u.state();var before_goods=g.state()
 assert(not u.treat_water("bad-capacity",1000,"tiny").ok and u.state()==before and g.state()==before_goods)
 assert(u.treat_water("treatment",20000,"livestock-water-utility").ok and g.stock("livestock-water-utility","water-potable")==20000 and not u.treat_water("treatment",20000,"livestock-water-utility").ok)
 assert(u.consume_electricity("lamp-test",250,"test energy").ok and not u.consume_electricity("lamp-test",250,"test energy").ok)
 assert(u.process_receipt(c.last_receipt).duplicate and u.mass_balanced())
 var n=Utility.new();assert(n.setup(c,g,P) and n.restore(JSON.parse_string(JSON.stringify(u.state()))) and n.mass_balanced() and n.battery_wh==u.battery_wh)
 var corrupt:Dictionary=u.state();corrupt.events.erase("treatment");assert(not n.restore(corrupt) and n.mass_balanced())
 c.running=false;c.advance(10.);assert(n.process_receipt(c.last_receipt).duplicate)
 print("S6_ACTUAL_HISTORY_UTILITY_PASS ",{"game_calibration_only":true,"historical_days":30,"generated_wh":n.energy_generated_wh,"spill_wh":n.energy_spill_wh,"captured_ml":n.rain_captured_ml,"overflow_ml":n.rain_overflow_ml,"treated_ml":n.treated_ml,"same_goods":true,"finite_power_water":true,"capacity_rollback":true,"duplicate_denied":true,"restore":true,"mass_balance":n.mass_balanced()})
 get_tree().quit()
