extends RefCounted
# Pure deterministic ELY Farm needs model. The estate's one shared absolute
# game-minute clock is authoritative; this object never advances real time.
# Gameplay tuning only, not a human clinical/metabolic calculator.
const SCHEMA:int=1
const GAME_MIN_PER_REAL_SEC:float=10./60.
const SATIETY_MAX:float=1400.
const EPS:float=.00001
# USDA SR reference mean nutrients per 100 g edible prepared ingredient.
# ids, exact primary source links and preparation details: PLAYER-NEEDS-CONTRACT.md.
const NUTRIENTS:Dictionary={
 "rice_cooked_g":{"kcal":130.,"protein_g":2.69,"carb_g":28.17,"fat_g":.28},
 "egg_boiled_g":{"kcal":155.,"protein_g":12.58,"carb_g":1.12,"fat_g":10.61},
 "chicken_roasted_g":{"kcal":165.,"protein_g":31.02,"carb_g":0.,"fat_g":3.57},
 "cabbage_edible_g":{"kcal":25.,"protein_g":1.28,"carb_g":5.80,"fat_g":.10},
 "canola_oil_g":{"kcal":884.,"protein_g":0.,"carb_g":0.,"fat_g":100.},
 "sweet_potato_baked_g":{"kcal":90.,"protein_g":2.01,"carb_g":20.71,"fat_g":.15},
 "milk_whole_g":{"kcal":61.,"protein_g":3.15,"carb_g":4.80,"fat_g":3.25}
}
const RECIPES:Dictionary={
 "egg_rice_bowl":{"minutes":8.,"food_g":{"rice_cooked_g":200,"egg_boiled_g":100,"cabbage_edible_g":80,"canola_oil_g":8}},
 "chicken_rice_bowl":{"minutes":10.,"food_g":{"rice_cooked_g":180,"chicken_roasted_g":120,"cabbage_edible_g":100,"canola_oil_g":10}},
 "sweet_potato_breakfast":{"minutes":8.,"food_g":{"sweet_potato_baked_g":220,"egg_boiled_g":100,"milk_whole_g":250}}
}
# Satiety kcal-equivalent decrease and fatigue/cleanliness points per GAME
# hour, short-term stamina points per GAME minute. Deliberately forgiving
# defaults and no death or rigid forced chores. Activity from actual gameplay.
const RATE:Dictionary={
 "idle":[78.,5.5,-1.8,12.],
 "rest":[72.,4.5,-1.4,15.],
 "walk":[125.,6.3,-2.7,2.],
 "run":[300.,9.5,-6.,-11.],
 "farm_light":[155.,7.0,-3.7,-1.8],
 "farm_heavy":[230.,8.8,-5.8,-5.5],
 "eat":[72.,4.5,-1.4,15.],
 "shower":[78.,5.5,0.,12.],
 "sleep":[62.,-12.5,-.7,20.]
}
var actor_id:String="player"
var minute:float=0.
var satiety_kcal:float=1100.
var fatigue:float=5.
var cleanliness:float=95.
var stamina_charge:float=100.
var consumed_total:Dictionary={"kcal":0.,"protein_g":0.,"carb_g":0.,"fat_g":0.}
var action:Dictionary={}
var serial:int=1
func reset_at(clock_minute:float,who:String="player")->bool:
 if not number_in(clock_minute,0.,1e12) or who.is_empty() or ":" in who or not action.is_empty():return false
 actor_id=who;minute=clock_minute;satiety_kcal=1100.;fatigue=5.;cleanliness=95.;stamina_charge=100.;serial=1;consumed_total={"kcal":0.,"protein_g":0.,"carb_g":0.,"fat_g":0.};return true
static func number_in(v:Variant,lo:float,hi:float)->bool:
 return (v is float or v is int) and is_finite(float(v)) and float(v)>=lo and float(v)<=hi
