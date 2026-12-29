extends RefCounted
class_name SimCropGrowthS2
## Independent S0 receipt-driven crop-cell reference, no scene or clock ownership.
const PROFILE_PATH="res://simulation/crop_profiles_s2.json"
var profiles:Dictionary={}
var plots:Dictionary={}
var receipts:Dictionary={}
func setup()->bool:
 var source=JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
 if typeof(source)!=TYPE_DICTIONARY:return false
 for p in source.get("profiles",[]):profiles[p.id]=p
 return profiles.size()==11
func sow(id:String,crop:String,area:float,local_unix:int,greenhouse:bool=false,nutrients:Array=[20.0,10.0,20.0])->bool:
 if id.is_empty() or plots.has(id) or not profiles.has(crop) or area<=0.0 or not is_finite(area) or nutrients.size()!=3:return false
 for n in nutrients:
  if not is_finite(float(n)) or float(n)<0.:return false
 # Partial sowing day excluded. First complete local day starts next midnight.
 var day:int=floori(float(local_unix)/86400.)
 plots[id]={"id":id,"crop":crop,"area":area,"seed_day":day,"last_day":day,"greenhouse":greenhouse,"soil":65.0,"pond":0.0,"capacity":100.0,"nutrients":nutrients.duplicate(),"dev":0.0,"product":0.0,"residue":0.0,"cycle":0,"pick":0,"ended":false,"produced":0.0,"harvested":0.0}
 return true
func horizon(q:Dictionary,p:Dictionary)->float:
 if p.mode=="picking":return float(p.first_day)+(float(p.picks)-1.0)*float(p.interval)
 if p.mode=="regrowth" and int(q.cycle)>0:return float(p.interval)
 return float(p.first_day)
func target(q:Dictionary,p:Dictionary)->float:return float(p.reference_kg_ha)*float(q.area)/10000.0*(1.0-float(p.reference_moisture))
func stage(id:String)->String:
 var q:Dictionary=plots[id];var p:Dictionary=profiles[q.crop]
 if q.ended:return "finished"
 if p.mode=="regrowth" and int(q.cycle)>0:return "regrowth" if float(q.dev)<horizon(q,p) else "harvestable"
 if float(q.dev)>=float(p.first_day):return "harvestable"
 for ph in p.phases:
  if float(q.dev)<float(ph[1]):return str(ph[0])
 return "harvestable"
func aggregate_hours(hours:Array)->Dictionary:
 if hours.size()!=24:return {}
 var rain:float=0.0;var temp:float=0.0;var solar:float=0.0
 for h in hours:
  if not h.has("rain_mm") or not h.has("temp_c") or not h.has("solar_w_m2"):return {}
  var r:float=float(h.rain_mm);var t:float=float(h.temp_c);var s:float=float(h.solar_w_m2)
  if not is_finite(r) or not is_finite(t) or not is_finite(s) or r<0.0 or s<0.0:return {}
  rain+=r;temp+=t;solar+=s
 return {"rain_mm":rain,"temp_c":temp/24.0,"solar_w_m2_mean":solar/24.0}
func process_receipt(receipt:Dictionary,weather_days:Dictionary,irrigation_days:Dictionary={})->Dictionary:
 var from_day:int=floori(float(receipt.from_local_unix)/86400.);var to_day:int=floori(float(receipt.to_local_unix)/86400.)
 if to_day<from_day:return {"ok":false,"reason":"clock backwards"}
 var updated:Array=[]
 var daily:Dictionary={}
 # Validate complete required weather before touching state. Dictionary day keys integer.
 for stamp in range(from_day,to_day):
  for id in plots:
   var q:Dictionary=plots[id]
   if stamp<=int(q.last_day):continue
   if not daily.has(stamp):
    if not weather_days.has(stamp):return {"ok":false,"reason":"missing authoritative hours","day":stamp}
    daily[stamp]=aggregate_hours(weather_days[stamp])
    if daily[stamp].is_empty():return {"ok":false,"reason":"missing authoritative hours","day":stamp}
 # Exactly completed local days; event replay ignored via last_day.
 for stamp in range(from_day,to_day):
  for id in plots:
   var q:Dictionary=plots[id]
   if stamp<=int(q.last_day):continue
   if stamp!=int(q.last_day)+1:return {"ok":false,"reason":"nonsequential day"}
   var w:Dictionary=daily[stamp]
   var irrigation:float=float(irrigation_days.get(stamp,{}).get(id,0.0))
   var r:Dictionary=step_day(q,stamp,w,irrigation)
   if r.is_empty():return {"ok":false,"reason":"invalid day"}
   updated.append(r)
 return {"ok":true,"updates":updated}
