extends RefCounted
class_name SimLivestockS5
## Independent shared-ledger livestock reference. No new economy, no legacy
## phantom feed, no actual veterinary ration claim, no output without lifecycle.
const Schema=preload("res://sim_livestock_schema_s5.gd")
const LAY_CREDIT_SCALE:int=1000000
var goods
var clock
var animals:Dictionary={}
var last_game_ms:int=-1
var day_hours:int=0
var processed_hours:int=0
var consumed_wet_g:Dictionary={}
var consumed_dry_g:Dictionary={}
var consumed_water_ml:Dictionary={}
var completed_days:int=0
var expired_eggs:int=0
var expired_milk_ml:int=0
var collections:Dictionary={}
func setup(shared_goods,shared_clock)->bool:
 goods=shared_goods;clock=shared_clock
 if goods==null or clock==null:return false
 if not goods.zones.has(Schema.WATER_ZONE) or not goods.zones.has(Schema.OUTPUT_ZONE):return false
 for species in Schema.PROFILES:
  var p:Dictionary=Schema.PROFILES[species]
  if not goods.zones.has(Schema.trough(species)) or not goods.catalog.has(p.ration):return false
  if Schema.EGG_PROFILES.has(species) and not goods.catalog.has(Schema.egg_item(species)):return false
  consumed_wet_g[species]=0;consumed_dry_g[species]=0;consumed_water_ml[species]=0
  for i in range(int(p.count)):
   var id:String="%s-%03d"%[species,i+1]
   animals[id]={"species":species,"sex":"unknown","age_days":-1,"productive":false,"days_in_milk":-1,"healthy":1000,"hunger":0,"thirst":0,"fed_dm_g":0,"drunk_ml":0,"day_dm":0,"day_water":0,"day_dm_goal":0,"day_water_goal":0,"lay_credit":0.0,"egg_pending":0,"milk_pending_ml":0}
 last_game_ms=clock.game_ms;return animals.size()==206
func configure_lifecycle(id:String,sex:String,age_days:int,productive:bool,days_in_milk:int=-1)->bool:
 if not animals.has(id) or not sex in ["female","male","unknown"] or age_days<0:return false
 var a:Dictionary=animals[id]
 if productive:
  if sex!="female":return false
  if a.species=="cow":
   if age_days<730 or days_in_milk<1 or days_in_milk>305:return false
  elif Schema.EGG_PROFILES.has(a.species):
   if age_days<int(Schema.EGG_PROFILES[a.species].maturity_days):return false
  else:return false # unverified species/production classes deliberately absent
 a.sex=sex;a.age_days=age_days;a.productive=productive;a.days_in_milk=days_in_milk if a.species=="cow" and productive else -1
 return true
func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func ordered_lots(zone:String,item:String)->Array:
 var out:Array=[]
 for b in goods.lots.get(zone,[]):
  if b.item_id==item:out.append(b)
 out.sort_custom(func(a,b):return int(a.created_game_s)<int(b.created_game_s) or (int(a.created_game_s)==int(b.created_game_s) and str(a.lot_id)<str(b.lot_id)))
 return out
func valid_ration_fifo(zone:String,item:String,qty:int)->bool:
 var remain:int=qty
 for lot in ordered_lots(zone,item):
  if remain<=0:break
  if not lot.has("dry_g") or int(lot.dry_g)<=0 or int(lot.dry_g)>int(lot.qty_base):return false
  remain-=mini(remain,int(lot.qty_base))
 return remain==0
func deliver_feed(tx:String,species:String,wet_g:int)->Dictionary:
 # Caller validates physical species feeder reach and actual transport load.
 if not Schema.PROFILES.has(species) or wet_g<=0:return fail("invalid feed delivery")
 var item:String=Schema.PROFILES[species].ration
 if not valid_ration_fifo("feedbank",item,wet_g):return fail("verified ration dry mass unavailable")
 return goods.reserve_bundle(tx,"feedbank",Schema.trough(species),{item:wet_g})
