extends RefCounted
## ELY S1 actual ERA5 historical replay, fixed 18-byte/hour metadata. No network.
const SOURCE:= "ECMWF ERA5 reanalysis via Open-Meteo, 2020-2024; historical replay, not a forecast"
const SOURCE_BANK:= "res://assets/climate-s1/era5-rasau-jaya-2020-2024.le18"
const SOURCE_GUARD:= "res://assets/climate-s1/era5-rasau-jaya-2025-guard.json"
const BANK_SHA:= "670729451f343a3de9d0e951ddc36d3ae06508ce60818d73650621f36bee6e70"
const GUARD_SHA:= "98b8a0b92e21f88d13295377ce6ea7ef4df0dacbdc8c095c09e97abc382c4730"
const RECORD_BYTES:=18
const ROWS:=43848
const START_LOCAL_UNIX:=1577836800 # nominal local time Jan 1 2020 00:00; do not add UTC+7 twice.
const END_GUARD_LOCAL_UNIX:=1735689600 # Jan 1 2025 00:00
const FIELDS := ["temperature_2m","relative_humidity_2m","rain","cloud_cover","wind_speed_10m","wind_direction_10m","wind_gusts_10m","shortwave_radiation","pressure_msl"]
const SCALES := [10.0,1.0,10.0,1.0,100.0,1.0,100.0,1.0,10.0]
var bank:PackedByteArray
var guard:Dictionary={}
var initialized:bool=false
var error_message:String=""
var year_cache:Dictionary={} # cache seed/year, does not affect result

func initialize(bank_path:String=SOURCE_BANK, guard_path:String=SOURCE_GUARD)->bool:
	initialized=false
	error_message=""
	if FileAccess.get_sha256(bank_path)!=BANK_SHA or FileAccess.get_sha256(guard_path)!=GUARD_SHA:
		error_message="Climate asset SHA256 mismatch or missing file";return false
	bank=FileAccess.get_file_as_bytes(bank_path)
	if bank.size()!=ROWS*RECORD_BYTES:
		error_message="Climate asset byte length does not match schema";return false
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(guard_path))
	if not parsed is Dictionary:
		error_message="Guard JSON parse failed";return false
	var src:Dictionary=parsed
	if float(src.get("latitude",0))!=-.25 or float(src.get("longitude",0))!=109.25 or int(src.get("utc_offset_seconds",0))!=25200:
		error_message="Guard source grid or timezone mismatch";return false
	var hourly:Dictionary=src.get("hourly",{})
	if hourly.get("time",[]).size()!=24 or hourly.time[0]!="2025-01-01T00:00":
		error_message="Guard source date mismatch";return false
	for key in FIELDS:
		var values:Array=hourly.get(key,[])
		if values.size()!=24 or not is_finite(float(values[0])):
			error_message="Guard missing or invalid field: "+key;return false
		guard[key]=float(values[0])
	initialized=true
	return true

static func leap_year(y:int)->bool:
	return y%4==0 and (y%100!=0 or y%400==0)

func source_year(y:int,seed:int)->int:
	if y>=2020 and y<=2024:return y
	var cache_key:="%d|%d"%[seed,y]
	if year_cache.has(cache_key):return int(year_cache[cache_key])
	var years:Array=[2020,2024] if leap_year(y) else [2021,2022,2023]
	var digest:PackedByteArray=("ely-era5-v1|%d|%d"%[seed,y]).sha256_buffer()
	var result:int=years[digest.decode_u32(0)%years.size()]
	year_cache[cache_key]=result
	return result

func source_index(nominal_local_unix:float,seed:int)->Dictionary:
	if not is_finite(nominal_local_unix):return {}
	var hour:int=floori(nominal_local_unix/3600.0)*3600
	var date:Dictionary=Time.get_datetime_dict_from_unix_time(hour)
	var original_year:int=int(date.year)
	date.year=source_year(original_year,seed)
	var src_unix:int=Time.get_unix_time_from_datetime_dict(date)
	var i:int=floori(float(src_unix-START_LOCAL_UNIX)/3600.0)
	if i<0 or i>=ROWS:return {}
	return {"index":i,"source_local_unix":src_unix,"game_year":original_year,"source_year":date.year}