func step_day(q:Dictionary,day:int,w:Dictionary,irrigation_l:float=0.0,eto:float=4.0)->Dictionary:
 if irrigation_l<0.0 or not is_finite(irrigation_l) or day!=int(q.last_day)+1:return {}
 var p:Dictionary=profiles[q.crop];var before:float=float(q.soil)+float(q.pond)
 var rain:float=0.0 if q.greenhouse else float(w.rain_mm);var irrig:float=irrigation_l/float(q.area)
 var capacity:float=float(q.capacity);var total:float=before+rain+irrig
 var pond_cap:float=50.0 if p.system=="paddy" and float(q.dev)<float(p.first_day)-10.0 else 0.0
 var runoff:float=maxf(0.0,total-capacity-pond_cap);total-=runoff
 var soil:float=minf(total,capacity);var wet:float=soil/capacity
 var drainage:float=minf(total,1.5 if p.system=="paddy" else maxf(0.0,soil-capacity*0.8)*0.15)
 total-=drainage
 var progress:float=clampf(float(q.dev)/horizon(q,p),0.0,1.0)
 var kc:float=lerpf(float(p.kc[0]),float(p.kc[1]),minf(1.0,progress/0.35)) if progress<0.65 else lerpf(float(p.kc[1]),float(p.kc[2]),(progress-0.65)/0.35)
 var water:float=clampf(wet/float(p.soil_water_target_fraction),0.0,1.0)
 var et:float=minf(total,eto*kc*water);total-=et
 q.soil=minf(total,capacity);q.pond=total-float(q.soil)
 if p.system!="paddy" and runoff>0.0:water*=maxf(0.55,1.0-runoff/160.0)
 var heat:float=clampf((float(w.temp_c)-float(p.temperature_c[0]))/(float(p.temperature_c[1])-float(p.temperature_c[0])) if float(w.temp_c)<float(p.temperature_c[1]) else (float(p.temperature_c[2])-float(w.temp_c))/(float(p.temperature_c[2])-float(p.temperature_c[1])),0.0,1.0)
 var potential:float=target(q,p)/horizon(q,p);var ratio:float=float(p.residue_dm_per_product_dm)
 var before_n:Array=q.nutrients.duplicate();var leach:Array=[];var uptake:Array=[]
 var ns:float=1.0
 for j in range(3):
  var l:float=float(q.nutrients[j])*minf(0.03,drainage*0.001);leach.append(l);q.nutrients[j]=float(q.nutrients[j])-l
  var req:float=potential*(1.0+ratio)*float(p.nutrient_kg_per_t_dm[j])/1000.0
  if req>0.0:ns=minf(ns,float(q.nutrients[j])/req)
 var stress:float=minf(water,minf(heat,ns))
 var d:float=0.0 if q.ended else minf(maxf(0.0,horizon(q,p)-float(q.dev)),0.25+0.75*stress)
 q.dev=float(q.dev)+d
 var product:float=potential*d*stress;var residue:float=product*ratio
 q.product=float(q.product)+product;q.residue=float(q.residue)+residue;q.produced=float(q.produced)+product+residue
 for j in range(3):
  var u:float=minf(float(q.nutrients[j]),(product+residue)*float(p.nutrient_kg_per_t_dm[j])/1000.0);uptake.append(u);q.nutrients[j]=float(q.nutrients[j])-u
 q.last_day=day
 return {"plot":q.id,"day":day,"before":before,"rain":rain,"irrigation":irrig,"runoff":runoff,"drainage":drainage,"et":et,"after":total,"stress":stress,"before_n":before_n,"leach":leach,"uptake":uptake,"after_n":q.nutrients.duplicate()}
