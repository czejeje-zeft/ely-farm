extends SceneTree
const Climate=preload("res://world_climate.gd")
func _initialize()->void:
	var a:=Climate.new()
	var b:=Climate.new()
	a.advance_minutes(24.0)
	for i in range(30):b.advance(1.0)
	assert(absf(a.absolute_minute-b.absolute_minute)<.00001)
	assert(a.sample()["time"]==b.sample()["time"])
	assert(a.weather_at(a.absolute_minute).distance_to(b.weather_at(b.absolute_minute))<.00001)
	var frozen:=a.absolute_minute
	a.running=false;a.advance(1.0)
	assert(a.absolute_minute==frozen)
	a.running=true
	assert(not a.restore({"version":999}))
	assert(not a.restore({"version":1,"absolute_minute":-1.0,"seed":3}))
	a.absolute_minute=719.9
	assert(a.sample()["daylight"]>.99)
	a.absolute_minute=1439.9
	assert(a.sample()["daylight"]<.01)
	a.advance_minutes(.2)
	assert(a.sample()["day"]==2)
	var saved:Dictionary=JSON.parse_string(JSON.stringify(a.state()))
	assert(b.restore(saved))
	assert(absf(a.absolute_minute-b.absolute_minute)<.00001 and a.seed_value==b.seed_value)
	assert(a.sample()["day"]==b.sample()["day"] and a.sample()["time"]==b.sample()["time"])
	assert(a.weather_at(a.absolute_minute).distance_to(b.weather_at(b.absolute_minute))<.00001)
	var states:Dictionary={}
	var largest_transition:=0.0
	for i in range(120):
		var m:=float(i)*Climate.WEATHER_PERIOD
		var x:=a.weather_at(m-.001);var y:=a.weather_at(m+.001)
		largest_transition=maxf(largest_transition,x.distance_to(y))
		assert(x.distance_to(y)<.002, "weather discontinuity")
		states[a.sample_for_period(i)]=true
	assert(states.size()==3)
	print("CLIMATE_STATE_TEST_OK deterministic time, pause, day rollover, persistence, clear/cloud/rain, transition continuity=",largest_transition)
	quit(0)