func deliver_water(tx:String,species:String,ml:int)->Dictionary:
 # Water source charge must originate from authorized actual utility supply,
 # not this method. No 500 L free starter or rainwater potable assumption.
 if not Schema.PROFILES.has(species) or ml<=0:return fail("invalid water delivery")
 return goods.reserve_bundle(tx,Schema.WATER_ZONE,Schema.trough(species),{Schema.WATER_ITEM:ml})
func deliver_carried_feed(tx:String,species:String,wet_g:int)->Dictionary:
 if not Schema.PROFILES.has(species) or wet_g<=0:return fail("invalid carried feed delivery")
 var item:String=Schema.PROFILES[species].ration
 if not valid_ration_fifo("house-carried",item,wet_g):return fail("carried verified ration dry mass unavailable")
 return goods.reserve_bundle(tx,"house-carried",Schema.trough(species),{item:wet_g})
func deliver_carried_water(tx:String,species:String,ml:int)->Dictionary:
 if not Schema.PROFILES.has(species) or ml<=0:return fail("invalid carried water delivery")
 return goods.reserve_bundle(tx,"house-carried",Schema.trough(species),{Schema.WATER_ITEM:ml})
func collect_bounded(tx:String,animal_ids:Array,kind:String,destination:String,max_qty:int)->Dictionary:
 # Actual collection adapter supplies capacity and validated identity/reach.
 if tx.is_empty() or collections.has(tx) or Schema.species_for_product(kind).is_empty() or not destination in ["house-carried",Schema.OUTPUT_ZONE] or max_qty<=0:return fail("invalid collection request")
 var prop:String="milk_pending_ml" if kind=="milk-raw" else "egg_pending"
 var seen:Dictionary={};var allocations:Dictionary={};var qty:int=0
 for id in animal_ids:
  if not animals.has(id) or seen.has(id):return fail("invalid animal identity")
  seen[id]=true
  var a:Dictionary=animals[id]
  if a.species!=Schema.species_for_product(kind):return fail("wrong animal product")
  var take:int=mini(int(a[prop]),maxi(0,max_qty-qty))
  if take>0:allocations[id]=take;qty+=take
 if qty<=0:return fail("no actual product available")
 var r:Dictionary=goods.produce_bundle(tx,destination,[{"item_id":kind,"qty_base":qty,"tradable":kind!="milk-raw"}],clock.local_unix(),"physical livestock collected")
 if not r.ok:return r
 for id in allocations:animals[id][prop]=int(animals[id][prop])-int(allocations[id])
 var result:Dictionary={"ok":true,"event_id":tx,"item_id":kind,"quantity":qty,"animal_ids":allocations.keys(),"allocations":allocations,"ledger_receipt":r}
 collections[tx]=result.duplicate(true);return result
func wet_for_dry(zone:String,item:String,desired:int)->int:
 var qty:int=0;var remain:int=desired
 for lot in ordered_lots(zone,item):
  if remain<=0:break
  if not lot.has("dry_g") or int(lot.dry_g)<=0 or int(lot.dry_g)>int(lot.qty_base):break
  var d:int=int(lot.dry_g);var w:int=int(lot.qty_base)
  if d<=remain:qty+=w;remain-=d
  else:qty+=mini(w,ceili(float(remain)*float(w)/float(d)));remain=0
 return qty