func row(i:int)->Dictionary:
	if not initialized:return {}
	if i==ROWS:return guard.duplicate()
	if i<0 or i>=ROWS:return {}
	var pos:=i*RECORD_BYTES
	var result:Dictionary={}
	for field in range(FIELDS.size()):
		var raw:int=bank.decode_s16(pos+field*2) if field==0 else bank.decode_u16(pos+field*2)
		result[FIELDS[field]]=float(raw)/float(SCALES[field])
	return result

static func wind_to(speed:float,from_deg:float)->Vector2:
	var theta:=deg_to_rad(from_deg)
	return Vector2(-sin(theta)*speed,cos(theta)*speed) # x east, y south; Godot world z south

func sample(nominal_local_unix:float, seed:int=0)->Dictionary:
	## Clock contract: caller passes nominal local Unix (UTC interpreted as civil UTC+7), not real time.
	if not initialized:return {}
	var si:=source_index(nominal_local_unix,seed)
	var next_hour:float=float(floori(nominal_local_unix/3600.0)+1)*3600.0
	var ni:=source_index(next_hour,seed)
	if si.is_empty() or ni.is_empty():return {}
	var i:int=si.index;var j:int=ni.index
	var a:=row(i);var b:=row(j);var ending:=row(i+1)
	var f:=fposmod(nominal_local_unix,3600.0)/3600.0
	var wind:=wind_to(float(a.wind_speed_10m),float(a.wind_direction_10m)).lerp(wind_to(float(b.wind_speed_10m),float(b.wind_direction_10m)),f)
	var speed:=wind.length()
	var valid_bearing:=speed>1.0e-8
	var bearing:float=fposmod(rad_to_deg(atan2(-wind.x,wind.y)),360.0) if valid_bearing else 0.0
	var rain_rate:float=float(ending.rain)
	var cloud:=lerpf(float(a.cloud_cover),float(b.cloud_cover),f)
	return {
		"source": SOURCE,"timezone":"Asia/Pontianak","utc_offset_seconds":25200,
		"replay_policy":"ely-era5-v1", "model_grid_latitude":-.25,"model_grid_longitude":109.25,
		"nominal_local_unix":nominal_local_unix,"source_local_unix":si.source_local_unix,"next_source_local_unix":ni.source_local_unix,
		"source_index":i,"next_source_index":j,"seed":seed,"replay":si.game_year!=si.source_year,
		"source_year_splice":j!=i+1,"rain_guard_used":i+1==ROWS,
		"temperature_c":lerpf(float(a.temperature_2m),float(b.temperature_2m),f),
		"relative_humidity_pct":lerpf(float(a.relative_humidity_2m),float(b.relative_humidity_2m),f),
		"cloud_cover_pct":cloud,"pressure_hpa":lerpf(float(a.pressure_msl),float(b.pressure_msl),f),
		"rain_mm_per_hr":rain_rate,"rain_mm_per_game_second":rain_rate/3600.0,
		"wind_speed_mps":speed,"wind_from_direction_deg":bearing,"wind_direction_valid":valid_bearing,
		"wind_to_east_mps":wind.x,"wind_to_south_mps":wind.y,
		"gust_mps":float(ending.wind_gusts_10m), # actual preceding-hour maximum, NOT sustained speed
		"solar_wm2":float(ending.shortwave_radiation), # actual preceding-hour mean
		# Legacy renderer compatibility visuals, explicitly normalized artistic mappings only:
		"cloud":clampf(cloud/100.0,0.0,1.0),
		"rain":clampf(1.0-exp(-rain_rate/2.5),0.0,1.0),
		"wind":clampf(speed/6.0,0.0,1.0),
		"wetness":clampf(1.0-exp(-rain_rate/3.0),0.0,1.0), # instantaneous wetting target, NOT measured wetness or soil moisture
		"wetness_is_visual_target_only":true
	}

func integrate_rain(start_local_unix:float,end_local_unix:float,seed:int=0)->float:
	## Conserves actual hourly mm if a frame/time skip crosses an hour boundary.
	## Caller may cap per-tick work, but should preserve accumulated simulated elapsed time.
	if not initialized or not is_finite(start_local_unix) or not is_finite(end_local_unix) or end_local_unix<start_local_unix:return -1.0
	var t:=start_local_unix;var amount:=0.0
	while t<end_local_unix:
		var next_hour:float=float(floori(t/3600.0)+1)*3600.0
		var stop:=minf(next_hour,end_local_unix)
		var si:=source_index(t,seed)
		if si.is_empty() or stop<=t:return -1.0
		amount+=float(row(int(si.index)+1).rain)*(stop-t)/3600.0
		t=stop
	return amount