static func integer_in(v:Variant,lo:int,hi:int)->bool:
 return number_in(v,float(lo),float(hi)) and floorf(float(v))==float(v)
static func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
static func recipe_nutrition(id:String)->Dictionary:
 if not RECIPES.has(id):return {}
 var total:Dictionary={"kcal":0.,"protein_g":0.,"carb_g":0.,"fat_g":0.};var ingredients:Dictionary=RECIPES[id].food_g
 for key in ingredients:
  for nutrient in total:total[nutrient]+=float(NUTRIENTS[key][nutrient])*float(ingredients[key])/100.
 return total
func stats()->Dictionary:
 var hunger:float=100.*(1.-satiety_kcal/SATIETY_MAX)
 var cap:float=100.-.23*maxf(0.,fatigue-35.)-.17*maxf(0.,hunger-50.)
 var effective:float=minf(stamina_charge,cap)
 var sprint_factor:float=clampf(.55+.45*effective/100.,.55,1.)
 return {"hunger":hunger,"satiety_kcal_equivalent":satiety_kcal,"fatigue":fatigue,"hygiene":cleanliness,"stamina":effective,"stamina_capacity":cap,"raw_stamina_charge":stamina_charge,"sprint_speed_multiplier":sprint_factor,"walk_speed_multiplier":clampf(1.-.0015*maxf(0.,fatigue-55.)-.001*maxf(0.,hunger-65.),.82,1.),"absolute_game_minute":minute,"active_action":action.duplicate(true),"nutrition_consumed":consumed_total.duplicate(true)}
static func ledger_schema_ok(ledger:Dictionary)->bool:
 for key in ["food_g","water_ml","stations","action_reservations"]:
  if not ledger.get(key) is Dictionary:return false
 for key in ledger.food_g:
  if not integer_in(ledger.food_g[key],0,1000000000000):return false
 for key in ledger.water_ml:
  if not integer_in(ledger.water_ml[key],0,1000000000000):return false
 return true
func request_action(kind:String,now:float,params:Dictionary,ledger:Dictionary)->Dictionary:
 # The spatial interaction adapter must establish actual reach/usable station.
 # No automatic clock jump, no inventory duplication; one atomic ledger.
 if not ledger_schema_ok(ledger):return fail("invalid_shared_ledger")
 if not number_in(now,0.,1e12) or absf(now-minute)>EPS:return fail("clock_not_synced")
 if not action.is_empty():return fail("action_already_running")
 if kind not in ["eat","shower","sleep"]:return fail("unknown_action")
 var station_id:String=str(params.get("station_id",""));var station:Variant=ledger.stations.get(station_id,{})
 if not station is Dictionary or not bool(station.get("usable",false)) or params.get("actor_in_reach",false) != true:return fail("station_not_available_in_reach")
 if str(station.get("reserved_by",""))!="" or bool(station.get("occupied",false)):return fail("station_busy")
 var expected:String="table" if kind=="eat" else ("shower" if kind=="shower" else "bed")
 if station.get("kind","")!=expected:return fail("wrong_station_kind")
 var duration:float=0.;var recipe_id:String="";var food:Dictionary={};var water_source:String="";var water:int=0;var flow:int=0
 if kind=="eat":
  recipe_id=str(params.get("recipe_id",""));if not RECIPES.has(recipe_id):return fail("unknown_recipe")
  food=RECIPES[recipe_id].food_g.duplicate(true);duration=float(RECIPES[recipe_id].minutes)
  for ingredient in food:
   if float(ledger.food_g.get(ingredient,0.))+EPS<float(food[ingredient]):return fail("ingredient_missing:"+ingredient)
 elif kind=="shower":
  var requested:Variant=params.get("duration_game_minutes",6.);if not integer_in(requested,3,12):return fail("invalid_shower_duration")
  duration=float(requested);var f:Variant=station.get("flow_ml_per_min",7000);if not integer_in(f,3000,15000):return fail("invalid_station_flow")
  flow=int(f);water_source=str(station.get("water_source",""));water=roundi(duration*flow)
  if water_source.is_empty() or not ledger.water_ml.has(water_source) or float(ledger.water_ml[water_source])+EPS<water:return fail("not_enough_water")
 else:
  var requested:Variant=params.get("duration_game_minutes",480.);if not integer_in(requested,30,720):return fail("invalid_sleep_duration")
  duration=float(requested)
 var id:String=actor_id+":"+str(serial)
 if ledger.action_reservations.has(id):return fail("reservation_id_conflict")
 # Reserve all inputs atomically now. Eating is credited only at completion;
 # canceled unconsumed ingredients or unused water are refunded exactly once.
 for ingredient in food:ledger.food_g[ingredient]=maxi(0,int(ledger.food_g[ingredient])-int(food[ingredient]))
 if water>0.:ledger.water_ml[water_source]=maxi(0,int(ledger.water_ml[water_source])-water)
 ledger.action_reservations[id]={"actor_id":actor_id,"kind":kind,"station_id":station_id,"recipe_id":recipe_id,"food_g":food,"water_source":water_source,"water_ml":water,"flow_ml_per_min":flow,"duration":duration}
 station.reserved_by=id;ledger.stations[station_id]=station
 action={"id":id,"kind":kind,"station_id":station_id,"start":minute,"end":minute+duration,"recipe_id":recipe_id,"water_used_ml":0};serial+=1
 return {"ok":true,"action_id":id,"duration_game_minutes":duration,"end_absolute_game_minute":minute+duration,"reserved_food_g":food.duplicate(true),"reserved_water_ml":water,"reserved_water_l":float(water)/1000.,"requested_shared_game_seconds":duration*60.,"nutrition_when_completed":recipe_nutrition(recipe_id),"requires_shared_clock_advance":true}
