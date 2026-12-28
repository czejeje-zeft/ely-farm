extends Node
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const Schema=preload("res://sim_livestock_schema_s5.gd")
const Herd=preload("res://sim_livestock_s5.gd")
func weather_for(climate,receipt:Dictionary)->Dictionary:
 var out:Dictionary={}
 var first:int=floori(float(receipt.from_local_unix)/3600.);var last:int=floori(float(receipt.to_local_unix)/3600.)
 for h in range(first+1,last+1):
  var w:Dictionary=climate.history.sample(float(h)*3600.-1800.,climate.seed_value)
  out[h]={"temp_c":w.temperature_c}
 return out
func make_world()->Dictionary:
 var climate=Climate.new();assert(climate.initialize({"version":1,"absolute_minute":0.,"seed":149217}))
 var g=Ledger.new();assert(g.setup(Schema.extend_catalog(Catalog.catalog()),Schema.extend_zones(Catalog.zones()),Catalog.INITIAL_CASH))
 assert(Catalog.bootstrap_new_game(g,climate.clock.local_unix()))
 var h=Herd.new();assert(h.setup(g,climate.clock))
 return {"climate":climate,"goods":g,"herd":h}
func _ready()->void:
 var world:Dictionary=make_world();var climate=world.climate;var goods=world.goods;var h=world.herd
 assert(h.animals.size()==206)
 assert(not h.configure_lifecycle("cow-001","male",1200,true,30))
 assert(not h.configure_lifecycle("hen-001","female",80,true))
 for i in range(1,7):assert(h.configure_lifecycle("cow-%03d"%i,"female",1200,true,30))
 for i in range(1,101):assert(h.configure_lifecycle("hen-%03d"%i,"female",400,true))
 assert(not h.collect("early",["cow-001"],"milk-raw").ok)
 assert(not h.deliver_feed("empty","cow",1000).ok and not h.deliver_water("empty-water","cow",1000).ok)
 # Unknown dry ration is intentionally rejected, never treated as nutrition.
 assert(goods.produce("unknown-ration","feedbank","ration-dairy",1000,climate.clock.local_unix(),"QA unknown dry mass").ok)
 assert(not h.deliver_feed("unknown","cow",1000).ok)
 assert(goods.consume("remove-unknown","feedbank","ration-dairy",1000,"QA remove unknown lot").ok)
 var initial:Dictionary={};var water_total:int=0
 for sp in Schema.PROFILES:
  var p:Dictionary=Schema.PROFILES[sp]
  var dry:int=int(p.count)*int(p.dm_day_g)*2+int(p.count)*10
  var moisture:float=.55 if sp=="cow" else .12
  var wet:int=ceili(float(dry)/(1.-moisture))
  var water:int=roundi(float(p.count)*float(p.water_day_ml)*2.0*1.5)
  initial[sp]={"dry":dry,"wet":wet,"water":water};water_total+=water
  assert(goods.produce_bundle("fixture-ration:"+sp,"feedbank",[{"item_id":p.ration,"qty_base":wet,"dry_g":dry,"tradable":false}],climate.clock.local_unix(),"QA qualified ration fixture, not agronomic formula").ok)
  assert(h.deliver_feed("deliver:"+sp,sp,wet).ok)
 assert(goods.produce("fixture-water-utility",Schema.WATER_ZONE,Schema.WATER_ITEM,water_total,climate.clock.local_unix(),"QA explicitly charged utility, not produced by gameplay").ok)
 for sp in Schema.PROFILES:assert(h.deliver_water("water:"+sp,sp,int(initial[sp].water)).ok)
 var record:Dictionary={}
 for day in range(2):
  climate.advance_minutes(1440.)
  var w:Dictionary=weather_for(climate,climate.last_receipt)
  var r:Dictionary=h.process_receipt(climate.last_receipt,w);assert(r.ok and r.hours==24)
  assert(h.process_receipt(climate.last_receipt,w).duplicate)
  assert(h.completed_days==day+1)
  var ids:Array=[]
  for i in range(1,11):ids.append("cow-%03d"%i)
  if day==1:
   var before:Dictionary=h.state();var old_goods:Dictionary=goods.state()
   assert(not h.collect("milk-capacity",ids,"milk-raw").ok,"milk storage capacity must reject without loss")
   assert(h.state()==before and goods.state()==old_goods)
   var previous:int=goods.stock(Schema.OUTPUT_ZONE,"milk-raw")
   assert(goods.transfer("cooler-transfer",Schema.OUTPUT_ZONE,"farm","milk-raw",previous).ok)
  var milk:Dictionary=h.collect("milk-"+str(day),ids,"milk-raw");assert(milk.ok and milk.quantity>0 and milk.animal_ids.size()==6)
  assert(not h.collect("milk-"+str(day),ids,"milk-raw").ok and not h.collect("milk-again-"+str(day),ids,"milk-raw").ok)
  record["milk_day"+str(day)]=milk.quantity
 var hens:Array=[];for i in range(1,101):hens.append("hen-%03d"%i)
 var eggs:Dictionary=h.collect("eggs",hens,"egg");assert(eggs.ok and eggs.quantity<=100 and eggs.quantity>0)
 assert(not h.collect("eggs-again",hens,"egg").ok)
 assert(not goods.sell("raw-milk-sale",Schema.OUTPUT_ZONE,"shop","milk-raw",1000).ok)
 for sp in Schema.PROFILES:
  var zone:String=Schema.trough(sp);var p:Dictionary=Schema.PROFILES[sp];var s:Dictionary=goods.stats(zone)
  assert(int(initial[sp].wet)==int(h.consumed_wet_g[sp])+goods.stock(zone,p.ration))
  assert(int(initial[sp].dry)==int(h.consumed_dry_g[sp])+int(s.known_dry_g.get(p.ration,0)))
  assert(int(initial[sp].water)==int(h.consumed_water_ml[sp])+goods.stock(zone,Schema.WATER_ITEM))
  var fed:int=0;var drunk:int=0
  for a in h.animals.values():
   if a.species==sp:fed+=int(a.fed_dm_g);drunk+=int(a.drunk_ml)
  assert(fed==int(h.consumed_dry_g[sp]) and drunk==int(h.consumed_water_ml[sp]))
 var h_state:Dictionary=h.state();var gs:Dictionary=goods.state()
 var restored_climate=Climate.new();assert(restored_climate.initialize(JSON.parse_string(JSON.stringify(climate.state()))))
 var restored_goods=Ledger.new();assert(restored_goods.setup(Schema.extend_catalog(Catalog.catalog()),Schema.extend_zones(Catalog.zones()),0));assert(restored_goods.restore(JSON.parse_string(JSON.stringify(gs))))
 var restored=Herd.new();assert(restored.setup(restored_goods,restored_climate.clock) and restored.restore(JSON.parse_string(JSON.stringify(h_state))))
 assert(restored.completed_days==2 and restored.collections.size()==3)
 # Separate isolated QA deprivation scenario, no economic stocks injected.
 var poor:Dictionary=make_world()
 assert(poor.herd.configure_lifecycle("cow-001","female",1200,true,30))
 assert(poor.herd.configure_lifecycle("hen-001","female",400,true))
 poor.climate.advance_minutes(1440.*2.)
 var pw:Dictionary=weather_for(poor.climate,poor.climate.last_receipt)
 var pr:Dictionary=poor.herd.process_receipt(poor.climate.last_receipt,pw);assert(pr.ok and pr.hours==48)
 assert(not poor.herd.collect("none",["cow-001"],"milk-raw").ok and not poor.herd.collect("none-egg",["hen-001"],"egg").ok)
 assert(int(poor.herd.animals["cow-001"].healthy)<800 and poor.herd.consumed_water_ml.cow==0)
 print("S5_LIVESTOCK_ACTUAL_HEADLESS_PASS ",JSON.stringify({"animals":h.animals.size(),"species":Schema.PROFILES.size(),"actual_historical_hours":h.processed_hours,"milk_raw_ml":record,"hen_eggs":eggs.quantity,"wet_dry_water_conservation":true,"unknown_dry_rejected":true,"capacity_rollback":true,"lifecycle_and_welfare_gates":true,"no_raw_milk_sale":true,"duplicate_receipt_and_collection_rejected":true,"save_restore":true,"deprivation_output_zero":true,"consumed_dry_g":h.consumed_dry_g,"consumed_water_ml":h.consumed_water_ml}))
 get_tree().quit()
