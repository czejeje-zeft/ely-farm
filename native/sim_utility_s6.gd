extends RefCounted
class_name SimUtilityS6
## Provisional GAME utility parameters, not a real electrical/plumbing or
## drinking-water treatment design. Same S1 clock and S4 goods ledger.
## Raw rain is not potable. Treatment is a bounded abstract machine event.
var climate
var goods
var profile:Dictionary={}
var last_game_ms:int=-1
var battery_wh:int=0
var raw_ml:int=0
var energy_generated_wh:int=0
var energy_spill_wh:int=0
var energy_used_wh:int=0
var rain_captured_ml:int=0
var rain_overflow_ml:int=0
var treated_ml:int=0
var solar_fraction:float=0.
var rain_fraction:float=0.
var events:Dictionary={}
const GAME_MAX_SKIP_MS:int=31622400000
func valid_profile(p:Dictionary)->bool:
 for key in ["pv_area_m2","pv_efficiency","system_derate","inverter_w","roof_catchment_m2","rain_capture_efficiency","treatment_wh_per_ml"]:
  if not p.has(key) or not is_finite(float(p[key])) or float(p[key])<0.:return false
 if float(p.pv_efficiency)>1. or float(p.system_derate)>1. or float(p.rain_capture_efficiency)>1.:return false
 if not p.has("battery_capacity_wh") or not p.has("raw_tank_capacity_ml") or int(p.battery_capacity_wh)<0 or int(p.raw_tank_capacity_ml)<0:return false
 return float(p.pv_area_m2)<=100000. and float(p.roof_catchment_m2)<=100000. and float(p.inverter_w)<=10000000. and float(p.treatment_wh_per_ml)<=1.
func setup(shared_climate,shared_goods,calibration:Dictionary)->bool:
 if last_game_ms!=-1 or shared_climate==null or not shared_climate.source_ready or shared_goods==null or not shared_goods.catalog.has("water-potable") or not valid_profile(calibration):return false
 climate=shared_climate;goods=shared_goods;profile=calibration.duplicate(true);last_game_ms=climate.clock.game_ms
 return true
func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func process_receipt(r:Dictionary)->Dictionary:
 if int(r.get("to_ms",-1))==last_game_ms:return {"ok":true,"duplicate":true}
 var start_ms:int=int(r.get("from_ms",-1));var end_ms:int=int(r.get("to_ms",-1))
 if start_ms!=last_game_ms or end_ms<start_ms or end_ms!=climate.clock.game_ms or end_ms-start_ms>GAME_MAX_SKIP_MS:return fail("noncontiguous utility receipt or unsupported skip")
 var start:float=float(climate.clock.start_local_unix)+float(start_ms)/1000.
 var stop:float=float(climate.clock.start_local_unix)+float(end_ms)/1000.
 var t:float=start;var solar:float=solar_fraction
 while t<stop:
  var e:float=minf(stop,float(floori(t/3600.)+1)*3600.)
  var sample:Dictionary=climate.history.sample((t+e)*.5,climate.seed_value)
  if not sample.has("solar_wm2") or e<=t:return fail("missing actual source irradiation")
  var watts:float=clampf(float(sample.solar_wm2)*float(profile.pv_area_m2)*float(profile.pv_efficiency)*float(profile.system_derate),0.,float(profile.inverter_w))
  solar+=watts*(e-t)/3600.;t=e
 var mm:float=climate.history.integrate_rain(start,stop,climate.seed_value)
 if mm<0. or not is_finite(mm):return fail("missing actual source rain")
 var rain:float=rain_fraction+mm*float(profile.roof_catchment_m2)*float(profile.rain_capture_efficiency)*1000.
 var made:int=floori(solar+1e-9);var captured:int=floori(rain+1e-9)
 solar_fraction=maxf(0.,solar-float(made));rain_fraction=maxf(0.,rain-float(captured))
 energy_generated_wh+=made;rain_captured_ml+=captured
 var to_battery:int=mini(made,int(profile.battery_capacity_wh)-battery_wh)
 var to_tank:int=mini(captured,int(profile.raw_tank_capacity_ml)-raw_ml)
 battery_wh+=to_battery;energy_spill_wh+=made-to_battery;raw_ml+=to_tank;rain_overflow_ml+=captured-to_tank;last_game_ms=end_ms
 assert(mass_balanced())
 return {"ok":true,"generated_wh":made,"captured_ml":captured,"rain_mm":mm,"battery_wh":battery_wh,"raw_ml":raw_ml}
func consume_electricity(tx:String,wh:int,reason:String)->Dictionary:
 if tx.is_empty() or events.has(tx) or reason.is_empty() or wh<=0 or wh>battery_wh:return fail("unavailable energy or duplicate")
 battery_wh-=wh;energy_used_wh+=wh;events[tx]={"kind":"power","wh":wh,"reason":reason};assert(mass_balanced())
 return {"ok":true,"used_wh":wh}