func receipt_valid(a:Dictionary,ledger:Dictionary,now:float,who:String)->bool:
 if a.is_empty():return true
 for key in ["id","kind","station_id","recipe_id"]:
  if not a.get(key) is String:return false
 if a.kind not in ["eat","shower","sleep"] or not str(a.id).begins_with(who+":"):return false
 if not number_in(a.get("start"),0.,1e12) or not number_in(a.get("end"),0.,1e12) or float(a.end)<=float(a.start) or float(a.start)>now+EPS or float(a.end)<=now+EPS:return false
 var r:Variant=ledger.action_reservations.get(a.id,{})
 if not r is Dictionary or r.get("actor_id")!=who or r.get("kind")!=a.kind or r.get("station_id")!=a.station_id or r.get("recipe_id")!=a.recipe_id:return false
 var station:Variant=ledger.stations.get(a.station_id,{})
 if not station is Dictionary or station.get("reserved_by","")!=a.id or station.get("kind","")!=("table" if a.kind=="eat" else ("shower" if a.kind=="shower" else "bed")):return false
 var duration:float=float(a.end)-float(a.start)
 if not number_in(r.get("duration"),.1,720.) or absf(float(r.duration)-duration)>EPS:return false
 if not r.get("food_g") is Dictionary or not integer_in(r.get("water_ml"),0,1000000) or not integer_in(a.get("water_used_ml"),0,int(r.water_ml)):return false
 if a.kind=="eat":
  if not RECIPES.has(a.recipe_id) or absf(duration-float(RECIPES[a.recipe_id].minutes))>EPS or r.food_g.size()!=RECIPES[a.recipe_id].food_g.size() or float(r.water_ml)>EPS:return false
  for item in RECIPES[a.recipe_id].food_g:
   if not integer_in(r.food_g.get(item),0,1000000) or absf(float(r.food_g[item])-float(RECIPES[a.recipe_id].food_g[item]))>EPS:return false
 elif a.kind=="shower":
  if not r.food_g.is_empty() or not number_in(duration,3.,12.) or not integer_in(r.get("flow_ml_per_min"),3000,15000) or not ledger.water_ml.has(str(r.get("water_source",""))):return false
  if int(r.water_ml)!=roundi(float(r.flow_ml_per_min)*duration) or absf(float(a.water_used_ml)-float(roundi((now-float(a.start))*float(r.flow_ml_per_min))))>1.:return false
 else:
  if not number_in(duration,30.,720.) or not r.food_g.is_empty() or float(r.water_ml)>EPS:return false
 return true
