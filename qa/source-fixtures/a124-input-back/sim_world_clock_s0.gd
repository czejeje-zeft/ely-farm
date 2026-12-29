extends RefCounted
class_name SimWorldClockS0
## Independent simulation calendar for local estate time. The nominal Gregorian
## timestamps are game-local WIB (UTC+7), not computer wall-clock/GPS.
const GAME_SECONDS_PER_REAL_SECOND:float=10.0
const MAX_ELAPSED_MS:int=3155760000000 # 100 years, bound save validation
const DEFAULT_START:Dictionary={"year":2027,"month":1,"day":1,"hour":6,"minute":30,"second":0}
const MONTH_NAMES:Array[String]=["","Jan","Feb","Mar","Apr","Mei","Jun","Jul","Agu","Sep","Okt","Nov","Des"]
const WEEKDAY_NAMES:Array[String]=["Minggu","Senin","Selasa","Rabu","Kamis","Jumat","Sabtu"]
var start_local_unix:int=0
var game_ms:int=0
var fractional_ms:float=0.0
var paused:bool=false
func _init()->void:
 reset(DEFAULT_START)
func reset(local_date:Dictionary)->bool:
 var stamp:int=int(Time.get_unix_time_from_datetime_dict(local_date))
 var check:Dictionary=Time.get_datetime_dict_from_unix_time(stamp)
 for key in ["year","month","day","hour","minute","second"]:
  if not local_date.has(key) or int(local_date[key])!=int(check[key]):return false
 if int(check.year)<1900 or int(check.year)>2200:return false
 start_local_unix=stamp;game_ms=0;fractional_ms=0.0;paused=false
 return true
func set_paused(value:bool)->void:paused=value
func local_unix()->int:return start_local_unix+floori(float(game_ms)/1000.0)
func calendar()->Dictionary:
 var date:Dictionary=Time.get_datetime_dict_from_unix_time(local_unix())
 date["timezone"]="WIB (UTC+7)"
 date["game_seconds"]=floori(float(game_ms)/1000.0)
 return date
func clock_label()->String:
 var d:=calendar();return "%02d:%02d"%[d.hour,d.minute]
func calendar_label()->String:
 var d:=calendar();return "%s, %02d %s %04d | %s WIB"%[WEEKDAY_NAMES[int(d.weekday)],d.day,MONTH_NAMES[int(d.month)],d.year,clock_label()]
func receipt(before_ms:int)->Dictionary:
 var before_unix:int=start_local_unix+floori(float(before_ms)/1000.0)
 var after_unix:int=local_unix()
 return {"from_ms":before_ms,"to_ms":game_ms,"elapsed_game_ms":game_ms-before_ms,"from_local_unix":before_unix,"to_local_unix":after_unix,"minutes_crossed":floori(float(after_unix)/60.)-floori(float(before_unix)/60.),"hours_crossed":floori(float(after_unix)/3600.)-floori(float(before_unix)/3600.),"days_crossed":floori(float(after_unix)/86400.)-floori(float(before_unix)/86400.)}
func advance_real_seconds(seconds:float)->Dictionary:
 var before:int=game_ms
 if paused or not is_finite(seconds) or seconds<=0.0:return receipt(before)
 return advance_game_seconds(seconds*GAME_SECONDS_PER_REAL_SECOND)
func advance_game_seconds(seconds:float)->Dictionary:
 # Explicit sleep/rest event uses this path; caller must process the receipt
 # in the same simulation pipeline as ordinary elapsed gameplay.
 var before:int=game_ms
 if not is_finite(seconds) or seconds<=0.0:return receipt(before)
 var scaled:float=minf(seconds*1000.0+fractional_ms,float(MAX_ELAPSED_MS-game_ms))
 var add_ms:int=floori(scaled+1e-7)
 game_ms+=add_ms;fractional_ms=clampf(scaled-float(add_ms),0.0,0.999999999)
 return receipt(before)
func state()->Dictionary:
 return {"version":1,"start_local_unix":start_local_unix,"elapsed_game_ms":game_ms,"fractional_game_ms":fractional_ms,"paused":paused,"real_to_game":GAME_SECONDS_PER_REAL_SECOND}
func restore(s:Dictionary)->bool:
 if int(s.get("version",0))!=1 or float(s.get("real_to_game",0))!=GAME_SECONDS_PER_REAL_SECOND:return false
 var elapsed:float=float(s.get("elapsed_game_ms",-1));var fraction:float=float(s.get("fractional_game_ms",-1));var stamp:float=float(s.get("start_local_unix",0))
 if not is_finite(elapsed) or elapsed<0.0 or elapsed>MAX_ELAPSED_MS or floor(elapsed)!=elapsed:return false
 if not is_finite(fraction) or fraction<0.0 or fraction>=1.0 or not is_finite(stamp) or floor(stamp)!=stamp:return false
 var date:Dictionary=Time.get_datetime_dict_from_unix_time(int(stamp));if int(date.year)<1900 or int(date.year)>2200:return false
 start_local_unix=int(stamp);game_ms=int(elapsed);fractional_ms=fraction;paused=bool(s.get("paused",false));return true
