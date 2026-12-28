extends Node
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Director=preload("res://sim_crop_ledger_director_s2.gd")
func _ready()->void:
 var climate=Climate.new();assert(climate.initialize({"version":1,"absolute_minute":600.,"seed":149217}))
 var items:Dictionary={}
 # Fixture economy/soil quantities only, real crop definitions and historical weather.
 for id in ["maize_grain","maize_stover","maize_grain_seed"]:items[id]={"unit":"g","mass_mg":1000,"volume_ul":1500,"price_basis":1000,"buy_idr":10000,"sell_idr":8000}
 var zones:Dictionary={};for z in ["seedbank","farm","bank","shop"]:zones[z]={"capacity_mg":2000000000000,"capacity_ul":2000000000000}
 zones["tiny"]={"capacity_mg":100,"capacity_ul":100}
 var sim=Director.new();assert(sim.setup(climate,items,zones,0))
 assert(sim.goods.produce("seed-stock","seedbank","maize_grain_seed",2000,climate.clock.local_unix(),"fixture seed").ok)
 assert(sim.sow("actual-sow","maize-plot","maize_lamuru",1000.,"seedbank","maize_grain_seed",2000,[100.,100.,100.]).ok)
 assert(sim.goods.stock("seedbank","maize_grain_seed")==0 and not sim.sow("actual-sow","maize-plot","maize_lamuru",1000.,"seedbank","maize_grain_seed",2000,[100.,100.,100.]).ok)
 assert(not sim.harvest("too-early","maize-plot","manual",3600.,1000.,"farm",true).ok)
 # This explicit accelerated test advances game days; ordinary active play stays 10x.
 # Use genuine historical hourly rain/temp/solar. No synthetic rain row.
 climate.advance_minutes(1440.*180.)
 var growth:Dictionary=sim.process_clock(climate.last_receipt)
 assert(growth.ok and growth.updates.size()>=179 and sim.crops.stage("maize-plot")=="harvestable")
 var s_before:Dictionary=sim.state()
 assert(not sim.harvest("too-little-work","maize-plot","manual",1.,1000.,"farm",true).ok)
 assert(not sim.harvest("harvest","maize-plot","manual",3600.,1000.,"tiny",true).ok)
 assert(sim.state()==s_before,"failed storage must not mutate crop or inventory")
 var h:Dictionary=sim.harvest("harvest","maize-plot","manual",3600.,1000.,"farm",true)
 assert(h.ok and sim.crops.stage("maize-plot")=="finished")
 var dry_sum:int=0
 for v in sim.goods.stats("farm").known_dry_g.values():dry_sum+=int(v)
 assert(dry_sum+int(h.details.loss_dry_g)==int(h.details.total_dry_g))
 assert(not sim.harvest("harvest","maize-plot","manual",3600.,1000.,"farm",true).ok)
 var grain:int=sim.goods.stock("farm","maize_grain")
 assert(grain>1000 and sim.goods.transfer("to-bank","farm","bank","maize_grain",grain).ok)
 assert(sim.goods.sell("sale","bank","shop","maize_grain",1000).ok and sim.goods.cash_idr==8000)
 assert(sim.goods.stock("bank","maize_grain")==grain-1000 and sim.goods.stock("shop","maize_grain")==1000)
 assert(not sim.goods.sell("oversale","bank","shop","maize_grain",grain).ok)
 var new_climate=Climate.new();assert(new_climate.initialize(JSON.parse_string(JSON.stringify(climate.state()))))
 var new_sim=Director.new();assert(new_sim.setup(new_climate,items,zones,0) and new_sim.restore(JSON.parse_string(JSON.stringify(sim.state()))))
 assert(new_sim.goods.cash_idr==8000 and new_sim.goods.stock("bank","maize_grain")==grain-1000 and new_sim.crops.stage("maize-plot")=="finished")
 print("S2_ACTUAL_CLOCK_CLIMATE_HARVEST_LEDGER_PASS ",{"crop":"maize_lamuru","actual_history_replay":true,"game_days_tested":growth.updates.size(),"harvest_wet_grain_g":grain,"dry_g":h.details.total_dry_g,"loss_dry_g":h.details.loss_dry_g,"sale_fixture_idr":new_sim.goods.cash_idr,"stock_rollback_capacity":true,"seed_debit":true,"no_duplicate":true,"save_restore":true})
 get_tree().quit()
