extends "res://sim_feed_preservation_s5r2.gd"
class_name SimFeedPreservationS7
## Source-backed silage bins, dry hay and dry maize bank. No ration recipe.
## Exact source harvest lot metadata is an in-game calibrated measurement,
## not a laboratory assay or a real-life feed/stability guarantee.
const ITEM:String="maize_stover"
const FORM_ID:String="forage-silage"
const BIN:String="silage-1"
const MAX_BATCH_G:int=200000
const HAY_FORM:String="forage-hay"
const HAY_BANK:String="dry-bale-bank"
const HAY_DRY_MS:int=259200000
const GRAIN_FORM:String="maize-dry"
const GRAIN_ITEM:String="maize_grain"
const GRAIN_BANK:String="grain-maize-1"
const GRAIN_SOURCE:String="farm"
const GRAIN_DRY_MS:int=172800000
var director
func setup_source(shared_director,shared_utility)->bool:
 director=shared_director
 return setup(director.goods,director.climate.clock,shared_utility)
func source_provenance(lot:Dictionary,item:String=ITEM)->bool:
 if str(lot.get("item_id",""))!=item:return false
 var tx:String=str(lot.get("source_event",""))
 if not tx.ends_with(":deposit") or not goods.transactions.has(tx):return false
 var ev:String=tx.trim_suffix(":deposit")
 if not director.events.has(ev) or director.events[ev].kind!="harvest":return false
 var e:Dictionary=director.events[ev]
 if e.details.storage_receipt.transaction_id!=tx or e.details.crop_receipt.crop_id!="maize_lamuru":return false
 for row in e.details.crop_receipt.lots:
  if row.item_id==item and row.has("dry_g") and row.qty_base>=lot.qty_base and row.dry_g>=lot.dry_g:return true
 return false
func inspect_input()->Dictionary:
 var qty:int=0;var dry:int=0;var ids:Array=[]
 for b in goods.lots["feedbank"]:
  if b.item_id!=ITEM:continue
  if not b.has("dry_g") or int(b.dry_g)<=0 or int(b.quality)<800 or not source_provenance(b):return fail("Missing calibrated crop harvest dry mass/provenance or quality")
  qty+=int(b.qty_base);dry+=int(b.dry_g);ids.append(str(b.source_event))
 if qty<=0:return fail("No actual harvested maize stover in feed receiving")
 # First small-source path accepts one bounded batch, never silently mixes
 # unmeasured lots or splits an untested bulk quantity.
 if qty>MAX_BATCH_G:return fail("Batch exceeds 200 kg game processor capacity")
 if dry*100<20*qty or dry*100>35*qty+100:return fail("Known stover dry matter outside 20–35% game silage window")
 return {"ok":true,"wet_g":qty,"dry_g":dry,"source_events":ids,"game_calibrated_moisture":1.-float(dry)/float(qty)}
## Bunker 1 retains the legacy staging zone for compatible v4 saves.
## Bunkers 2-9 reserve raw material in their own physical private zone.
## This does not add any storage or a second clock/ledger.
func valid_bin(destination:String)->bool:
 return destination in ["silage-1","silage-2","silage-3","silage-4","silage-5","silage-6","silage-7","silage-8","silage-9"]
func reservation_for(destination:String)->String:
 return PROCESS_ZONE if destination in [BIN,HAY_BANK,GRAIN_BANK] else destination
func active_tx(destination:String)->String:
 for tx in jobs:
  if str(jobs[tx].destination)==destination:return str(tx)
 return ""
