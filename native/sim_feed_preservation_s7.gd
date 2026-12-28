extends "res://sim_feed_preservation_s5r2.gd"
class_name SimFeedPreservationS7
## First playable source-backed maize stover silage path. No ration recipe.
## Exact source harvest lot metadata is an in-game calibrated measurement,
## not a laboratory assay or a real-life feed/stability guarantee.
const ITEM:String="maize_stover"
const FORM_ID:String="forage-silage"
const BIN:String="silage-1"
const MAX_BATCH_G:int=200000
var director
func setup_source(shared_director,shared_utility)->bool:
 director=shared_director
 return setup(director.goods,director.climate.clock,shared_utility)
func source_provenance(lot:Dictionary)->bool:
 var tx:String=str(lot.get("source_event",""))
 if not tx.ends_with(":deposit") or not goods.transactions.has(tx):return false
 var ev:String=tx.trim_suffix(":deposit")
 if not director.events.has(ev) or director.events[ev].kind!="harvest":return false
 var e:Dictionary=director.events[ev]
 if e.details.storage_receipt.transaction_id!=tx or e.details.crop_receipt.crop_id!="maize_lamuru":return false
 for row in e.details.crop_receipt.lots:
  if row.item_id==ITEM and row.has("dry_g") and row.qty_base>=lot.qty_base and row.dry_g>=lot.dry_g:return true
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
func load_stover(tx:String)->Dictionary:
 if tx.is_empty() or jobs.has(tx) or receipts.has(tx) or not jobs.is_empty() or not goods.lots[PROCESS_ZONE].is_empty():return fail("Processing bay busy")
 if not goods.lots[BIN].is_empty():return fail("First bunker contains cured stock; withdrawal path pending")
 var p:=inspect_input()
 if not p.ok:return p
 var dry:int=int(p.dry_g);var qty:int=int(p.wet_g);var dm_out:int=floori(float(dry)*.92);var wet_out:int=floori(float(dm_out)/.35)
 if wet_out>qty or wet_out-dm_out>qty-dry or dm_out<=0:return fail("Invalid wet/dry mass balance")
 var stats:Dictionary=goods.stats(BIN);var item:String=FORM_ID+":"+ITEM
 if int(stats.mass_mg)+wet_out*int(goods.catalog[item].mass_mg)>int(stats.capacity_mg) or int(stats.volume_ul)+wet_out*int(goods.catalog[item].volume_ul)>int(stats.capacity_ul):return fail("Actual silage bunker lacks volume or mass capacity")
 var moved:Dictionary=goods.reserve_bundle("preserve:"+tx+":reserve","feedbank",PROCESS_ZONE,{ITEM:qty})
 if not moved.ok:return moved
 jobs[tx]={"form":FORM_ID,"item":ITEM,"qty":qty,"dry":dry,"out_qty":wet_out,"out_dry":dm_out,"destination":BIN,"start_ms":-1,"due_ms":-1,"phase":"loaded","source_events":p.source_events,"game_calibrated_moisture":p.game_calibrated_moisture,"power_wh":maxi(1,ceili(float(qty)/1000.*15.))}
 return {"ok":true,"job":jobs[tx].duplicate(true)}
func seal_loaded()->Dictionary:
 if jobs.size()!=1:return fail("Load actual calibrated stover first")
 var tx:String=str(jobs.keys()[0]);var j:Dictionary=jobs[tx]
 if j.phase!="loaded":return fail("Bunker already sealed and curing")
 var power:Dictionary=utility.consume_electricity("preserve:"+tx+":power",int(j.power_wh),"abstract game chopping/compaction")
 if not power.ok:return power
 j.phase="curing";j.start_ms=clock.game_ms;j.due_ms=clock.game_ms+1814400000
 return {"ok":true,"job":j.duplicate(true)}
func finish_curing()->Dictionary:
 if jobs.size()!=1:return fail("No active preservation batch")
 var tx:String=str(jobs.keys()[0]);var j:Dictionary=jobs[tx]
 if j.phase!="curing":return fail("Seal and power the batch first")
 var out:Dictionary=super.complete(tx)
 if out.ok:
  out["source_events"]=j.source_events;out["game_calibrated_moisture"]=j.game_calibrated_moisture;out["sealed_curing_ms"]=1814400000;receipts[tx]=out.duplicate(true)
 return out
func state()->Dictionary:return {"version":1,"jobs":jobs.duplicate(true),"receipts":receipts.duplicate(true)}
func restore(saved:Dictionary)->bool:
 if int(saved.get("version",0))!=1 or not saved.get("jobs") is Dictionary or not saved.get("receipts") is Dictionary or saved.jobs.size()>1:return false
 var reserved:Dictionary=goods.stats(PROCESS_ZONE)
 if saved.jobs.is_empty() and not goods.lots[PROCESS_ZONE].is_empty():return false
 for tx in saved.jobs:
  var j:Dictionary=saved.jobs[tx]
  if j.form!=FORM_ID or j.item!=ITEM or j.destination!=BIN or not j.phase in ["loaded","curing"] or int(j.qty)<=0 or int(j.dry)<=0 or int(j.qty)!=int(reserved.quantities.get(ITEM,0)) or int(j.dry)!=int(reserved.known_dry_g.get(ITEM,0)):return false
  if not goods.transactions.has("preserve:"+str(tx)+":reserve") or saved.receipts.has(tx):return false
  for b in goods.lots[PROCESS_ZONE]:
   if b.item_id!=ITEM or not source_provenance(b):return false
  if j.phase=="curing" and (not utility.events.has("preserve:"+str(tx)+":power") or int(j.due_ms)-int(j.start_ms)!=1814400000 or int(j.start_ms)>clock.game_ms):return false
  if j.phase=="loaded" and (int(j.start_ms)!=-1 or int(j.due_ms)!=-1 or utility.events.has("preserve:"+str(tx)+":power")):return false
 for tx in saved.receipts:
  var r:Dictionary=saved.receipts[tx]
  if not r.get("ok",false) or r.destination!=BIN or r.output_item!=FORM_ID+":"+ITEM or not goods.transactions.has("preserve:"+str(tx)+":output") or not goods.transactions.has("preserve:"+str(tx)+":consume") or not utility.events.has("preserve:"+str(tx)+":power"):return false
  if int(r.input_wet_g)!=int(r.output_wet_g)+int(r.dry_loss_g)+int(r.water_removed_g) or int(r.input_dm_g)!=int(r.output_dm_g)+int(r.dry_loss_g):return false
 jobs=saved.jobs.duplicate(true);receipts=saved.receipts.duplicate(true);return true