func apply_rate(dt:float,activity:String)->void:
 var r:Array=RATE[activity];var hours:float=dt/60.
 satiety_kcal=clampf(satiety_kcal-float(r[0])*hours,0.,SATIETY_MAX)
 fatigue=clampf(fatigue+float(r[1])*hours,0.,100.)
 cleanliness=clampf(cleanliness+float(r[2])*hours,0.,100.)
 stamina_charge=clampf(stamina_charge+float(r[3])*dt,0.,100.)
func release_reservation(ledger:Dictionary,refund:bool)->void:
 var id:String=action.id;var r:Dictionary=ledger.action_reservations[id]
 if refund:
  for item in r.food_g:ledger.food_g[item]=int(ledger.food_g.get(item,0))+int(r.food_g[item])
  if float(r.water_ml)>0.:ledger.water_ml[r.water_source]=int(ledger.water_ml[r.water_source])+maxi(0,int(r.water_ml)-int(action.water_used_ml))
 var station:Dictionary=ledger.stations[action.station_id];station.reserved_by="";ledger.stations[action.station_id]=station;ledger.action_reservations.erase(id)
func finish_action(ledger:Dictionary)->Dictionary:
 var done:Dictionary=action.duplicate(true)
 if action.kind=="eat":
  var nutrients:Dictionary=recipe_nutrition(action.recipe_id);satiety_kcal=clampf(satiety_kcal+float(nutrients.kcal),0.,SATIETY_MAX)
  for key in consumed_total:consumed_total[key]+=float(nutrients[key])
  done["nutrition_consumed"]=nutrients
 release_reservation(ledger,false);action.clear();done["completed"]=true;return done
func advance_to(now:float,ctx:Dictionary,ledger:Dictionary)->Dictionary:
 if not ledger_schema_ok(ledger):return fail("invalid_shared_ledger")
 if not number_in(now,0.,1e12) or now<minute-EPS:return fail("clock_moved_backward")
 var activity:String=str(ctx.get("activity","idle"));if activity not in ["idle","rest","walk","run","farm_light","farm_heavy"]:return fail("invalid_activity")
 if bool(ctx.get("paused",false)) and now>minute+EPS:return fail("shared_clock_advanced_while_paused")
 if not receipt_valid(action,ledger,minute,actor_id):return fail("inconsistent_action_reservation")
 var completed:Array=[];var start_minute:float=minute
 if not action.is_empty() and not bool(ledger.stations[action.station_id].get("usable",false)):
  var canceled:Dictionary=action.duplicate(true);release_reservation(ledger,true);action.clear();canceled["completed"]=false;canceled["reason"]="station_unavailable";completed.append(canceled)
 while now-minute>EPS:
  if action.is_empty():apply_rate(now-minute,activity);minute=now;break
  var stop:float=minf(now,float(action.end));var dt:float=maxf(0.,stop-minute)
  apply_rate(dt,action.kind)
  if action.kind=="shower":
   var r:Dictionary=ledger.action_reservations[action.id];var used:int=mini(int(r.water_ml),roundi((stop-float(action.start))*float(r.flow_ml_per_min)));var clean_delta:float=float(used-int(action.water_used_ml))/float(r.flow_ml_per_min)*14.;cleanliness=clampf(cleanliness+clean_delta,0.,100.);action.water_used_ml=used
  minute=stop
  if minute+EPS>=float(action.end):completed.append(finish_action(ledger))
 if absf(now-minute)<=EPS:minute=maxf(now,minute)
 return {"ok":true,"elapsed_game_minutes":minute-start_minute,"completed_actions":completed,"stats":stats()}