func hourly_target(daily:int,h:int)->int:return floori(float(daily)*(h+1)/24.)-floori(float(daily)*h/24.)
func process_receipt(r:Dictionary,hour_weather:Dictionary)->Dictionary:
 if int(r.get("to_ms",-1))==last_game_ms:return {"ok":true,"duplicate":true,"hours":0}
 if int(r.get("from_ms",-1))!=last_game_ms or int(r.get("to_ms",-1))!=clock.game_ms:return fail("noncontiguous clock receipt")
 var start:int=floori(float(r.from_local_unix)/3600.);var finish:int=floori(float(r.to_local_unix)/3600.)
 if finish<start:return fail("clock backwards")
 # Validate all weather first, no partial mutations on missing cache.
 for hour in range(start+1,finish+1):
  if not hour_weather.has(hour) or not is_finite(float(hour_weather[hour].get("temp_c",NAN))):return fail("missing hourly climate")
 if finish==start:
  last_game_ms=int(r.to_ms);return {"ok":true,"hours":0,"updates":[]}
 var before_state:Dictionary=state();var before_goods:Dictionary=goods.state()
 var rows:Array=[]
 for hour in range(start+1,finish+1):
  var row:Dictionary=step_hour(hour,float(hour_weather[hour].temp_c))
  if not row.ok:
   assert(goods.restore(before_goods));apply_snapshot(before_state);return row
  rows.append(row)
 last_game_ms=int(r.to_ms);return {"ok":true,"hours":rows.size(),"updates":rows}
func step_hour(end_hour:int,temp:float)->Dictionary:
 # Use completed local hour ending now. Distinct hour indexes don't use
 # wall clock. Each true boundary processed once, including explicit sleep.
 var h:int=posmod(end_hour-1,24)
 var row:Dictionary={"ok":true,"hour":end_hour,"species":{}}
 for sp in Schema.PROFILES:
  var p:Dictionary=Schema.PROFILES[sp];var ids:Array=[]
  for id in animals:
   if animals[id].species==sp:ids.append(id)
  var goals:Dictionary={};var dm_total:int=0;var water_total:int=0
  var heat:float=clampf((temp-float(p.heat_c))/8.,0.,1.)
  for id in ids:
   var a:Dictionary=animals[id]
   var dm_day:int=int(p.dm_day_g) if a.productive or sp!="cow" else int(p.nonproductive_dm_day_g)
   var water_day:int=roundi(float(p.water_day_ml)*(1.0+heat*.5))
   var d:int=hourly_target(dm_day,h);var w:int=hourly_target(water_day,h)
   goals[id]=[d,w];dm_total+=d;water_total+=w
  var zone:String=Schema.trough(sp);var ration:String=p.ration
  var wet:int=wet_for_dry(zone,ration,dm_total);var water:int=mini(water_total,goods.stock(zone,Schema.WATER_ITEM))
  var needs:Dictionary={}
  if wet>0:needs[ration]=wet
  if water>0:needs[Schema.WATER_ITEM]=water
  var dry:int=0
  if not needs.is_empty():
   var r:Dictionary=goods.consume_bundle("livestock:"+str(end_hour)+":"+sp,zone,needs,"actual livestock intake")
   if not r.ok:return fail("ledger consumption rejected: "+str(r.get("reason","unknown")))
   for batch in r.details.batches:
    if batch.item_id==ration:dry+=int(batch.get("dry_g",0))
  consumed_wet_g[sp]=int(consumed_wet_g[sp])+wet
  consumed_dry_g[sp]=int(consumed_dry_g[sp])+dry
  consumed_water_ml[sp]=int(consumed_water_ml[sp])+water
  var remain_dm:int=dry;var remain_water:int=water
  var offset:int=posmod(end_hour,ids.size())
  for n in range(ids.size()):
   var id:String=ids[(n+offset)%ids.size()];var a:Dictionary=animals[id]
   var d:int=int(goals[id][0]);var w:int=int(goals[id][1])
   var fed:int=mini(remain_dm,d);var drink:int=mini(remain_water,w)
   remain_dm-=fed;remain_water-=drink
   # Integer rounding surplus from last wet gram is booked to actual intake.
   if n==ids.size()-1:fed+=remain_dm;remain_dm=0;drink+=remain_water;remain_water=0
   a.fed_dm_g=int(a.fed_dm_g)+fed;a.drunk_ml=int(a.drunk_ml)+drink
   a.day_dm=int(a.day_dm)+fed;a.day_water=int(a.day_water)+drink
   a.day_dm_goal=int(a.day_dm_goal)+d;a.day_water_goal=int(a.day_water_goal)+w
   var feed_ratio:float=clampf(float(fed)/maxf(1.,float(d)),0.,1.)
   var water_ratio:float=clampf(float(drink)/maxf(1.,float(w)),0.,1.)
   a.hunger=clampi(int(a.hunger)+roundi(55.*(1.-feed_ratio))-roundi(20.*feed_ratio),0,1000)
   a.thirst=clampi(int(a.thirst)+roundi(80.*(1.-water_ratio))-roundi(25.*water_ratio),0,1000)
   if int(a.hunger)>650 or int(a.thirst)>650:a.healthy=clampi(int(a.healthy)-12,0,1000)
   elif int(a.hunger)<100 and int(a.thirst)<100:a.healthy=clampi(int(a.healthy)+3,0,1000)
  row.species[sp]={"wet_g":wet,"dry_g":dry,"water_ml":water,"dm_goal_g":dm_total,"water_goal_ml":water_total}
 processed_hours+=1;day_hours+=1
 if h==23:finish_day()
 return row
