extends RefCounted
# Prepared-meal bridge: exactly one S4 canonical goods owner, one S0 clock,
# one physical dining station and one PlayerNeeds instance. No food_g mirror.
# Only trusted station adapter calls start/cancel after actual reach checks.
const Needs=preload("res://player_needs_state.gd")
const Nutrition=preload("res://sim_prepared_nutrition_s4.gd")
const EPS:float=.00001
var goods:SimGoodsLedgerS4
var clock:SimWorldClockS0
var needs:RefCounted
var utility_ledger:Dictionary={}
var reserve_zone:String="player-meal-reserve"
var serial:int=1
var meal:Dictionary={}
var pending_refund:Dictionary={}
var credited:Dictionary={}
func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func setup(g:SimGoodsLedgerS4,c:SimWorldClockS0,n:RefCounted,shared_utility_ledger:Dictionary,zone:String="player-meal-reserve")->bool:
 if g==null or c==null or n==null or not g.zones.has(zone) or not bool(g.zones[zone].get("private_station",false)) or not Needs.ledger_schema_ok(shared_utility_ledger) or not shared_utility_ledger.food_g.is_empty():return false
 if absf(float(c.game_ms)/60000.-float(n.minute))>EPS:return false
 goods=g;clock=c;needs=n;utility_ledger=shared_utility_ledger;reserve_zone=zone;return true
func is_synced()->bool:return goods!=null and clock!=null and needs!=null and absf(float(clock.game_ms)/60000.-float(needs.minute))<=EPS
func status()->Dictionary:
 var s:Dictionary=needs.stats();if not meal.is_empty():
  var action:Dictionary=meal.duplicate(true);action["kind"]="eat";action["duration_game_minutes"]=float(meal.finish_ms-meal.start_ms)/60000.;action["progress"]=clampf(float(clock.game_ms-meal.start_ms)/float(meal.finish_ms-meal.start_ms),0.,1.);s.active_action=action
 s["pending_meal_refund"]=pending_refund.duplicate(true);return s
func request_nonmeal(kind:String,params:Dictionary)->Dictionary:
 if kind=="eat":return fail("eat requires actual S4 prepared meal")
 if not is_synced() or clock.paused or not meal.is_empty() or not pending_refund.is_empty():return fail("another action or unresolved meal refund")
 return needs.request_action(kind,float(clock.game_ms)/60000.,params,utility_ledger)
func comparable(a:Dictionary,b:Dictionary)->bool:
 for k in Nutrition.empty_total():
  if not a.has(k) or not b.has(k) or absf(float(a[k])-float(b[k]))>.00001:return false
 return true
func quantities_equal(a:Dictionary,b:Dictionary)->bool:
 if a.size()!=b.size():return false
 for item in a:
  if not Nutrition.int_ok(a[item]) or not Nutrition.int_ok(b.get(item)) or int(a[item])!=int(b[item]):return false
 return true
func exact_reserved(items:Dictionary)->bool:
 var snapshot:Dictionary=goods.stats(reserve_zone);return quantities_equal(snapshot.get("quantities",{}),items)
func start_prepared_meal(params:Dictionary,items:Dictionary)->Dictionary:
 if not is_synced() or clock.paused:return fail("shared clock not available")
 if not meal.is_empty() or not pending_refund.is_empty() or not needs.action.is_empty() or not goods.lots[reserve_zone].is_empty():return fail("station/action/reservation already active")
 var station_id:String=str(params.get("station_id",""));var station:Variant=utility_ledger.stations.get(station_id,{})
 if not station is Dictionary or station.get("kind","")!="table" or not bool(station.get("usable",false)) or bool(station.get("occupied",false)) or str(station.get("reserved_by",""))!="" or params.get("actor_in_reach",false)!=true:return fail("actual dining table not available in reach")
 var from_zone:String=str(params.get("from_zone","house-carried"));if from_zone!="house-carried":return fail("bring actual prepared food to dining table first")
 var duration:Variant=params.get("duration_game_seconds",480);if not Nutrition.int_ok(duration,180,900):return fail("invalid meal duration")
 var preview:Dictionary=Nutrition.preview_from_zone(goods,from_zone,items);if not preview.ok:return preview
 if float(preview.edible_weight_g)>1500. or float(preview.edible_weight_g)<=0.:return fail("one meal portion outside practical bounds")
 var id:String="meal:"+str(needs.actor_id)+":"+str(serial);if goods.transactions.has(id+":reserve"):return fail("meal transaction ID replay")
 var reserve:Dictionary=goods.reserve_bundle(id+":reserve",from_zone,reserve_zone,items);if not reserve.ok:return reserve
 serial+=1
 # Provenance and quantities revalidated against the exact committed receipt,
 # not a detached preview or a caller-provided nutrient number.
 var actual:Dictionary=Nutrition.nutrition_for_meal_batches(goods,reserve.details.batches,items)
 if not actual.ok or not comparable(actual.get("nutrition",{}),preview.nutrition) or not exact_reserved(items):
  var bad:Dictionary={"id":id,"from_zone":from_zone,"items":items.duplicate(true),"reserve_tx":id+":reserve","reason":"invalid canonical meal receipt"};var refund:Dictionary=goods.release_bundle(id+":invalid-refund",reserve_zone,from_zone,items)
  if not refund.ok:pending_refund=bad
  return fail("canonical meal receipt inconsistent; no food credited")
 station.reserved_by=id;utility_ledger.stations[station_id]=station
 meal={"id":id,"station_id":station_id,"from_zone":from_zone,"items":items.duplicate(true),"start_ms":clock.game_ms,"finish_ms":clock.game_ms+int(duration)*1000,"reserve_tx":id+":reserve","nutrition_preview":actual.nutrition.duplicate(true),"weight_g":actual.edible_weight_g}
 return {"ok":true,"meal":meal.duplicate(true),"actual_reserved_receipt":reserve,"requires_shared_clock_progress":true,"requested_game_seconds":int(duration)}