func load_stover(tx:String,destination:String=BIN)->Dictionary:
 if not valid_bin(destination):return fail("Unknown physical silage bunker")
 if tx.is_empty() or jobs.has(tx) or receipts.has(tx) or not active_tx(destination).is_empty():return fail("Selected bunker busy")
 var reserve:String=reservation_for(destination)
 if not goods.lots[reserve].is_empty() or not goods.lots[destination].is_empty():return fail("Selected bunker contains stock; withdrawal path pending")
 var p:=inspect_input()
 if not p.ok:return p
 var dry:int=int(p.dry_g);var qty:int=int(p.wet_g);var dm_out:int=floori(float(dry)*.92);var wet_out:int=floori(float(dm_out)/.35)
 if wet_out>qty or wet_out-dm_out>qty-dry or dm_out<=0:return fail("Invalid wet/dry mass balance")
 var stats:Dictionary=goods.stats(destination);var item:String=FORM_ID+":"+ITEM
 # Both unprocessed and compacted material must fit the real bin.
 if qty*int(goods.catalog[ITEM].mass_mg)>int(stats.capacity_mg) or qty*int(goods.catalog[ITEM].volume_ul)>int(stats.capacity_ul) or wet_out*int(goods.catalog[item].mass_mg)>int(stats.capacity_mg) or wet_out*int(goods.catalog[item].volume_ul)>int(stats.capacity_ul):return fail("Actual silage bunker lacks volume or mass capacity")
 var moved:Dictionary=goods.reserve_bundle("preserve:"+tx+":reserve","feedbank",reserve,{ITEM:qty})
 if not moved.ok:return moved
 jobs[tx]={"form":FORM_ID,"item":ITEM,"qty":qty,"dry":dry,"out_qty":wet_out,"out_dry":dm_out,"destination":destination,"reservation":reserve,"start_ms":-1,"due_ms":-1,"phase":"loaded","source_events":p.source_events,"game_calibrated_moisture":p.game_calibrated_moisture,"power_wh":maxi(1,ceili(float(qty)/1000.*15.))}
 return {"ok":true,"job":jobs[tx].duplicate(true)}
func seal_loaded(destination:String=BIN)->Dictionary:
 if not valid_bin(destination):return fail("Not a silage bunker")
 var tx:=active_tx(destination)
 if tx.is_empty():return fail("Load actual calibrated stover first")
 var j:Dictionary=jobs[tx]
 if j.phase!="loaded":return fail("Bunker already sealed and curing")
 var power:Dictionary=utility.consume_electricity("preserve:"+tx+":power",int(j.power_wh),"abstract game chopping/compaction")
 if not power.ok:return power
 j.phase="curing";j.start_ms=clock.game_ms;j.due_ms=clock.game_ms+1814400000
 return {"ok":true,"job":j.duplicate(true)}
func finish_curing(destination:String=BIN)->Dictionary:
 if not valid_bin(destination):return fail("Not a silage bunker")
 var tx:=active_tx(destination)
 if tx.is_empty():return fail("No active preservation batch")
 var j:Dictionary=jobs[tx]
 if j.phase!="curing":return fail("Seal and power the batch first")
 if clock.game_ms<int(j.due_ms):return fail("Curing not complete")
 return _finish_preservation_job(tx)
## Drying is a bounded abstract game processor at the actual hay barn.
## Uses the legacy shared work reservation (mutually exclusive bin1 loads),
## not the dry storage bank for wet raw stock. Existing pilot calibration,
## not a real-world moisture-safe storage or nutritional guarantee.
func begin(_tx:String,_form:String,_item:String,_qty:int,_destination:String,_quality_verified:bool)->Dictionary:
 return fail("Use actual source-backed physical preservation controls")