func finish_day()->void:
 for a in animals.values():
  var p:Dictionary=Schema.PROFILES[a.species]
  # Expiry is a conservative game boundary, not milk/egg shelf-life advice.
  expired_eggs+=int(a.egg_pending);expired_milk_ml+=int(a.milk_pending_ml);a.egg_pending=0;a.milk_pending_ml=0
  if day_hours==24:
   var ratio_dm:float=float(a.day_dm)/maxf(1.,float(a.day_dm_goal))
   var ratio_water:float=float(a.day_water)/maxf(1.,float(a.day_water_goal))
   var fit:float=clampf(minf(ratio_dm,ratio_water)*float(a.healthy)/1000.,0.,1.)
   if bool(a.productive) and a.sex=="female" and int(a.healthy)>=800 and ratio_dm>=.85 and ratio_water>=.90 and int(a.hunger)<250 and int(a.thirst)<250:
    if a.species=="cow" and int(a.days_in_milk)>0 and int(a.days_in_milk)<=305:
     # Illustrative milk potential; actual biological efficiency/lactation
     # curve, genetics, mastitis, hygiene/milking cadence not yet simulated.
     a.milk_pending_ml=roundi(float(p.milk_potential_ml)*fit)
    elif Schema.EGG_PROFILES.has(a.species) and int(a.age_days)>=int(Schema.EGG_PROFILES[a.species].maturity_days):
     # Exactly one pending egg maximum per eligible hen/waterfowl/turkey day.
     # Shared feed/water/health thresholds and existing expiry semantics apply.
     # Credit is illustrative deterministic game tuning, not season/laying biology.
     # Fixed-point microcredit prevents save/JSON/replay drift at laying boundaries.
     # Existing lay_credit field remains compatible with previous saves.
     var credit:int=roundi(float(a.lay_credit)*float(LAY_CREDIT_SCALE))+roundi(float(Schema.EGG_PROFILES[a.species].lay_credit_per_day)*fit*float(LAY_CREDIT_SCALE))
     if credit>=LAY_CREDIT_SCALE:a.egg_pending=1;credit-=LAY_CREDIT_SCALE
     a.lay_credit=float(credit)/float(LAY_CREDIT_SCALE)
   if int(a.age_days)>=0:a.age_days=int(a.age_days)+1
   if a.species=="cow" and bool(a.productive):
    a.days_in_milk=int(a.days_in_milk)+1
    if int(a.days_in_milk)>305:a.productive=false
  for key in ["day_dm","day_water","day_dm_goal","day_water_goal"]:a[key]=0
 if day_hours==24:completed_days+=1
 day_hours=0
