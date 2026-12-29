extends RefCounted
class_name SimCropPlotRegistryS8
## Two exact source-derived design work cells, NOT cadastral polygons or 10ha.
## Runtime ownership: existing director is the only ledger, clock and event store.
const CROPS_SHA="829f37c442d66de2b8ccee8af3864e4597e920141636f81b194b5d21bdf889a8"
const PLAN_SHA="e5947d4948a4ebfdcd5f22c506683b715099b477a232e482429d4661f4733f7a"
const MAIZE="maize-159-118-paired-cell"
const RICE="rice-a115-50-53"
const WATER_ITEM="water-potable"
const WATER_ZONE="kitchen-dry" # fixture only; no claim actual field plumbing
const MANUAL_M2_H=120.
var director_ref:WeakRef
var director:
 get:return director_ref.get_ref() if director_ref!=null else null
var definitions:Dictionary={}
func setup(existing)->bool:
 if existing==null or FileAccess.get_sha256("res://assets/generated/world/crop-sites.json")!=CROPS_SHA or FileAccess.get_sha256("res://assets/generated/world-plan.json")!=PLAN_SHA:return false
 var sites=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/world/crop-sites.json"))
 if not sites is Array or sites.size()!=14805:return false
 var m=Rect2(157.,117.,4.,2.);var r=Rect2(47.,51.,6.,4.);var clearance=Rect2(43.,35.,12.,28.)
 if m.intersects(r) or m.intersects(clearance):return false
 var maize:Array=[];var rice:Array=[];var grids:Dictionary={}
 for p in sites:
  var pos:=Vector2(float(p[0]),float(p[1]))
  if m.has_point(pos):
   if p[2]!="feedcrop":return false
   maize.append(p.duplicate(true))
  if clearance.has_point(pos):
   if p[2]!="feedcrop":return false
   var g:=Vector2i(roundi(pos.x/2.),roundi(pos.y/2.))
   if grids.has(g):return false
   grids[g]=true
   if r.has_point(pos):rice.append(p.duplicate(true))
 if maize.size()!=2 or rice.size()!=6 or grids.size()!=84:return false
 if Vector2(maize[0][0],maize[0][1]).distance_to(Vector2(157.823,118.101))>.0001 or Vector2(maize[1][0],maize[1][1]).distance_to(Vector2(159.982,117.836))>.0001:return false
 for z in range(18,32):
  for x in range(22,28):
   if not grids.has(Vector2i(x,z)):return false
 # Rectangle dimensions are authored work-cell design bounds, independent of sample count.
 definitions={
  MAIZE:{"area_m2":m.get_area(),"plan_bounds":[157,117,4,2],"sites":maize,"initial_nutrients":[3.,1.2,3.]},
  RICE:{"area_m2":r.get_area(),"plan_bounds":[47,51,6,4],"sites":rice,"initial_nutrients":[9.,3.6,9.]}}
 director_ref=weakref(existing);return validate_history()
func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func cycles(plot_id:String)->Array:
 var out:Array=[]
 for ev in director.events.values():
  if ev.get("kind")=="physical_sow" and ev.get("details") is Dictionary and ev.details.get("physical_id")==plot_id:out.append(ev.details.duplicate(true))
 out.sort_custom(func(a,b):return int(a.index)<int(b.index))
 return out
func active(plot_id:String)->String:
 var c:=cycles(plot_id)
 return str(c[-1].cycle_uid) if not c.is_empty() else ""
func active_record(plot_id:String)->Dictionary:
 var uid:=active(plot_id)
 return director.crops.plots.get(uid,{}).duplicate(true)
func belongs(uid:String)->bool:
 for p in definitions:
  if active(p)==uid:return true
 return false
func prepare(tx:String,physical_id:String,work_seconds:float)->Dictionary:
 if tx.is_empty() or director.events.has(tx) or not definitions.has(physical_id) or not is_finite(work_seconds) or work_seconds<0.:return fail("invalid preparation")
 var uid:=active(physical_id)
 var q:=active_record(physical_id)
 if uid.is_empty() or not q.get("ended",false):return fail("finished crop required")
 # explicit, game-calibrated preparation labor; no claim physical tool authority here.
 if work_seconds*MANUAL_M2_H/3600.+.00001<float(q.area):return fail("insufficient preparation work")
 if prepared(uid):return fail("already prepared")
 return director._public_event(tx,"physical_prep",{"physical_id":physical_id,"cycle_uid":uid,"work_seconds":work_seconds,"day":int(q.last_day)})
