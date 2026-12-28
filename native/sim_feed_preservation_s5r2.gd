extends RefCounted
class_name SimFeedPreservationS5R2
## Provisional game ingredient preservation using existing model storage
## capacities. Does NOT generate complete animal ration or guarantee nutrition.
## Storage is private to physical processing; no public merchant magic fill.
const FORM:Dictionary={
 "paddy-dry":{"sources":["rice_grain"],"density":400.,"dm_fraction":.86,"loss":.02,"days":2.,"wh_per_kg":60.},
 "maize-dry":{"sources":["maize_grain"],"density":650.,"dm_fraction":.85,"loss":.02,"days":2.,"wh_per_kg":60.},
 "forage-hay":{"sources":["maize_stover","rice_straw","odot_fresh","indigofera_fresh"],"density":100.,"dm_fraction":.80,"loss":.05,"days":3.,"wh_per_kg":10.},
 "forage-silage":{"sources":["maize_stover","odot_fresh"],"density":571.428571,"dm_fraction":.35,"loss":.08,"days":21.,"wh_per_kg":15.}
}
const PROCESS_ZONE:String="feed-process-reservation"
var goods
var clock
var utility
var jobs:Dictionary={}
var receipts:Dictionary={}
static func storage_zone(form:String,n:int=1)->String:
 match form:
  "paddy-dry":return "grain-rice-"+str(n)
  "maize-dry":return "grain-maize-"+str(n)
  "forage-hay":return "dry-bale-bank"
  "forage-silage":return "silage-"+str(n)
 return ""
static func zone_count(form:String)->int:
 return 3 if form in ["paddy-dry","maize-dry"] else 9 if form=="forage-silage" else 1
static func volume_m3(form:String)->float:
 return 23.3982011661 if form in ["paddy-dry","maize-dry"] else 232.172 if form=="forage-hay" else 10.65086
static func extend_catalog(base:Dictionary)->Dictionary:
 var out:=base.duplicate(true)
 for form in FORM:
  var p:Dictionary=FORM[form]
  for raw in p.sources:
   if not base.has(raw):continue
   var id:String=form+":"+raw
   out[id]={"label":str(form).replace("-"," ").capitalize()+" / "+str(raw).replace("_"," "),"category":"Preserved feed ingredient","unit":"g","mass_mg":1000,"volume_ul":ceili(1000000./float(p.density)),"price_basis":1000,"buy_idr":0,"sell_idr":0,"buy_allowed":false,"sale_allowed":false}
 return out
static func extend_zones(base:Dictionary)->Dictionary:
 var out:=base.duplicate(true)
 # NOT an additional 90t building. Small provisional receiving/working
 # buffer only; bulk stock exclusively in actual existing grain/hay/silos.
 out["feedbank"]={"label":"Feed receiving / day processing buffer","capacity_mg":1000000000,"capacity_ul":5000000000}
 out[PROCESS_ZONE]={"label":"Reserved feed processing batch","capacity_mg":200000000,"capacity_ul":1000000000,"private_station":true}
 for form in FORM:
  for n in range(1,zone_count(form)+1):
   var id:String=storage_zone(form,n);var v:float=volume_m3(form)
   out[id]={"label":id.replace("-"," ").capitalize(),"capacity_mg":floori(v*float(FORM[form].density)*1000000.),"capacity_ul":floori(v*1000000000.),"private_station":true}
 return out
func setup(ledger,shared_clock,shared_utility)->bool:
 if ledger==null or shared_clock==null or shared_utility==null or shared_utility.goods!=ledger or shared_utility.climate.clock!=shared_clock or not ledger.zones.has(PROCESS_ZONE):return false
 goods=ledger;clock=shared_clock;utility=shared_utility;return true
