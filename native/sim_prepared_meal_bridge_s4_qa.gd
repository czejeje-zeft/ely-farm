extends SceneTree
const Jobs=preload("res://sim_kitchen_jobs_s4.gd")
const Goods=preload("res://sim_goods_ledger_s4.gd")
const Clock=preload("res://sim_world_clock_s0.gd")
const Needs=preload("res://player_needs_state.gd")
const Nutrition=preload("res://sim_prepared_nutrition_s4.gd")
const Bridge=preload("res://sim_prepared_meal_bridge_s4.gd")
var goods:SimGoodsLedgerS4
var clock:SimWorldClockS0
var jobs:SimKitchenJobsS4
var needs:RefCounted
var bridge:RefCounted
var utility:Dictionary
var proofs:Array=[]
const CTX:Dictionary={"activity":"idle","meal_actor_in_reach":true}
var table:Dictionary={"station_id":"main_table","actor_in_reach":true,"from_zone":"house-carried","duration_game_seconds":480}
func _initialize()->void:call_deferred("run")
func zones()->Dictionary:
 var z:Dictionary=Jobs.STORAGE.duplicate(true)
 z["player-meal-reserve"]={"capacity_mg":2000000,"capacity_ul":5000000,"private_station":true};return z
func make_utility()->Dictionary:
 return {"food_g":{},"water_ml":{"house_tank":100000},"stations":{"main_table":{"kind":"table","usable":true,"reserved_by":""},"main_bed":{"kind":"bed","usable":true,"reserved_by":""},"house_shower":{"kind":"shower","usable":true,"reserved_by":"","flow_ml_per_min":7000,"water_source":"house_tank"}},"action_reservations":{}}
func clone(d:Dictionary)->Dictionary:return JSON.parse_string(JSON.stringify(d))
func close(a:float,b:float,tol:float=.0001)->bool:return absf(a-b)<tol
func tick(seconds:int,context:Dictionary=CTX)->Dictionary:
 var r:Dictionary=clock.advance_game_seconds(seconds);var result:Dictionary=bridge.advance_shared_receipt(r,context);assert(result.ok,str(result));return result
func seed_raw_fixture(zone:String,items:Dictionary)->void:
 for item in items:assert(goods.produce("fixture:"+zone+":"+item,zone,item,items[item],0,"QA raw fixture").ok)
func cook(station:String,id:String)->void:
 var r:Dictionary=jobs.start(station,id);assert(r.ok,str(r));assert(goods.stock(r.job.reserve_zone,jobs.recipes[id].ingredients.keys()[0])>0)
 tick(int(jobs.recipes[id].duration_game_s));var finished:Array=jobs.update();assert(finished.size()==1 and finished[0].result.ok,str(finished))
