extends SceneTree
const Climate=preload("res://sim_historical_climate_s1.gd")
func fail(message:String)->void:
	push_error(message);quit(1)
func close(a:float,b:float,epsilon:float=0.00001)->bool:return absf(a-b)<=epsilon
func local_unix(s:String)->float:return float(Time.get_unix_time_from_datetime_string(s))
func _initialize()->void:
	var c=Climate.new()
	if not c.initialize():fail(c.error_message);return
	var checked:=0
	for i in range(Climate.ROWS):
		var when:float=Climate.START_LOCAL_UNIX+3600.0*i
		var si:Dictionary=c.source_index(when,0)
		var actual:Dictionary=c.sample(when,0)
		var r:Dictionary=c.row(i)
		if int(si.get("index",-1))!=i or not close(float(actual.temperature_c),float(r.temperature_2m)) or not close(float(actual.rain_mm_per_hr),float(c.row(i+1).rain)):
			fail("Historical row mismatch "+str(i));return
		checked+=1
	for seed in [0,1,42,123456,-1]:
		for year in range(1900,2101):
			var days:Array[String]=["01-01","02-28","03-01","12-31"]
			if Climate.leap_year(year):days.append("02-29")
			for md in days:
				var time:=local_unix("%04d-%sT23:00:00"%[year,md])
				var si:Dictionary=c.source_index(time,seed)
				var source_date:String=Time.get_datetime_string_from_unix_time(int(si.source_local_unix))
				if source_date.substr(5,5)!=md or not source_date.ends_with("23:00:00") or Climate.leap_year(int(si.source_year))!=Climate.leap_year(year):
					fail("Replay calendar mismatch");return
	var proof:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/climate-s1/contract-qa.json"))
	var names:= {"temp_C":"temperature_c","rh_pct":"relative_humidity_pct","cloud_pct":"cloud_cover_pct","pressure_hpa":"pressure_hpa","wind_to_east_ms":"wind_to_east_mps","wind_to_south_ms":"wind_to_south_mps","sustained_wind_ms":"wind_speed_mps","wind_from_deg":"wind_from_direction_deg","rain_mm_per_game_hour":"rain_mm_per_hr","rain_mm_per_game_second":"rain_mm_per_game_second","solar_mean_w_m2":"solar_wm2","preceding_hour_gust_max_ms":"gust_mps"}
	var snapshots:Array=[]
	for expected:Dictionary in proof.sample_records:
		var actual:Dictionary=c.sample(local_unix(expected.local),int(expected.seed))
		for key in names:
			if expected[key]==null:continue
			if not close(float(expected[key]),float(actual[names[key]]),0.00005):
				fail("Reference cross-check "+key+" actual "+str(actual[names[key]])+" expected "+str(expected[key]));return
		for key in ["source_index","next_source_index","replay","source_year_splice","rain_guard_used"]:
			if expected[key]!=actual[key]:fail("Reference metadata mismatch "+key);return
		snapshots.append(actual)
	var t:=local_unix("2020-01-01T12:30:00")
	var boundary:float=c.integrate_rain(t,t+3600.0,42)
	var sum_expected:float=float(c.sample(t,42).rain_mm_per_hr)*0.5+float(c.sample(t+1800.0,42).rain_mm_per_hr)*0.5
	if not close(boundary,sum_expected) or not close(float(c.sample(Climate.END_GUARD_LOCAL_UNIX-1.0,42).rain_mm_per_hr),float(c.row(Climate.ROWS).rain)):
		fail("Rain integration or guard failure");return
	var result:Dictionary={"pass":true,"historical_rows":checked,"replay_years":201,"seeds":5,"reference_sample_count":snapshots.size(),"source_guard":true,"rain_boundary_mm":boundary,"expected_mm":sum_expected,"snapshots":snapshots}
	var f:=FileAccess.open("user://climate-s1-qa.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close()
	print("ELY_CLIMATE_S1_ACTUAL_HEADLESS_PASS ",checked," rows / ",snapshots.size()," cross-language references / rain ",boundary)
	quit(0)
