extends RefCounted
class_name FishFeedAuthorityS18
## Canonical feed OFFERING, not intake/growth or nutritional recommendations.
## A52 sample schools remain visual only. No inventory/timer/clock copied.
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const Growth=preload("res://fish_growth_water_s19.gd")
const Clock=preload("res://sim_world_clock_s0.gd")
const PREFIX="fish-offer-s18:"
const BANK="feedbank"
# Distinct game ration classes. Pilot button doses, NOT calibrated feed rates.
const PROFILES={
 "sepat":{"item":"fish-feed-omnivore","g":24},
 "lele":{"item":"fish-feed-carnivore","g":36},
 "gabus":{"item":"fish-feed-carnivore","g":36},
 "gurame":{"item":"fish-feed-omnivore","g":30},
 "nila":{"item":"fish-feed-omnivore","g":30}
}
var ledger:Ledger
var clock:Clock
var growth_cache_key:String=""
var growth_cache:Dictionary={}
func bind(g:Ledger,c:Clock)->bool:
 if g==null or c==null or not g.zones.has(BANK):return false
 for spec in PROFILES.values():
  if not g.catalog.has(spec.item) or g.catalog[spec.item].unit!="g":return false
 ledger=g;clock=c
 if growth_report(true).is_empty():ledger=null;clock=null;return false
 return true
func day()->int:return floori(float(clock.local_unix())/86400.)
func tx_id(species:String,d:int)->String:return PREFIX+species+":"+str(d)
func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func validate_history()->bool:
 if ledger==null or clock==null:return false
 for key in ledger.transactions:
  var tx:=str(key)
  if not tx.begins_with(PREFIX):continue
  var parts:=tx.trim_prefix(PREFIX).split(":")
  if parts.size()!=2 or not PROFILES.has(parts[0]) or not parts[1].is_valid_int():return false
  var d:=int(parts[1])
  if d<floori(float(clock.start_local_unix)/86400.) or d>day() or tx_id(parts[0],d)!=tx:return false
  var profile:Dictionary=PROFILES[parts[0]];var r:Dictionary=ledger.transactions[key]
  if r.get("kind")!="consume" or r.get("cash_before_idr")!=r.get("cash_after_idr"):return false
  var details:Variant=r.get("details")
  if not details is Dictionary or details.get("zone")!=BANK or details.get("item_id")!=profile.item or details.get("qty_base")!=profile.g or details.get("reason")!=reason_for(parts[0],d):return false
  var batches:Variant=details.get("batches")
  if not batches is Array or batches.is_empty():return false
  var total:=0
  for b in batches:
   if not b is Dictionary or b.get("item_id")!=profile.item:return false
   var q:float=float(b.get("qty_base",-1))
   if not is_finite(q) or q<=0. or floor(q)!=q:return false
   total+=int(q)
  if total!=int(profile.g):return false
 return true
func reason_for(species:String,d:int)->String:return "fish feed offered to "+species+" cell day "+str(d)
func offer(species:String)->Dictionary:
 if ledger==null or clock==null or not PROFILES.has(species):return fail("Unknown or unavailable fish cell")
 if clock.paused:return fail("World clock is paused")
 var p:Dictionary=PROFILES[species];var d:=day();var tx:=tx_id(species,d)
 if ledger.transactions.has(tx):return fail("Today's pilot offering already delivered")
 if ledger.stock(BANK,p.item)<int(p.g):return fail("Insufficient species feed in feed bank")
 var result:Dictionary=ledger.consume(tx,BANK,p.item,p.g,reason_for(species,d))
 if result.get("ok",false):growth_cache_key="";growth_cache={}
 return result
func status(species:String)->Dictionary:
 if ledger==null or clock==null or not PROFILES.has(species):return {}
 var p:Dictionary=PROFILES[species]
 return {"feed_item":p.item,"dose_g":p.g,"bank_g":ledger.stock(BANK,p.item),"today_offered":ledger.transactions.has(tx_id(species,day()))}

func growth_report(force:bool=true)->Dictionary:
 # Canonical S18 receipt validation gates projection; reconstruct exactly
 # after Continue rather than persist mutable biomass or create another clock.
 if ledger==null or clock==null:return {}
 var now_day:int=day()
 var initial_day:int=floori(float(clock.start_local_unix)/86400.)
 var key:String="%d:%d:%d"%[initial_day,now_day,ledger.transactions.size()]
 if not force and key==growth_cache_key:return growth_cache.duplicate(true)
 if not validate_history():growth_cache_key="";growth_cache={};return {}
 var offers:Dictionary={}
 for id in PROFILES:offers[id]={}
 for k in ledger.transactions:
  var tx:String=str(k)
  if not tx.begins_with(PREFIX):continue
  var parts:PackedStringArray=tx.trim_prefix(PREFIX).split(":")
  offers[parts[0]][int(parts[1])]=int(ledger.transactions[k].details.qty_base)*1000
 var projected:Dictionary=Growth.new().project(initial_day,now_day,offers)
 if projected.is_empty():growth_cache_key="";growth_cache={};return {}
 growth_cache_key=key;growth_cache=projected
 return projected.duplicate(true)