func release_station()->void:
 if meal.is_empty():return
 var station:Dictionary=utility_ledger.stations.get(meal.station_id,{})
 if station.get("reserved_by","")==meal.id:station.reserved_by="";utility_ledger.stations[meal.station_id]=station
func refund_internal(reason:String)->Dictionary:
 var prev:Dictionary=meal.duplicate(true);var tx:String=prev.id+":refund";var r:Dictionary=goods.release_bundle(tx,reserve_zone,prev.from_zone,prev.items)
 release_station();meal.clear()
 if not r.ok:
  pending_refund={"id":prev.id,"from_zone":prev.from_zone,"items":prev.items,"reserve_tx":prev.reserve_tx,"reason":reason,"last_error":r.reason};return {"ok":false,"reason":"refund storage unavailable; canonical reserved food retained","pending_refund":pending_refund.duplicate(true)}
 return {"ok":true,"canceled":true,"reason":reason,"actual_refund_receipt":r,"meal_id":prev.id}
func cancel_meal()->Dictionary:
 if not is_synced() or meal.is_empty():return fail("no synchronized active prepared meal")
 return refund_internal("player canceled before consumption")
func retry_refund(to_zone:String,actor_reaches_storage:bool)->Dictionary:
 if not is_synced() or pending_refund.is_empty() or not actor_reaches_storage or not goods.zones.has(to_zone) or bool(goods.zones[to_zone].get("private_station",false)):return fail("actual public refund storage not available")
 var tx:String=pending_refund.id+":recover:"+to_zone;var r:Dictionary=goods.release_bundle(tx,reserve_zone,to_zone,pending_refund.items)
 if r.ok:pending_refund.clear()
 return r
func commit_meal()->Dictionary:
 var prev:Dictionary=meal.duplicate(true)
 if not exact_reserved(prev.items):return refund_internal("reserved meal stock inconsistent")
 var before:Dictionary=Nutrition.preview_from_zone(goods,reserve_zone,prev.items)
 if not before.ok or not comparable(before.get("nutrition",{}),prev.nutrition_preview):return refund_internal("prepared nutrient provenance inconsistent")
 var tx:String=prev.id+":consume";if credited.has(tx) or goods.transactions.has(tx):return refund_internal("duplicate meal consumption transaction")
 # Atomic canonical bundle consume. If any component is missing, no part is
 # consumed. The following exact receipt is the only way to credit needs.
 var receipt:Dictionary=goods.consume_bundle(tx,reserve_zone,prev.items,"player ate prepared meal at actual table")
 if not receipt.ok:return refund_internal("actual meal consumption failed")
 var proof:Dictionary=Nutrition.nutrition_for_meal_batches(goods,receipt.details.batches,prev.items);release_station();meal.clear()
 if not proof.ok or not comparable(proof.get("nutrition",{}),before.nutrition):return fail("committed meal nutrient proof inconsistent; no credit")
 var nutrients:Dictionary=proof.nutrition;needs.satiety_kcal=clampf(float(needs.satiety_kcal)+float(nutrients.kcal),0.,Needs.SATIETY_MAX)
 for key in nutrients:needs.consumed_total[key]=float(needs.consumed_total[key])+float(nutrients[key])
 credited[tx]=nutrients.duplicate(true)
 return {"ok":true,"completed":true,"actual_consume_receipt":receipt,"actual_nutrition":nutrients,"actual_craft_proofs":proof.actual_craft_proofs,"meal_id":prev.id}
func segment(receipt:Dictionary,from:int,to:int)->Dictionary:
 var r:Dictionary=receipt.duplicate(true);r.from_ms=from;r.to_ms=to;r.elapsed_game_ms=to-from;return r