func collect(tx:String,animal_ids:Array,kind:String)->Dictionary:
 # Trusted physical collection interaction validates nest/milking, hygiene,
 # equipment and reach upstream. No UI 'produce' entry point.
 if tx.is_empty() or collections.has(tx) or Schema.species_for_product(kind).is_empty() or animal_ids.is_empty():return fail("invalid or duplicate collection")
 var prop:String="milk_pending_ml" if kind=="milk-raw" else "egg_pending"
 var seen:Dictionary={};var ids:Array=[];var qty:int=0
 for id in animal_ids:
  if not animals.has(id) or seen.has(id):return fail("invalid animal identity")
  seen[id]=true
  var a:Dictionary=animals[id]
  if a.species!=Schema.species_for_product(kind):return fail("wrong animal product")
  if int(a[prop])>0:qty+=int(a[prop]);ids.append(id)
 if qty<=0:return fail("no actual product available")
 var r:Dictionary=goods.produce_bundle(tx,Schema.OUTPUT_ZONE,[{"item_id":kind,"qty_base":qty,"tradable":kind!="milk-raw"}],clock.local_unix(),"livestock collected")
 if not r.ok:return r
 for id in ids:animals[id][prop]=0
 var result:Dictionary={"ok":true,"event_id":tx,"item_id":kind,"quantity":qty,"animal_ids":ids,"ledger_receipt":r}
 collections[tx]=result.duplicate(true);return result
func state()->Dictionary:
 return {"version":1,"last_game_ms":last_game_ms,"day_hours":day_hours,"processed_hours":processed_hours,"animals":animals.duplicate(true),"consumed_wet_g":consumed_wet_g.duplicate(),"consumed_dry_g":consumed_dry_g.duplicate(),"consumed_water_ml":consumed_water_ml.duplicate(),"completed_days":completed_days,"expired_eggs":expired_eggs,"expired_milk_ml":expired_milk_ml,"collections":collections.duplicate(true)}
func restore(s:Dictionary)->bool:
 if int(s.get("version",0))!=1 or int(s.get("last_game_ms",-1))!=clock.game_ms or not s.get("animals") is Dictionary or s.animals.size()!=206:return false
 for id in animals:
  if not s.animals.has(id) or s.animals[id].species!=animals[id].species:return false
  var credit:float=float(s.animals[id].get("lay_credit",-1))
  if not is_finite(credit) or credit<0. or credit>=1.0:return false
  var eggs:float=float(s.animals[id].get("egg_pending",-1))
  if not is_finite(eggs) or floor(eggs)!=eggs or eggs<0. or eggs>1.:return false
  if eggs>0. and not Schema.EGG_PROFILES.has(animals[id].species):return false
  for k in ["fed_dm_g","drunk_ml","day_dm","day_water","day_dm_goal","day_water_goal","egg_pending","milk_pending_ml"]:
   if float(s.animals[id].get(k,-1))<0 or not is_finite(float(s.animals[id].get(k,-1))):return false
 for k in ["consumed_wet_g","consumed_dry_g","consumed_water_ml","collections"]:
  if not s.get(k) is Dictionary:return false
 if int(s.day_hours)<0 or int(s.day_hours)>23 or int(s.processed_hours)<0:return false
 apply_snapshot(s);return true
func apply_snapshot(s:Dictionary)->void:
 animals=s.animals.duplicate(true);last_game_ms=int(s.last_game_ms);day_hours=int(s.day_hours);processed_hours=int(s.processed_hours)
 consumed_wet_g=s.consumed_wet_g.duplicate();consumed_dry_g=s.consumed_dry_g.duplicate();consumed_water_ml=s.consumed_water_ml.duplicate();completed_days=int(s.completed_days);expired_eggs=int(s.expired_eggs);expired_milk_ml=int(s.expired_milk_ml);collections=s.collections.duplicate(true)