func fail(msg:String)->Dictionary:return {"ok":false,"reason":msg}
func begin(tx:String,form:String,item:String,qty:int,destination:String,quality_verified:bool)->Dictionary:
 # Operator/machine adapter owns validated reach, source inspection and
 # provisional game quality gate. No unsupported automatic lab assurance.
 if tx.is_empty() or jobs.has(tx) or receipts.has(tx) or not jobs.is_empty() or not FORM.has(form) or qty<=0 or qty>200000 or not quality_verified:return fail("invalid batch, busy machine or quality not verified")
 var p:Dictionary=FORM[form]
 if not item in p.sources or not goods.catalog.has(form+":"+item):return fail("ingredient/form unavailable")
 var allowed:bool=false
 for n in range(1,zone_count(form)+1):
  if destination==storage_zone(form,n):allowed=true;break
 if not allowed:return fail("wrong physical storage form")
 var before:Dictionary=goods.state()
 var r:Dictionary=goods.reserve_bundle("preserve:"+tx+":reserve","feedbank",PROCESS_ZONE,{item:qty})
 if not r.ok:return r
 var dry:int=0
 for b in goods.lots[PROCESS_ZONE]:
  if b.item_id!=item or not b.has("dry_g") or int(b.dry_g)<=0 or int(b.quality)<800:
   assert(goods.restore(before));return fail("unknown dry mass or quality")
  dry+=int(b.dry_g)
 # No water addition from nowhere. For silage, accept only input that can
 # be wilted to 35% DM; reject already-drier material or excessively wet.
 if form=="forage-silage" and (float(dry)/qty<.20 or float(dry)/qty>.35):
  assert(goods.restore(before));return fail("silage input outside provisional wilting moisture window")
 var dm_out:int=floori(float(dry)*(1.-float(p.loss)));var wet_out:int=floori(float(dm_out)/float(p.dm_fraction))
 if dm_out<=0 or wet_out>qty or wet_out<dm_out or wet_out-dm_out>qty-dry:
  assert(goods.restore(before));return fail("preservation would create mass or has insufficient dry input")
 var energy:int=maxi(1,ceili(float(qty)/1000.*float(p.wh_per_kg)))
 var power:Dictionary=utility.consume_electricity("preserve:"+tx+":power",energy,"abstract game feed processing")
 if not power.ok:assert(goods.restore(before));return power
 jobs[tx]={"form":form,"item":item,"qty":qty,"dry":dry,"out_qty":wet_out,"out_dry":dm_out,"destination":destination,"start_ms":clock.game_ms,"due_ms":clock.game_ms+roundi(float(p.days)*86400000.),"quality_verified":true,"power_wh":energy}
 return {"ok":true,"job":jobs[tx].duplicate(true)}
func complete(tx:String)->Dictionary:
 if not jobs.has(tx) or receipts.has(tx):return fail("unknown or completed job")
 var j:Dictionary=jobs[tx]
 if clock.game_ms<int(j.due_ms):return fail("curing not complete")
 var before:Dictionary=goods.state()
 var consumed:Dictionary=goods.consume_bundle("preserve:"+tx+":consume",PROCESS_ZONE,{j.item:j.qty},"feed-preservation processing")
 if not consumed.ok:return consumed
 var made:Dictionary=goods.produce_bundle("preserve:"+tx+":output",j.destination,[{"item_id":j.form+":"+j.item,"qty_base":j.out_qty,"dry_g":j.out_dry,"tradable":false}],clock.local_unix(),"preserved ingredient from explicit measured dry batch")
 if not made.ok:assert(goods.restore(before));return made
 var dry_loss:int=int(j.dry)-int(j.out_dry)
 var water_loss:int=(int(j.qty)-int(j.dry))-(int(j.out_qty)-int(j.out_dry))
 assert(dry_loss>=0 and water_loss>=0 and int(j.out_qty)+dry_loss+water_loss==int(j.qty))
 var r:Dictionary={"ok":true,"event_id":tx,"input_wet_g":j.qty,"input_dm_g":j.dry,"output_wet_g":j.out_qty,"output_dm_g":j.out_dry,"dry_loss_g":dry_loss,"water_removed_g":water_loss,"destination":j.destination,"output_item":j.form+":"+j.item,"complete_ration":false,"assay_required":true}
 receipts[tx]=r.duplicate(true);jobs.erase(tx);return r
func reserve_report()->Dictionary:
 var by_form:Dictionary={};var total:int=0
 for form in FORM:
  var dry:int=0;var wet:int=0;var volume:int=0
  for n in range(1,zone_count(form)+1):
   var zone:String=storage_zone(form,n);volume+=int(goods.stats(zone).volume_ul)
   for lot in goods.lots[zone]:
    if str(lot.item_id).begins_with(str(form)+":") and lot.has("dry_g") and int(lot.quality)>=800:
     wet+=int(lot.qty_base);dry+=int(lot.dry_g)
  by_form[form]={"wet_g":wet,"known_dry_g":dry,"used_volume_ul":volume};total+=dry
 # Preserved ingredient inventories cannot substitute for complete ration:
 # no double-count of processing reserve or crop wet mass.
 return {"stored_ingredient_dry_g":total,"by_form":by_form,"qualified_complete_ration_g":0,"ready_for_arrival":false,"reason":"species complete formulation, nutrient/quality assessment and operational processing throughput not yet verified"}