func advance_shared_receipt(receipt:Dictionary,ctx:Dictionary)->Dictionary:
 # Every real shared S0 receipt is supplied to the bridge. It may partition
 # needs evolution at meal completion; all subsegments sum exactly to the
 # same authoritative receipt. Other systems get original whole receipt.
 if goods==null or clock==null or needs==null:return fail("bridge not setup")
 for k in ["from_ms","to_ms","elapsed_game_ms"]:
  if not Nutrition.int_ok(receipt.get(k),0,3155760000000):return fail("invalid shared receipt")
 var before:int=int(receipt.from_ms);var after:int=int(receipt.to_ms);if after!=clock.game_ms or after<before or int(receipt.elapsed_game_ms)!=after-before or absf(float(before)/60000.-float(needs.minute))>EPS:return fail("shared receipt out of order or replay")
 if bool(ctx.get("paused",false)) and after>before:return fail("paused world receipt advanced")
 var events:Array=[]
 if meal.is_empty():
  var r:Dictionary=needs.consume_clock_receipt(receipt,ctx,utility_ledger);return {"ok":r.ok,"needs":r,"meal_events":events,"status":status()}
 var station:Dictionary=utility_ledger.stations.get(meal.station_id,{})
 if after>before and (ctx.get("meal_actor_in_reach",false)!=true or not bool(station.get("usable",false)) or station.get("reserved_by","")!=meal.id):
  events.append(refund_internal("actual station/reach lost"));var r:Dictionary=needs.consume_clock_receipt(receipt,ctx,utility_ledger);return {"ok":r.ok,"needs":r,"meal_events":events,"status":status()}
 var finish:int=int(meal.finish_ms);var split:int=mini(after,finish);var r:Dictionary=needs.consume_clock_receipt(segment(receipt,before,split),{"activity":"rest","paused":bool(ctx.get("paused",false))},utility_ledger)
 if not r.ok:return {"ok":false,"needs":r,"meal_events":events,"status":status()}
 if split>=finish:events.append(commit_meal())
 if after>split:r=needs.consume_clock_receipt(segment(receipt,split,after),ctx,utility_ledger)
 return {"ok":r.ok,"needs":r,"meal_events":events,"status":status()}
func state()->Dictionary:
 return {"version":1,"next_serial":serial,"meal":meal.duplicate(true),"pending_refund":pending_refund.duplicate(true),"credited":credited.duplicate(true),"reserve_zone":reserve_zone}
func restore(s:Dictionary)->bool:
 if not is_synced() or not Nutrition.int_ok(s.get("version"),1,1) or not Nutrition.int_ok(s.get("next_serial"),1,1000000000) or s.get("reserve_zone","")!=reserve_zone:return false
 var m:Variant=s.get("meal");var refund:Variant=s.get("pending_refund");var credits:Variant=s.get("credited")
 if not m is Dictionary or not refund is Dictionary or not credits is Dictionary or (not m.is_empty() and not refund.is_empty()):return false
 var total:Dictionary=Nutrition.empty_total()
 for tx in credits:
  var receipt:Variant=goods.transactions.get(tx,{})
  if not receipt is Dictionary or receipt.get("kind","")!="consume_bundle" or not receipt.get("details") is Dictionary or receipt.details.get("zone","")!=reserve_zone:return false
  var p:Dictionary=Nutrition.nutrition_for_meal_batches(goods,receipt.details.get("batches",[]),receipt.details.get("quantities",{}));if not p.ok or not credits[tx] is Dictionary or not comparable(p.nutrition,credits[tx]):return false
  Nutrition.add_scaled(total,p.nutrition)
 if not comparable(total,needs.consumed_total):return false
 if not m.is_empty() or not refund.is_empty():
  var a:Dictionary=m if not m.is_empty() else refund;var id:String=str(a.get("id",""));var expected_prefix:String="meal:"+str(needs.actor_id)+":";if not id.begins_with(expected_prefix):return false
  var suffix:String=id.substr(expected_prefix.length());if not suffix.is_valid_int() or int(suffix)<1 or int(suffix)>=int(s.next_serial) or a.get("reserve_tx","")!=id+":reserve" or not a.get("items") is Dictionary or not exact_reserved(a.items):return false
  var r:Variant=goods.transactions.get(a.reserve_tx,{})
  if not r is Dictionary or r.get("kind","")!="transfer_bundle" or not r.get("details") is Dictionary or r.details.get("to","")!=reserve_zone or r.details.get("from","")!=a.get("from_zone","") or not quantities_equal(r.details.get("quantities",{}),a.items) or goods.transactions.has(id+":consume"):return false
  if not m.is_empty():
   if not Nutrition.int_ok(m.get("start_ms"),0,3155760000000) or not Nutrition.int_ok(m.get("finish_ms"),1,3155760000000) or int(m.start_ms)>clock.game_ms or int(m.finish_ms)<=clock.game_ms or int(m.finish_ms)-int(m.start_ms)<180000 or int(m.finish_ms)-int(m.start_ms)>900000 or not needs.action.is_empty():return false
   var station:Dictionary=utility_ledger.stations.get(str(m.get("station_id","")),{});if station.get("reserved_by","")!=id:return false
   var p:Dictionary=Nutrition.preview_from_zone(goods,reserve_zone,m.items);if not p.ok or not m.get("nutrition_preview") is Dictionary or not comparable(p.nutrition,m.nutrition_preview):return false
 elif not goods.lots[reserve_zone].is_empty():return false
 serial=int(s.next_serial);meal=m.duplicate(true);pending_refund=refund.duplicate(true);credited=credits.duplicate(true);return true