func start_hay(tx:String)->Dictionary:
 if tx.is_empty() or jobs.has(tx) or receipts.has(tx) or not active_tx(HAY_BANK).is_empty():return fail("Hay processor busy or duplicate")
 if not goods.lots[PROCESS_ZONE].is_empty() or not active_tx(BIN).is_empty():return fail("Shared 200kg feed processing bay occupied")
 var p:=inspect_input()
 if not p.ok:return p
 var qty:int=int(p.wet_g);var dry:int=int(p.dry_g)
 var dm_out:int=floori(float(dry)*.95);var wet_out:int=floori(float(dm_out)/.80)
 if dm_out<=0 or wet_out>qty or wet_out<dm_out or wet_out-dm_out>qty-dry:return fail("Invalid hay wet/dry mass balance")
 var stats:Dictionary=goods.stats(HAY_BANK);var item:String=HAY_FORM+":"+ITEM
 if int(stats.mass_mg)+wet_out*int(goods.catalog[item].mass_mg)>int(stats.capacity_mg) or int(stats.volume_ul)+wet_out*int(goods.catalog[item].volume_ul)>int(stats.capacity_ul):return fail("Actual dry hay bank lacks volume or mass capacity")
 var power_wh:int=maxi(1,ceili(float(qty)/1000.*10.))
 var before:Dictionary=goods.state()
 var moved:Dictionary=goods.reserve_bundle("preserve:"+tx+":reserve","feedbank",PROCESS_ZONE,{ITEM:qty})
 if not moved.ok:return moved
 var power:Dictionary=utility.consume_electricity("preserve:"+tx+":power",power_wh,"abstract game forage drying/handling")
 if not power.ok:assert(goods.restore(before));return power
 jobs[tx]={"form":HAY_FORM,"item":ITEM,"qty":qty,"dry":dry,"out_qty":wet_out,"out_dry":dm_out,"destination":HAY_BANK,"reservation":PROCESS_ZONE,"start_ms":clock.game_ms,"due_ms":clock.game_ms+HAY_DRY_MS,"phase":"drying","source_events":p.source_events,"game_calibrated_moisture":p.game_calibrated_moisture,"power_wh":power_wh}
 return {"ok":true,"job":jobs[tx].duplicate(true)}
func finish_hay()->Dictionary:
 var tx:=active_tx(HAY_BANK)
 if tx.is_empty():return fail("No active hay drying batch")
 var j:Dictionary=jobs[tx]
 if j.phase!="drying" or clock.game_ms<int(j.due_ms):return fail("Drying not complete")
 return _finish_preservation_job(tx)
## Maize dispatch receives the real harvested grain via the existing crop
## logistics route. Grain drying uses a bounded shared processor and the
## actual maize-1 bin; no merchant input, fake milling or complete ration.
func inspect_grain()->Dictionary:
 var qty:int=0;var dry:int=0;var ids:Array=[]
 for b in goods.lots[GRAIN_SOURCE]:
  if b.item_id!=GRAIN_ITEM:continue
  if not b.has("dry_g") or int(b.dry_g)<=0 or int(b.quality)<800 or not source_provenance(b,GRAIN_ITEM):return fail("Missing actual maize grain harvest dry mass/provenance")
  qty+=int(b.qty_base);dry+=int(b.dry_g);ids.append(str(b.source_event))
 if qty<=0:return fail("No actual harvested maize grain in dispatch")
 if qty>MAX_BATCH_G:return fail("Batch exceeds 200 kg game processor capacity")
 if dry*100<65*qty or dry*100>85*qty+100:return fail("Measured grain outside provisional 15–35% moisture window")
 return {"ok":true,"wet_g":qty,"dry_g":dry,"source_events":ids,"game_calibrated_moisture":1.-float(dry)/float(qty)}