func prepared(uid:String)->bool:
 for ev in director.events.values():
  if ev.get("kind")=="physical_prep" and ev.details.get("cycle_uid")==uid:return true
 return false
func sow(tx:String,physical_id:String,crop_id:String,seed_qty:int,seed_zone:String="seedbank")->Dictionary:
 if tx.is_empty() or director.events.has(tx) or not definitions.has(physical_id) or not crop_id in ["rice_inpari32","maize_lamuru"] or seed_qty<=0:return fail("invalid registered sow")
 var old_uid:=active(physical_id)
 var q:=active_record(physical_id)
 if not old_uid.is_empty() and (not q.get("ended",false) or not prepared(old_uid)):return fail("harvest and preparation required")
 # Unmanaged legacy plots may overlap; reject rather than silently duplicate.
 if director.crops.plots.has(physical_id) and old_uid.is_empty():return fail("existing legacy field requires explicit migration")
 var c:=cycles(physical_id);var index:=c.size()+1
 var uid:=physical_id+":cycle:"+str(index)
 var nutrients:Array=q.nutrients.duplicate() if not q.is_empty() else definitions[physical_id].initial_nutrients.duplicate()
 var seed_item:String=str(director.crops.profiles[crop_id].product)+"_seed"
 if seed_zone not in ["seedbank","house-carried"]:return fail("unsupported seed origin")
 director.registry_operation=true
 var result:Dictionary=director.sow(tx+":canonical",uid,crop_id,float(definitions[physical_id].area_m2),seed_zone,seed_item,seed_qty,nutrients)
 director.registry_operation=false
 if not result.ok:return result
 var previous:Dictionary={}
 if not q.is_empty():
  var fresh:Dictionary=director.crops.plots[uid]
  for key in ["soil","pond","capacity"]:fresh[key]=q[key]
  previous=q.duplicate(true)
  director.crops.plots.erase(old_uid)
 return director._public_event(tx,"physical_sow",{"physical_id":physical_id,"cycle_uid":uid,"index":index,"crop":crop_id,"area_m2":definitions[physical_id].area_m2,"canonical_event":tx+":canonical","previous_cycle":previous,"initial_soil":director.crops.plots[uid].soil,"initial_pond":director.crops.plots[uid].pond,"initial_nutrients":nutrients})
func irrigate(tx:String,physical_id:String,water_ml:int,water_zone:String=WATER_ZONE)->Dictionary:
 if tx.is_empty() or director.events.has(tx) or water_ml<=0 or water_ml>1000000000:return fail("invalid irrigation")
 var uid:=active(physical_id);var q:=active_record(physical_id)
 if q.is_empty() or q.ended:return fail("active growing crop required")
 if water_zone not in [WATER_ZONE,"house-carried"]:return fail("unsupported water origin")
 var debit:Dictionary=director.goods.consume(tx+":irrigation",water_zone,WATER_ITEM,water_ml,"registered field irrigation")
 if not debit.ok:return debit
 # Existing S2 excludes sowing day; schedule only first accepted daily step.
 var day:=maxi(floori(float(director.climate.clock.local_unix())/86400.),int(q.last_day)+1)
 return director._public_event(tx,"physical_irrigation",{"physical_id":physical_id,"cycle_uid":uid,"effective_day":day,"water_ml":water_ml,"water_zone":water_zone,"ledger_tx":tx+":irrigation"})
func irrigation_for_receipt(r:Dictionary)->Dictionary:
 var out:Dictionary={}
 var start:=floori(float(r.from_local_unix)/86400.);var stop:=floori(float(r.to_local_unix)/86400.)
 for ev in director.events.values():
  if ev.get("kind")!="physical_irrigation":continue
  var d:Dictionary=ev.details;var day:=int(d.effective_day);var uid:=str(d.cycle_uid)
  if day<start or day>=stop or not director.crops.plots.has(uid) or int(director.crops.plots[uid].last_day)>=day:continue
  if not out.has(day):out[day]={}
  out[day][uid]=float(out[day].get(uid,0.))+float(d.water_ml)/1000.
 return out
func worked(uid:String)->float:
 var seconds:float=0.
 for ev in director.events.values():
  if ev.get("kind")=="physical_work" and ev.details.get("cycle_uid")==uid:seconds+=float(ev.details.seconds)
 return seconds