func run()->void:
 goods=Goods.new();clock=Clock.new();jobs=Jobs.new();needs=Needs.new();utility=make_utility();bridge=Bridge.new()
 assert(goods.setup(jobs.catalog(),zones(),0) and jobs.setup(goods,clock) and needs.reset_at(0.) and bridge.setup(goods,clock,needs,utility))
 seed_raw_fixture("kitchen-prep",{"rice-raw":150,"water-potable":225,"egg":2,"oil":10,"salt":1})
 seed_raw_fixture("bakery-prep",{"flour":250,"milk":150,"butter":40,"sugar":25,"egg":1,"yeast":5,"salt":3})
 cook("kitchen-stove","rice-pot");cook("kitchen-stove","omelette-pan");cook("bakery-mixer","mix-roll-dough");cook("bakery-bench","proof-roll-dough");cook("bakery-oven","bake-rolls")
 assert(goods.stock("kitchen-output","cooked-rice")==350 and goods.stock("kitchen-output","omelette")==100 and goods.stock("bakery-output","bread-roll")==6)
 assert(jobs.transfer("kitchen-output","house-carried","cooked-rice",350).ok)
 assert(jobs.transfer("kitchen-output","house-carried","omelette",100).ok)
 assert(jobs.transfer("bakery-output","house-carried","bread-roll",6).ok)
 var plate:Dictionary={"cooked-rice":180,"omelette":100};var estimate:Dictionary=Nutrition.preview_from_zone(goods,"house-carried",plate);assert(estimate.ok,str(estimate));assert(close(estimate.nutrition.kcal,150.*365./100.*180./350.+143.+10.*.92*884./100.))
 var roll:Dictionary=Nutrition.preview_from_zone(goods,"house-carried",{"bread-roll":1});assert(roll.ok,str(roll));assert(roll.edible_weight_g==75. and close(roll.nutrition.kcal,(250.*364.+154.5*61.+40.*717.+25.*387.+50.*143.+5.*325.)/100./6.))
 proofs.append({"case":"actual five canonical recipes, exact transferred lineage, edible output mass and nutrient derivation","plate":estimate,"roll":roll})
 var bad_table:Dictionary=table.duplicate();bad_table.actor_in_reach=false
 var n:int=goods.transactions.size();assert(not bridge.start_prepared_meal(bad_table,plate).ok and not bridge.start_prepared_meal(table,{"cooked-rice":351}).ok and not bridge.request_nonmeal("eat",table).ok and goods.transactions.size()==n)
 var req:Dictionary=bridge.start_prepared_meal(table,plate);assert(req.ok,str(req));assert(goods.stock("house-carried","cooked-rice")==170 and goods.stock("player-meal-reserve","cooked-rice")==180 and not goods.snapshot().zones.has("player-meal-reserve") and goods.snapshot(true).zones.has("player-meal-reserve"))
 assert(not bridge.start_prepared_meal(table,plate).ok and not bridge.request_nonmeal("sleep",{"station_id":"main_bed","actor_in_reach":true}).ok and needs.consumed_total.kcal==0.)
 tick(240);assert(needs.consumed_total.kcal==0. and close(bridge.status().active_action.progress,.5))
 clock.set_paused(true);var r:Dictionary=clock.advance_real_seconds(60.);assert(r.elapsed_game_ms==0 and bridge.advance_shared_receipt(r,{"paused":true,"activity":"idle","meal_actor_in_reach":true}).ok and close(bridge.status().active_action.progress,.5));clock.set_paused(false)
 var done:Dictionary=tick(240);assert(done.meal_events.size()==1 and done.meal_events[0].completed and close(needs.consumed_total.kcal,estimate.nutrition.kcal) and goods.lots["player-meal-reserve"].is_empty() and utility.stations.main_table.reserved_by=="")
 assert(not bridge.advance_shared_receipt({"from_ms":clock.game_ms-240000,"to_ms":clock.game_ms,"elapsed_game_ms":240000},CTX).ok and close(needs.consumed_total.kcal,estimate.nutrition.kcal));proofs.append({"case":"actual reserve, pause, exactly-once consumption and replay gate","completion":done.meal_events[0]})
 req=bridge.start_prepared_meal(table,{"bread-roll":1});assert(req.ok);tick(120);assert(bridge.cancel_meal().ok and goods.stock("house-carried","bread-roll")==6 and close(needs.consumed_total.kcal,estimate.nutrition.kcal))
 proofs.append({"case":"cancel returns exact canonical prepared lot without credit"})
 req=bridge.start_prepared_meal(table,{"bread-roll":1});assert(req.ok);tick(120)
 var gs:Dictionary=clone(goods.state());var cs:Dictionary=clone(clock.state());var ns:Dictionary=clone(needs.snapshot());var bs:Dictionary=clone(bridge.state());var us:Dictionary=clone(utility)
 var restored_goods:=Goods.new();var restored_clock:=Clock.new();var restored_needs=Needs.new();var restored_bridge=Bridge.new()
 assert(restored_goods.setup(jobs.catalog(),zones(),0) and restored_goods.restore(gs) and restored_clock.restore(cs) and restored_needs.restore(ns,us,float(restored_clock.game_ms)/60000.) and restored_bridge.setup(restored_goods,restored_clock,restored_needs,us))
 var corrupt:Dictionary=bs.duplicate(true);corrupt.meal.items["bread-roll"]=2;assert(not restored_bridge.restore(corrupt));assert(restored_bridge.restore(bs))
 goods=restored_goods;clock=restored_clock;needs=restored_needs;bridge=restored_bridge;utility=us
 done=tick(360);assert(done.meal_events.size()==1 and done.meal_events[0].completed and goods.stock("house-carried","bread-roll")==5 and close(needs.consumed_total.kcal,estimate.nutrition.kcal+roll.nutrition.kcal))
 proofs.append({"case":"midmeal semantic JSON restore, canonical receipt, no double debit","completion":done.meal_events[0]})
 req=bridge.start_prepared_meal(table,{"bread-roll":1});assert(req.ok);tick(30,{"activity":"walk","meal_actor_in_reach":false});assert(bridge.meal.is_empty() and goods.stock("house-carried","bread-roll")==5 and close(needs.consumed_total.kcal,estimate.nutrition.kcal+roll.nutrition.kcal))
 proofs.append({"case":"actual reach lost refunds and shared clock continues"})
 req=bridge.start_prepared_meal(table,{"bread-roll":1});assert(req.ok)
 var stats:Dictionary=goods.stats("house-carried");var fill:int=int((int(stats.capacity_mg)-int(stats.mass_mg))/1000.)
 assert(goods.produce("fixture:fill","house-carried","water-potable",fill,int(clock.game_ms/1000),"QA capacity obstruction").ok)
 assert(not bridge.cancel_meal().ok and not bridge.pending_refund.is_empty() and goods.stock("player-meal-reserve","bread-roll")==1 and not bridge.retry_refund("kitchen-output",false).ok)
 assert(bridge.retry_refund("kitchen-output",true).ok and goods.stock("kitchen-output","bread-roll")==1 and goods.lots["player-meal-reserve"].is_empty() and close(needs.consumed_total.kcal,estimate.nutrition.kcal+roll.nutrition.kcal))
 proofs.append({"case":"refund blocked by capacity retains private food; actual public alternative return"})
 assert(goods.consume("fixture:clear-stock","house-carried","bread-roll",4,"QA remove real rolls for forged test").ok)
 assert(goods.consume("fixture:clear-water","house-carried","water-potable",fill,"QA remove capacity obstruction").ok)
 assert(goods.produce("fixture:forged","house-carried","bread-roll",1,int(clock.game_ms/1000),"recipe:bake-rolls").ok)
 n=goods.transactions.size();assert(not bridge.start_prepared_meal(table,{"bread-roll":1}).ok and goods.transactions.size()==n)
 proofs.append({"case":"forged source label has no committed craft receipt; fail closed"})
 var out:=ProjectSettings.globalize_path("res://../qa/quality/life-sim/prepared-meal");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("prepared-meal.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify({"isolated_logic":true,"production_integrated":false,"cases":proofs,"actual_clock":clock.calendar(),"final_stats":needs.stats()}, "\t"));f.close();print("PREPARED_MEAL_S4_PASS ",proofs.size());quit(0)