func start_grain(tx:String)->Dictionary:
 if tx.is_empty() or jobs.has(tx) or receipts.has(tx) or not active_tx(GRAIN_BANK).is_empty():return fail("Grain processor busy or duplicate")
 if not goods.lots[PROCESS_ZONE].is_empty() or not active_tx(BIN).is_empty() or not active_tx(HAY_BANK).is_empty():return fail("Shared 200 kg feed processing bay occupied")
 var p:=inspect_grain()
 if not p.ok:return p
 var qty:int=int(p.wet_g);var dry:int=int(p.dry_g)
 var dm_out:int=floori(float(dry)*.98);var wet_out:int=floori(float(dm_out)/.85)
 if not exact_batch_mass(GRAIN_FORM,qty,dry,wet_out,dm_out):return fail("Invalid grain wet/dry mass balance")
 var stats:Dictionary=goods.stats(GRAIN_BANK);var item:String=GRAIN_FORM+":"+GRAIN_ITEM
 if int(stats.mass_mg)+wet_out*int(goods.catalog[item].mass_mg)>int(stats.capacity_mg) or int(stats.volume_ul)+wet_out*int(goods.catalog[item].volume_ul)>int(stats.capacity_ul):return fail("Actual maize grain bin lacks mass or volume capacity")
 var power_wh:int=expected_energy(GRAIN_FORM,qty)
 var before:Dictionary=goods.state()
 var moved:Dictionary=goods.reserve_bundle("preserve:"+tx+":reserve",GRAIN_SOURCE,PROCESS_ZONE,{GRAIN_ITEM:qty})
 if not moved.ok:return moved
 var power:Dictionary=utility.consume_electricity("preserve:"+tx+":power",power_wh,"abstract game maize grain drying/handling")
 if not power.ok:assert(goods.restore(before));return power
 jobs[tx]={"form":GRAIN_FORM,"item":GRAIN_ITEM,"qty":qty,"dry":dry,"out_qty":wet_out,"out_dry":dm_out,"destination":GRAIN_BANK,"source_zone":GRAIN_SOURCE,"reservation":PROCESS_ZONE,"start_ms":clock.game_ms,"due_ms":clock.game_ms+GRAIN_DRY_MS,"phase":"drying","source_events":p.source_events,"game_calibrated_moisture":p.game_calibrated_moisture,"power_wh":power_wh}
 return {"ok":true,"job":jobs[tx].duplicate(true)}
func finish_grain()->Dictionary:
 var tx:=active_tx(GRAIN_BANK)
 if tx.is_empty():return fail("No active grain drying batch")
 var j:Dictionary=jobs[tx]
 if j.phase!="drying" or clock.game_ms<int(j.due_ms):return fail("Grain drying not complete")
 return _finish_preservation_job(tx)
func complete(tx:String)->Dictionary:
 return _finish_preservation_job(tx)
func _finish_preservation_job(tx:String)->Dictionary:
 if not jobs.has(tx) or receipts.has(tx):return fail("Unknown or completed preservation job")
 var j:Dictionary=jobs[tx];var destination:String=str(j.destination);var form:String=str(j.form)
 if not ((valid_bin(destination) and form==FORM_ID and j.phase=="curing") or (destination==HAY_BANK and form==HAY_FORM and j.phase=="drying") or (destination==GRAIN_BANK and form==GRAIN_FORM and j.phase=="drying")) or clock.game_ms<int(j.due_ms) or not utility.events.has("preserve:"+tx+":power"):return fail("Preservation not powered or not ready")
 var before:Dictionary=goods.state();var reserve:String=reservation_for(destination);var raw_item:String=expected_item(form)
 var consumed:Dictionary=goods.consume_bundle("preserve:"+tx+":consume",reserve,{raw_item:j.qty},"feed-preservation processing")
 if not consumed.ok:return consumed
 var made:Dictionary=goods.produce_bundle("preserve:"+tx+":output",destination,[{"item_id":form+":"+raw_item,"qty_base":j.out_qty,"dry_g":j.out_dry,"tradable":false}],clock.local_unix(),"preserved ingredient from explicit measured dry batch")
 if not made.ok:assert(goods.restore(before));return made
 var dry_loss:int=int(j.dry)-int(j.out_dry);var water_loss:int=int(j.qty)-int(j.dry)-int(j.out_qty)+int(j.out_dry)
 assert(int(j.out_qty)+dry_loss+water_loss==int(j.qty) and dry_loss>=0 and water_loss>=0)
 var r:Dictionary={"ok":true,"event_id":tx,"input_wet_g":j.qty,"input_dm_g":j.dry,"output_wet_g":j.out_qty,"output_dm_g":j.out_dry,"dry_loss_g":dry_loss,"water_removed_g":water_loss,"destination":destination,"output_item":form+":"+raw_item,"complete_ration":false,"assay_required":true,"source_events":j.source_events,"game_calibrated_moisture":j.game_calibrated_moisture,"processing_power_wh":int(j.power_wh)}
 if form==FORM_ID:r["sealed_curing_ms"]=1814400000
 else:r["drying_ms"]=expected_duration(form)
 receipts[tx]=r.duplicate(true);jobs.erase(tx);return r