func harvest(id:String,tx:String,method:String,work_seconds:float,capacity_m2_h:float,reserve_seed:bool=false)->Dictionary:
 if tx.is_empty() or not plots.has(id):return {"ok":false}
 if receipts.has(tx):
  if receipts[tx].plot_id!=id or receipts[tx].method!=method:return {"ok":false}
  return receipts[tx].duplicate(true)
 var q:Dictionary=plots[id];var p:Dictionary=profiles[q.crop]
 if q.ended or not method in p.harvest_method or not is_finite(work_seconds) or not is_finite(capacity_m2_h) or capacity_m2_h<=0.0 or work_seconds/3600.0*capacity_m2_h+1e-8<float(q.area):return {"ok":false}
 var due:float=horizon(q,p) if p.mode=="regrowth" else float(p.first_day)
 if p.mode=="picking":due+=float(q.pick)*float(p.interval)
 if float(q.dev)+1e-8<due:return {"ok":false}
 var final:bool=p.mode!="picking" or int(q.pick)+1==int(p.picks)
 var prod:float=float(q.product) if final else minf(float(q.product),target(q,p)/float(p.picks))
 var res:float=float(q.residue) if final else 0.0
 var seed:float=prod*float(p.seed_dm_fraction) if reserve_seed else 0.0
 var loss:float=prod*0.03
 var raw:Array=[{"id":p.product,"dm":prod-seed-loss,"moisture":p.harvest_moisture,"trade":true},{"id":"harvest_loss","dm":loss,"moisture":p.harvest_moisture,"trade":false},{"id":str(p.product)+"_seed","dm":seed,"moisture":p.reference_moisture,"trade":false},{"id":p.residue,"dm":res,"moisture":p.residue_moisture,"trade":true}]
 # Integer base units; allocate dry mass by largest remainder.
 var grams:Array=[];var indexes:Array=[];var base:int=0
 for i in range(raw.size()):
  var g:float=float(raw[i].dm)*1000.0;var a:int=floori(g)
  grams.append(a);indexes.append(i);base+=a
 indexes.sort_custom(func(a,b):return float(raw[a].dm)*1000.0-float(grams[a])>float(raw[b].dm)*1000.0-float(grams[b]))
 for i in range(roundi((prod+res)*1000.0)-base):grams[indexes[i]]+=1
 var lots:Array=[]
 for i in range(raw.size()):
  if int(grams[i])<=0:continue
  lots.append({"batch_id":tx+":"+str(i),"item_id":raw[i].id,"qty_base":roundi(float(grams[i])/(1.0-float(raw[i].moisture))),"unit":"g","dry_g":grams[i],"moisture_fraction":raw[i].moisture,"tradable":raw[i].trade})
 var maturity:float=float(q.dev)
 q.product=float(q.product)-prod;q.residue=float(q.residue)-res;q.harvested=float(q.harvested)+prod+res;q.pick=int(q.pick)+1
 if final:
  if p.mode=="regrowth":q.cycle=int(q.cycle)+1;q.dev=0.0;q.pick=0
  else:q.ended=true
 var result:Dictionary={"ok":true,"event_id":tx,"plot_id":id,"crop_id":q.crop,"method":method,"local_day":q.last_day,"maturity":maturity,"quality":"ungraded","lots":lots}
 receipts[tx]=result.duplicate(true);return result
func state()->Dictionary:return {"version":1,"plots":plots.duplicate(true),"receipts":receipts.duplicate(true)}
func restore(s:Dictionary)->bool:
 if int(s.get("version",0))!=1 or typeof(s.get("plots"))!=TYPE_DICTIONARY or typeof(s.get("receipts"))!=TYPE_DICTIONARY:return false
 for id in s.plots:
  var q:Dictionary=s.plots[id]
  if not profiles.has(q.get("crop")) or float(q.get("area",0))<=0.0 or int(q.get("last_day",-1))<int(q.get("seed_day",0)):return false
  for k in ["soil","pond","dev","product","residue","produced","harvested"]:
   if not is_finite(float(q.get(k,-1))) or float(q.get(k,-1))<0.0:return false
 plots=s.plots.duplicate(true);receipts=s.receipts.duplicate(true);return true
