extends WorldClimate
class_name SimWorldClimateAdapterS1
## Successor-only compatibility adapter. WorldClimate's legacy public fields
## remain usable by existing solar/sky/lighting, but S0 owns real 1:10 time.
const S0=preload("res://sim_world_clock_s0.gd")
const S1=preload("res://sim_historical_climate_s1.gd")
var clock:S0=S0.new()
var history:S1=S1.new()
var last_receipt:Dictionary={}
var accumulated_rain_mm:float=0.
var source_ready:bool=false
# Optional visual-only transform; no new preload or change to old clock.
var visual_sample_transform:Callable=Callable()
# Opt-in exclusive physics handoff; normal A124 frame clock untouched unless
# an actual commissioned field controller claims the same adapter instance.
var physics_owner:WeakRef
func claim_physics_clock(owner:Node)->bool:
 if not is_instance_valid(owner) or (physics_owner!=null and is_instance_valid(physics_owner.get_ref())):return false
 physics_owner=weakref(owner);return true
func release_physics_clock(owner:Node)->bool:
 if physics_owner==null or physics_owner.get_ref()!=owner:return false
 physics_owner=null;return true
func advance_owned(owner:Node,real_seconds:float)->bool:
 if physics_owner==null or physics_owner.get_ref()!=owner or not Engine.is_in_physics_frame() or not is_finite(real_seconds) or real_seconds<=0. or real_seconds>.1:return false
 _advance_real(real_seconds);return true
const NOMINAL_START={"year":2027,"month":1,"day":1,"hour":0,"minute":0,"second":0}
func initialize(legacy:Dictionary)->bool:
 source_ready=history.initialize()
 if not source_ready:return false
 return restore(legacy)
func _sync()->void:
 absolute_minute=float(clock.game_ms)/60000.0
func precise_local_unix()->float:
 return float(clock.start_local_unix)+(float(clock.game_ms)+clock.fractional_ms)/1000.0
func _record(before:float,r:Dictionary)->void:
 last_receipt=r.duplicate(true)
 var after:=precise_local_unix()
 var mm:float=history.integrate_rain(before,after,seed_value) if source_ready and after>before else 0.
 last_receipt["rain_mm"]=mm
 accumulated_rain_mm+=mm
 _sync()
func advance(real_seconds:float)->void:
 if physics_owner!=null and is_instance_valid(physics_owner.get_ref()):return
 _advance_real(real_seconds)
func _advance_real(real_seconds:float)->void:
 clock.set_paused(not running)
 var before:=precise_local_unix()
 var r:Dictionary=clock.advance_real_seconds(real_seconds)
 _record(before,r)
func advance_minutes(minutes:float)->void:
 # Explicit sleep/time jump excluded while an active machine owns real ticks.
 if physics_owner!=null and is_instance_valid(physics_owner.get_ref()):return
 if not is_finite(minutes) or minutes<0.:return
 var before:=precise_local_unix()
 var r:Dictionary=clock.advance_game_seconds(minutes*60.)
 _record(before,r)
func state()->Dictionary:
 return {"version":1,"absolute_minute":absolute_minute,"seed":seed_value,"clock_s0":clock.state(),"rain_accumulated_mm":accumulated_rain_mm,"historical_replay":true}
func restore(data:Dictionary)->bool:
 # Legacy estate save validator still reads version 1 absolute minute/seed.
 if not super.restore(data):return false
 if data.has("clock_s0"):
  if not clock.restore(data.clock_s0):return false
 else:
  if not clock.reset(NOMINAL_START):return false
  clock.advance_game_seconds(absolute_minute*60.)
 var prior:float=float(data.get("rain_accumulated_mm",0.))
 if not is_finite(prior) or prior<0.:return false
 accumulated_rain_mm=prior;_sync();last_receipt={}
 return true
func time_label()->String:return clock.clock_label()
func sample()->Dictionary:
 var base:Dictionary=super.sample()
 if not source_ready:return base
 var hist:Dictionary=history.sample(precise_local_unix(),seed_value)
 base.merge(hist,true)
 base["source_year"]=Time.get_datetime_dict_from_unix_time(int(hist.source_local_unix)).year
 base["day"]=floori(absolute_minute/MINUTES_PER_DAY)+1
 base["minute"]=fposmod(absolute_minute,MINUTES_PER_DAY)
 base["time"]=clock.clock_label()
 base["calendar"]=clock.calendar()
 base["calendar_label"]=clock.calendar_label()
 base["rain_accumulated_mm"]=accumulated_rain_mm
 return visual_sample_transform.call(base) if visual_sample_transform.is_valid() else base