func state()->Dictionary:return {"version":1,"jobs":jobs.duplicate(true),"receipts":receipts.duplicate(true)}
func expected_form(destination:String)->String:
 if destination==HAY_BANK:return HAY_FORM
 if destination==GRAIN_BANK:return GRAIN_FORM
 return FORM_ID if valid_bin(destination) else ""
func expected_item(form:String)->String:return GRAIN_ITEM if form==GRAIN_FORM else ITEM
func expected_source_zone(form:String)->String:return GRAIN_SOURCE if form==GRAIN_FORM else "feedbank"
func expected_dm_fraction(form:String)->float:return .85 if form==GRAIN_FORM else .80 if form==HAY_FORM else .35
func expected_duration(form:String)->int:return GRAIN_DRY_MS if form==GRAIN_FORM else HAY_DRY_MS if form==HAY_FORM else 1814400000
func expected_energy(form:String,qty:int)->int:return maxi(1,ceili(float(qty)/1000.*(60. if form==GRAIN_FORM else 10. if form==HAY_FORM else 15.)))
func exact_batch_mass(form:String,qty:int,dry:int,out_qty:int,out_dry:int)->bool:
 # Direct retained factors exactly match the original S7B integer math.
 var expected_dry:int=floori(float(dry)*(.98 if form==GRAIN_FORM else .95 if form==HAY_FORM else .92))
 return qty>0 and qty<=MAX_BATCH_G and dry>0 and dry<=qty and out_dry==expected_dry and out_dry>0 and out_qty==floori(float(out_dry)/expected_dm_fraction(form)) and out_qty<=qty and out_qty>=out_dry and out_qty-out_dry<=qty-dry
func power_matches(tx:String,wh:int)->bool:
 var event:Dictionary=utility.events.get("preserve:"+tx+":power",{})
 return not event.is_empty() and str(event.get("kind",""))=="power" and int(event.get("wh",0))==wh
func source_batch_matches(batches:Array,qty:int,dry:int,source_events:Array,item:String=ITEM)->bool:
 var wet_actual:int=0;var dm_actual:int=0;var actual_sources:Array=[]
 for b in batches:
  if b.item_id!=item or not b.has("dry_g") or int(b.quality)<800 or not source_provenance(b,item):return false
  wet_actual+=int(b.qty_base);dm_actual+=int(b.dry_g);actual_sources.append(str(b.source_event))
 var expected_sources:Array=source_events.duplicate();expected_sources.sort();actual_sources.sort()
 return wet_actual==qty and dm_actual==dry and actual_sources==expected_sources
func storage_destinations()->Array[String]:
 var out:Array[String]=[HAY_BANK,GRAIN_BANK]
 for n in range(1,10):out.append("silage-"+str(n))
 return out