func work(tx:String,physical_id:String,seconds:float)->Dictionary:
 if tx.is_empty() or director.events.has(tx) or not is_finite(seconds) or seconds<=0.:return fail("invalid labour event")
 var uid:=active(physical_id);var q:=active_record(physical_id)
 if q.is_empty() or q.ended or director.crops.stage(uid)!="harvestable":return fail("not harvestable")
 var remaining:=maxf(0.,float(q.area)*3600./MANUAL_M2_H-worked(uid))
 if remaining<=0.0001:return fail("labour complete")
 return director._public_event(tx,"physical_work",{"physical_id":physical_id,"cycle_uid":uid,"seconds":minf(seconds,remaining),"method":"manual"})
func harvest(tx:String,physical_id:String,destination:String,reserve_seed:bool=false)->Dictionary:
 var q:=active_record(physical_id);var uid:=active(physical_id)
 if q.is_empty() or q.ended or tx.is_empty() or director.events.has(tx):return fail("no active harvest")
 if worked(uid)*MANUAL_M2_H/3600.+.00001<float(q.area):return fail("partial labour")
 director.registry_operation=true
 var r:Dictionary=director.harvest(tx,uid,"manual",worked(uid),MANUAL_M2_H,destination,reserve_seed)
 director.registry_operation=false
 return r

func validate_history()->bool:
 # All stored lifecycle records refer to existing canonical transactions and
 # exactly the approved source definitions. Fail closed on malformed receipt.
 var owned:Dictionary={}
 for p in definitions:
  var c:=cycles(p)
  for i in range(c.size()):
   var d:Dictionary=c[i];var uid:=str(p)+":cycle:"+str(i+1)
   if i==0 and p==MAIZE and d.get("legacy_alias",false):uid=MAIZE
   if int(d.get("index",-1))!=i+1 or d.get("cycle_uid")!=uid or absf(float(d.get("area_m2",-1))-float(definitions[p].area_m2))>.00001:return false
   var base:Dictionary=director.events.get(d.get("canonical_event",""),{})
   if base.get("kind")!="sow" or base.get("details",{}).get("plot")!=uid:return false
   var base_details:Dictionary=base.details
   if base_details.get("crop")!=d.get("crop") or float(base_details.get("area_m2",-1))!=float(definitions[p].area_m2):return false
   var seed_debit:Dictionary=director.goods.transactions.get(str(base.event_id)+":seed",{})
   var seed_line:Dictionary=seed_debit.get("details",{})
   if seed_debit.get("kind")!="consume" or seed_line.get("item_id")!=base_details.get("seed_item") or int(seed_line.get("qty_base",-1))!=int(base_details.get("seed_qty_base",-2)):return false
   if d.get("legacy_alias",false) and (seed_line.get("zone")!="house-carried" or int(seed_line.get("qty_base",-1))!=20 or base_details.get("crop")!="maize_lamuru"):return false
   if i==0 and not d.get("previous_cycle",{}).is_empty():return false
   if i>0:
    var prev:Dictionary=d.get("previous_cycle",{})
    if prev.get("id")!=c[i-1].cycle_uid or not prev.get("ended",false) or not prepared(str(prev.id)) or director.crops.plots.has(prev.id):return false
   if i==c.size()-1:
    var q:Dictionary=director.crops.plots.get(uid,{})
    if q.get("id")!=uid or q.get("crop")!=d.get("crop") or float(q.get("area",-1))!=float(definitions[p].area_m2):return false
   if worked(uid)>float(definitions[p].area_m2)*3600./MANUAL_M2_H+.0001 or prep_worked(uid)>float(definitions[p].area_m2)*3600./MANUAL_M2_H+.0001:return false
   owned[uid]=p
 for ev in director.events.values():
  var kind:String=str(ev.get("kind",""))
  if not kind.begins_with("physical_"):continue
  if not ev.get("details") is Dictionary:return false
  var d:Dictionary=ev.details;var uid:=str(d.get("cycle_uid",""))
  if not owned.has(uid) or owned[uid]!=d.get("physical_id"):return false
  match kind:
   "physical_sow":pass
   "physical_prep","physical_work","physical_prep_work":
    var seconds:float=float(d.get("work_seconds",d.get("seconds",-1.)))
    if not is_finite(seconds) or seconds<=0.:return false
   "physical_irrigation":
    var debit:Dictionary=director.goods.transactions.get(d.get("ledger_tx",""),{})
    var line:Dictionary=debit.get("details",{})
    if debit.get("kind")!="consume" or line.get("zone")!=d.get("water_zone",WATER_ZONE) or d.get("water_zone",WATER_ZONE) not in [WATER_ZONE,"house-carried"] or line.get("item_id")!=WATER_ITEM or int(line.get("qty_base",-1))!=int(d.get("water_ml",-2)) or int(d.get("effective_day",-1))<0:return false
   _:return false
 return true