func consume_clock_receipt(receipt:Dictionary,ctx:Dictionary,ledger:Dictionary)->Dictionary:
 # Only the shared S0 clock produces receipts; reject replay or discontinuity.
 for key in ["from_ms","to_ms","elapsed_game_ms"]:
  if not integer_in(receipt.get(key),0,3155760000000):return fail("invalid_shared_clock_receipt")
 var before:int=int(receipt.from_ms);var after:int=int(receipt.to_ms)
 if after<before or int(receipt.elapsed_game_ms)!=after-before or absf(float(before)/60000.-minute)>EPS:return fail("receipt_not_contiguous")
 return advance_to(float(after)/60000.,ctx,ledger)
func cancel_action(now:float,ledger:Dictionary)->Dictionary:
 if action.is_empty():return fail("no_action")
 var id:String=action.id;var r:=advance_to(now,{"activity":"idle"},ledger);if not r.ok:return r
 if action.is_empty():return {"ok":true,"already_completed":true,"action_id":id}
 var done:=action.duplicate(true);release_reservation(ledger,true);action.clear();return {"ok":true,"canceled":true,"action":done}
func snapshot()->Dictionary:
 return {"version":SCHEMA,"actor_id":actor_id,"absolute_game_minute":minute,"satiety_kcal_equivalent":satiety_kcal,"fatigue":fatigue,"hygiene":cleanliness,"stamina_charge":stamina_charge,"nutrition_consumed":consumed_total.duplicate(true),"active_action":action.duplicate(true),"next_action_serial":serial}
func restore(data:Dictionary,ledger:Dictionary,expected_clock_minute:float)->bool:
 # Atomic validation: canonical clock and external reserved ledger must be
 # restored as one save transaction. Never deduct restore resources twice.
 if not ledger_schema_ok(ledger) or not number_in(data.get("version"),float(SCHEMA),float(SCHEMA)) or not data.get("actor_id") is String or str(data.actor_id).is_empty() or ":" in str(data.actor_id):return false
 if not number_in(expected_clock_minute,0.,1e12) or not number_in(data.get("absolute_game_minute"),0.,1e12) or absf(float(data.absolute_game_minute)-expected_clock_minute)>EPS:return false
 if not number_in(data.get("satiety_kcal_equivalent"),0.,SATIETY_MAX) or not number_in(data.get("fatigue"),0.,100.) or not number_in(data.get("hygiene"),0.,100.) or not number_in(data.get("stamina_charge"),0.,100.):return false
 if not data.get("nutrition_consumed") is Dictionary or not data.get("active_action") is Dictionary or not number_in(data.get("next_action_serial"),1.,1e9):return false
 if absf(float(data.next_action_serial)-floorf(float(data.next_action_serial)))>EPS:return false
 for key in consumed_total:
  if not number_in(data.nutrition_consumed.get(key),0.,1e12):return false
 if not receipt_valid(data.active_action,ledger,float(data.absolute_game_minute),str(data.actor_id)):return false
 if not data.active_action.is_empty():
  var suffix:String=data.active_action.id.get_slice(":",1);if not suffix.is_valid_int() or int(suffix)<1 or int(suffix)>=int(data.next_action_serial):return false
 for id in ledger.action_reservations:
  var rec:Variant=ledger.action_reservations[id]
  if rec is Dictionary and rec.get("actor_id","")==data.actor_id and id!=data.active_action.get("id",""):return false
 actor_id=data.actor_id;minute=float(data.absolute_game_minute);satiety_kcal=float(data.satiety_kcal_equivalent);fatigue=float(data.fatigue);cleanliness=float(data.hygiene);stamina_charge=float(data.stamina_charge);consumed_total=data.nutrition_consumed.duplicate(true);action=data.active_action.duplicate(true);serial=int(data.next_action_serial);return true