func restore(saved:Dictionary)->bool:
 if int(saved.get("version",0))!=1 or not saved.get("jobs") is Dictionary or not saved.get("receipts") is Dictionary or saved.jobs.size()>9:return false
 var occupied:Dictionary={};var reserves:Dictionary={}
 for tx in saved.jobs:
  var j:Dictionary=saved.jobs[tx];var destination:String=str(j.get("destination",""));var form:String=expected_form(destination);var raw_item:String=expected_item(form);var raw_zone:String=expected_source_zone(form)
  if form.is_empty() or occupied.has(destination):return false
  occupied[destination]=true
  var reserve:String=reservation_for(destination);var reserved:Dictionary=goods.stats(reserve)
  if reserves.has(reserve):return false
  reserves[reserve]=true
  if j.form!=form or j.item!=raw_item or str(j.get("source_zone",raw_zone))!=raw_zone or str(j.get("reservation",reserve))!=reserve or int(j.qty)!=int(reserved.quantities.get(raw_item,0)) or int(j.dry)!=int(reserved.known_dry_g.get(raw_item,0)):return false
  if not exact_batch_mass(form,int(j.qty),int(j.dry),int(j.out_qty),int(j.out_dry)):return false
  if not j.get("source_events") is Array or not source_batch_matches(goods.lots[reserve],int(j.qty),int(j.dry),j.source_events,raw_item):return false
  if int(j.power_wh)!=expected_energy(form,int(j.qty)) or not is_equal_approx(float(j.game_calibrated_moisture),1.-float(j.dry)/float(j.qty)):return false
  if not goods.transactions.has("preserve:"+str(tx)+":reserve") or saved.receipts.has(tx):return false
  var move:Dictionary=goods.transactions["preserve:"+str(tx)+":reserve"].details
  if move.from!=raw_zone or move.to!=reserve or int(move.quantities.get(raw_item,0))!=int(j.qty):return false
  if not source_batch_matches(move.batches,int(j.qty),int(j.dry),j.source_events,raw_item):return false
  if destination==BIN and not goods.lots[destination].is_empty():return false
  if form in [HAY_FORM,GRAIN_FORM] and j.phase!="drying":return false
  if form==FORM_ID and not j.phase in ["loaded","curing"]:return false
  if j.phase in ["curing","drying"] and (not power_matches(str(tx),int(j.power_wh)) or int(j.due_ms)-int(j.start_ms)!=expected_duration(form) or int(j.start_ms)<0 or int(j.start_ms)>clock.game_ms):return false
  if j.phase=="loaded" and (int(j.start_ms)!=-1 or int(j.due_ms)!=-1 or utility.events.has("preserve:"+str(tx)+":power")):return false
 if not reserves.has(PROCESS_ZONE) and not goods.lots[PROCESS_ZONE].is_empty():return false
 for destination in storage_destinations():
  if occupied.has(destination) and not destination in [HAY_BANK,GRAIN_BANK]:continue
  for b in goods.lots[destination]:
   if b.item_id!=expected_form(destination)+":"+expected_item(expected_form(destination)) or not b.has("dry_g"):return false
 for tx in saved.receipts:
  var r:Dictionary=saved.receipts[tx];var destination:String=str(r.get("destination",""));var form:String=expected_form(destination);var raw_item:String=expected_item(form);var raw_zone:String=expected_source_zone(form)
  if not r.get("ok",false) or form.is_empty() or r.output_item!=form+":"+raw_item or bool(r.get("complete_ration",true)) or not bool(r.get("assay_required",false)) or not goods.transactions.has("preserve:"+str(tx)+":output") or not goods.transactions.has("preserve:"+str(tx)+":consume") or not goods.transactions.has("preserve:"+str(tx)+":reserve"):return false
  if not exact_batch_mass(form,int(r.input_wet_g),int(r.input_dm_g),int(r.output_wet_g),int(r.output_dm_g)):return false
  if int(r.dry_loss_g)<0 or int(r.water_removed_g)<0 or int(r.input_wet_g)!=int(r.output_wet_g)+int(r.dry_loss_g)+int(r.water_removed_g) or int(r.input_dm_g)!=int(r.output_dm_g)+int(r.dry_loss_g):return false
  var duration_key:String="sealed_curing_ms" if form==FORM_ID else "drying_ms"
  if int(r.get(duration_key,-1))!=expected_duration(form) or int(r.get("processing_power_wh",expected_energy(form,int(r.input_wet_g))))!=expected_energy(form,int(r.input_wet_g)) or not power_matches(str(tx),expected_energy(form,int(r.input_wet_g))):return false
  var out:Dictionary=goods.transactions["preserve:"+str(tx)+":output"].details
  var used:Dictionary=goods.transactions["preserve:"+str(tx)+":consume"].details
  var moved:Dictionary=goods.transactions["preserve:"+str(tx)+":reserve"].details
  if out.zone!=destination or out.harvest_lots.size()!=1 or out.harvest_lots[0].item_id!=r.output_item or int(out.harvest_lots[0].qty_base)!=int(r.output_wet_g) or int(out.harvest_lots[0].dry_g)!=int(r.output_dm_g) or used.zone!=reservation_for(destination) or int(used.quantities.get(raw_item,0))!=int(r.input_wet_g):return false
  if moved.from!=raw_zone or moved.to!=reservation_for(destination) or int(moved.quantities.get(raw_item,0))!=int(r.input_wet_g):return false
  if not r.get("source_events") is Array or not source_batch_matches(used.batches,int(r.input_wet_g),int(r.input_dm_g),r.source_events,raw_item) or not source_batch_matches(moved.batches,int(r.input_wet_g),int(r.input_dm_g),r.source_events,raw_item):return false
  var matching:int=0
  for b in goods.lots[destination]:
   if str(b.get("source_event",""))=="preserve:"+str(tx)+":output":
    if b.item_id!=r.output_item or int(b.qty_base)!=int(r.output_wet_g) or int(b.dry_g)!=int(r.output_dm_g) or bool(b.get("tradable",true)):return false
    matching+=1
  if matching!=1:return false
 for destination in storage_destinations():
  if occupied.has(destination) and not destination in [HAY_BANK,GRAIN_BANK]:continue
  for b in goods.lots[destination]:
   var output_event:String=str(b.get("source_event",""))
   if not output_event.begins_with("preserve:") or not output_event.ends_with(":output"):return false
   var tx:String=output_event.trim_prefix("preserve:").trim_suffix(":output")
   if not saved.receipts.has(tx) or saved.receipts[tx].destination!=destination:return false
 jobs=saved.jobs.duplicate(true);receipts=saved.receipts.duplicate(true);return true