func treat_water(tx:String,qty_ml:int,destination:String)->Dictionary:
 # This is an abstract gameplay machine, not a physical purification method.
 # Actual station/quality/equipment reach must be validated by authoritative
 # gameplay adapter before invoking. Never directly deposit raw rain.
 if tx.is_empty() or events.has(tx) or not bool(profile.get("abstract_treatment_enabled",false)) or qty_ml<=0 or qty_ml>raw_ml or qty_ml>1000000000:return fail("treatment unavailable, insufficient raw water or duplicate")
 var cost:int=ceili(float(qty_ml)*float(profile.treatment_wh_per_ml))
 if cost>battery_wh:return fail("insufficient electricity")
 var stored:Dictionary=goods.produce("utility:"+tx,destination,"water-potable",qty_ml,climate.clock.local_unix(),"abstract game drinking-water treatment")
 if not stored.ok:return stored
 raw_ml-=qty_ml;treated_ml+=qty_ml;battery_wh-=cost;energy_used_wh+=cost
 events[tx]={"kind":"treated_water","qty_ml":qty_ml,"wh":cost,"destination":destination,"stock":stored.duplicate(true)}
 assert(mass_balanced());return {"ok":true,"qty_ml":qty_ml,"wh":cost,"stock":stored}
func mass_balanced()->bool:
 return battery_wh>=0 and battery_wh<=int(profile.battery_capacity_wh) and raw_ml>=0 and raw_ml<=int(profile.raw_tank_capacity_ml) and energy_generated_wh==battery_wh+energy_spill_wh+energy_used_wh and rain_captured_ml==raw_ml+rain_overflow_ml+treated_ml
func state()->Dictionary:
 return {"version":1,"profile":profile.duplicate(true),"last_game_ms":last_game_ms,"battery_wh":battery_wh,"raw_ml":raw_ml,"energy_generated_wh":energy_generated_wh,"energy_spill_wh":energy_spill_wh,"energy_used_wh":energy_used_wh,"rain_captured_ml":rain_captured_ml,"rain_overflow_ml":rain_overflow_ml,"treated_ml":treated_ml,"solar_fraction":solar_fraction,"rain_fraction":rain_fraction,"events":events.duplicate(true)}
func restore(s:Dictionary)->bool:
 if int(s.get("version",0))!=1 or int(s.get("last_game_ms",-1))!=climate.clock.game_ms or not s.get("profile") is Dictionary or not valid_profile(s.profile) or not s.get("events") is Dictionary:return false
 for k in profile:
  if not s.profile.has(k) or s.profile[k]!=profile[k]:return false
 for key in ["battery_wh","raw_ml","energy_generated_wh","energy_spill_wh","energy_used_wh","rain_captured_ml","rain_overflow_ml","treated_ml"]:
  var n:float=float(s.get(key,-1))
  if not is_finite(n) or n<0. or floor(n)!=n or n>100000000000000.:return false
 for key in ["solar_fraction","rain_fraction"]:
  var f:float=float(s.get(key,-1.))
  if not is_finite(f) or f<0. or f>=1.000001:return false
 var used:int=0;var treated:int=0
 for tx in s.events:
  if str(tx).is_empty() or not s.events[tx] is Dictionary:return false
  var ev:Dictionary=s.events[tx];var wh:float=float(ev.get("wh",-1))
  if not is_finite(wh) or wh<0. or floor(wh)!=wh or wh>100000000000000.:return false
  used+=int(wh)
  if ev.get("kind")=="power":
   if wh<=0. or str(ev.get("reason","")).is_empty():return false
  elif ev.get("kind")=="treated_water":
   var qty:float=float(ev.get("qty_ml",-1));var dst:String=str(ev.get("destination",""))
   if not is_finite(qty) or qty<=0. or qty>1000000000. or floor(qty)!=qty or not goods.zones.has(dst):return false
   var actual:Dictionary=goods.transactions.get("utility:"+str(tx),{})
   var d:Dictionary=actual.get("details",{})
   if actual.get("kind")!="production" or d.get("zone")!=dst or d.get("item_id")!="water-potable" or int(d.get("qty_base",-1))!=int(qty):return false
   treated+=int(qty)
  else:return false
 if used!=int(s.energy_used_wh) or treated!=int(s.treated_ml):return false
 if int(s.battery_wh)>int(profile.battery_capacity_wh) or int(s.raw_ml)>int(profile.raw_tank_capacity_ml) or int(s.energy_generated_wh)!=int(s.battery_wh)+int(s.energy_spill_wh)+int(s.energy_used_wh) or int(s.rain_captured_ml)!=int(s.raw_ml)+int(s.rain_overflow_ml)+int(s.treated_ml):return false
 last_game_ms=int(s.last_game_ms);battery_wh=int(s.battery_wh);raw_ml=int(s.raw_ml);energy_generated_wh=int(s.energy_generated_wh);energy_spill_wh=int(s.energy_spill_wh);energy_used_wh=int(s.energy_used_wh);rain_captured_ml=int(s.rain_captured_ml);rain_overflow_ml=int(s.rain_overflow_ml);treated_ml=int(s.treated_ml);solar_fraction=float(s.solar_fraction);rain_fraction=float(s.rain_fraction);events=s.events.duplicate(true)
 return mass_balanced()