func owns_id(uid:String)->bool:
 for p in definitions:
  if uid==p or uid.begins_with(str(p)+":cycle:"):return true
 return false
func migrate_legacy(work_state:Dictionary)->bool:
 # Adopt the historical fixed ID as the first cycle UID. Do NOT rename
 # harvest receipts, batch sources, canonical transactions, or biological state.
 if int(work_state.get("version",0))!=1:return false
 var seconds:=float(work_state.get("worked_seconds",-1.))
 if not is_finite(seconds) or seconds<0. or seconds>240.0001:return false
 if not cycles(MAIZE).is_empty():
  return validate_history() # registry is canonical, never credit old UI state again
 if not director.crops.plots.has(MAIZE):return is_zero_approx(seconds)
 var q:Dictionary=director.crops.plots[MAIZE]
 if q.get("id")!=MAIZE or q.get("crop")!="maize_lamuru" or float(q.get("area",-1))!=8. or bool(q.get("greenhouse",true)):return false
 var seed_event:Dictionary={}
 var harvests:Array=[]
 for ev in director.events.values():
  if ev.get("kind")=="sow" and ev.get("details",{}).get("plot")==MAIZE:
   if not seed_event.is_empty():return false
   seed_event=ev
  if ev.get("kind")=="harvest" and ev.get("details",{}).get("crop_receipt",{}).get("plot_id")==MAIZE:harvests.append(ev)
 if seed_event.is_empty():return false
 var d:Dictionary=seed_event.details
 if d.get("crop")!="maize_lamuru" or float(d.get("area_m2",-1))!=8. or d.get("seed_item")!="maize_grain_seed" or int(d.get("seed_qty_base",-1))!=20:return false
 var seed_debit:Dictionary=director.goods.transactions.get(str(seed_event.event_id)+":seed",{})
 if seed_debit.get("kind")!="consume" or seed_debit.get("details",{}).get("zone")!="house-carried" or seed_debit.get("details",{}).get("item_id")!="maize_grain_seed" or int(seed_debit.get("details",{}).get("qty_base",-1))!=20:return false
 if q.ended:
  if harvests.size()!=1:return false
  var h:Dictionary=harvests[0].details
  var rec:Dictionary=h.crop_receipt
  if rec.get("method")!="manual" or director.crops.receipts.get(rec.get("event_id",""),{})!=rec or h.get("destination")!="field-maize-159-118" or not director.goods.transactions.has(str(harvests[0].event_id)+":deposit"):return false
 elif not harvests.is_empty() or (seconds>0. and director.crops.stage(MAIZE)!="harvestable"):return false
 var event_id:="s8-migrate:"+MAIZE
 if director.events.has(event_id) or director.events.has(event_id+":work"):return false
 director._public_event(event_id,"physical_sow",{"physical_id":MAIZE,"cycle_uid":MAIZE,"index":1,"crop":"maize_lamuru","area_m2":8.,"canonical_event":seed_event.event_id,"previous_cycle":{},"legacy_alias":true,"initial_soil":65.,"initial_pond":0.,"initial_nutrients":[3.,1.2,3.]})
 if seconds>0. and not q.ended:director._public_event(event_id+":work","physical_work",{"physical_id":MAIZE,"cycle_uid":MAIZE,"seconds":minf(240.,seconds),"method":"manual","legacy_work":true})
 return validate_history()
func prep_worked(uid:String)->float:
 var total:float=0.
 for ev in director.events.values():
  if ev.get("kind")=="physical_prep_work" and ev.get("details",{}).get("cycle_uid")==uid:total+=float(ev.details.seconds)
 return total
func prep_work(tx:String,physical_id:String,seconds:float)->Dictionary:
 var uid:=active(physical_id);var q:=active_record(physical_id)
 if tx.is_empty() or director.events.has(tx) or not is_finite(seconds) or seconds<=0. or q.is_empty() or not q.ended or prepared(uid):return fail("preparation work unavailable")
 var remaining:=maxf(0.,float(q.area)*3600./MANUAL_M2_H-prep_worked(uid))
 if remaining<.00001:return fail("preparation work complete")
 return director._public_event(tx,"physical_prep_work",{"physical_id":physical_id,"cycle_uid":uid,"seconds":minf(seconds,remaining)})