func reserve_report()->Dictionary:
 # Only source-backed completed ingredients count; raw working reserve and
 # allocated empty capacity cannot qualify. Arrival remains explicitly locked.
 var report:Dictionary=super.reserve_report()
 var trusted:Dictionary={FORM_ID:{"wet":0,"dm":0},HAY_FORM:{"wet":0,"dm":0},GRAIN_FORM:{"wet":0,"dm":0}}
 var unqualified:int=0;var counted:Dictionary={}
 for destination in storage_destinations():
  var form:String=expected_form(destination)
  for b in goods.lots[destination]:
   if b.item_id==expected_item(form):
    if destination in [HAY_BANK,GRAIN_BANK] or active_tx(destination).is_empty() or reservation_for(destination)!=destination:unqualified+=1
    continue # raw material is never a preserved ingredient
   var event:String=str(b.get("source_event",""));var tx:String=event.trim_prefix("preserve:").trim_suffix(":output")
   if not event.begins_with("preserve:") or not event.ends_with(":output") or not receipts.has(tx) or not goods.transactions.has(event) or counted.has(tx):
    unqualified+=1;continue
   var r:Dictionary=receipts[tx]
   if r.destination!=destination or r.output_item!=form+":"+expected_item(form) or b.item_id!=r.output_item or int(b.qty_base)!=int(r.output_wet_g) or int(b.get("dry_g",-1))!=int(r.output_dm_g) or bool(b.get("tradable",true)) or int(b.quality)<800:
    unqualified+=1;continue
   counted[tx]=true;trusted[form].wet+=int(b.qty_base);trusted[form].dm+=int(b.dry_g)
 var total:int=0
 for form in FORM:
  if not trusted.has(form):
   if int(report.by_form[form].wet_g)>0:unqualified+=1
   report.by_form[form].wet_g=0;report.by_form[form].known_dry_g=0
  else:
   report.by_form[form].wet_g=trusted[form].wet;report.by_form[form].known_dry_g=trusted[form].dm;total+=int(trusted[form].dm)
 report.stored_ingredient_dry_g=total;report["unqualified_storage_entries"]=unqualified
 report["active_batches"]=jobs.size();report["source_backed_silage_bunkers"]=9;report["source_backed_hay_bank"]=true;report["source_backed_maize_bin"]=GRAIN_BANK
 return report

