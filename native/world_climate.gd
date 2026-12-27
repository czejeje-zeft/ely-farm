extends RefCounted
class_name WorldClimate
## Deterministic tropical estate time and weather progression.
## Independent state; no filesystem writes or frame-dependent RNG.
const MINUTES_PER_DAY:=1440.0
const WEATHER_PERIOD:=180.0
const TRANSITION_MINUTES:=28.0
const GAME_MINUTES_PER_SECOND:=0.8
const DEFAULT_MINUTE:=390.0
var absolute_minute:float=DEFAULT_MINUTE
var seed_value:int=149217
var running:bool=true

func advance(real_seconds:float)->void:
	if running and is_finite(real_seconds) and real_seconds>0.0:
		absolute_minute+=minf(real_seconds,1.0)*GAME_MINUTES_PER_SECOND

func advance_minutes(minutes:float)->void:
	if is_finite(minutes) and minutes>=0.0: absolute_minute+=minutes

func state()->Dictionary:
	return {"version":1,"absolute_minute":absolute_minute,"seed":seed_value}

func restore(data:Dictionary)->bool:
	if int(data.get("version",0))!=1:return false
	var minute:float=float(data.get("absolute_minute",DEFAULT_MINUTE))
	var seed_num:int=int(data.get("seed",149217))
	if not is_finite(minute) or minute<0.0 or minute>1.0e10 or seed_num<1 or seed_num>2147483646:return false
	absolute_minute=minute;seed_value=seed_num
	return true

func time_label()->String:
	var minute:=int(fposmod(absolute_minute,MINUTES_PER_DAY))
	return "%02d:%02d"%[minute/60,minute%60]

func sample_for_period(period:int)->int:
	# stable, deterministic integer PRNG keyed by period, not wall time.
	var value:int=(seed_value*1103515245 + period*1234577 + 12345)&0x7fffffff
	value=((value^(value>>13))*1274126177)&0x7fffffff
	value=(value^(value>>16))&0x7fffffff
	var roll:float=float(value)/2147483647.0
	# Climate game design probabilities; not a real meteorological forecast.
	if roll<.25:return 2 # rain
	if roll<.62:return 1 # cloudy
	return 0 # clear

func condition(code:int)->Vector3:
	match code:
		2:return Vector3(.98,.95,.82) # clouds, rain, wetness
		1:return Vector3(.65,0.0,.17)
	return Vector3(.16,0.0,.04)

func weather_at(minute:float)->Vector3:
	var block:=floori(minute/WEATHER_PERIOD)
	var fraction:=smoothstep(0.0,TRANSITION_MINUTES,fposmod(minute,WEATHER_PERIOD))
	return condition(sample_for_period(block-1)).lerp(condition(sample_for_period(block)),fraction)

func sun_elevation(minute:float)->float:
	# Equatorial approximation, sun at horizon 06:00 and 18:00.
	return sin((fposmod(minute,MINUTES_PER_DAY)-360.0)/720.0*PI)*PI*.48

func sample()->Dictionary:
	var minute:=fposmod(absolute_minute,MINUTES_PER_DAY)
	var elevation:=sun_elevation(absolute_minute)
	var daylight:=smoothstep(-.13,.24,elevation)
	var twilight:=1.0-smoothstep(0.0,.42,absf(elevation))
	var weather:=weather_at(absolute_minute)
	return {"day":floori(absolute_minute/MINUTES_PER_DAY)+1,"minute":minute,"time":time_label(),"elevation":elevation,"daylight":daylight,"twilight":twilight,"cloud":weather.x,"rain":weather.y,"wetness":weather.z,"wind":.16+weather.x*.55+weather.y*.24}
