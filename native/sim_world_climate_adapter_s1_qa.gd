extends Node
const Adapter=preload("res://sim_world_climate_adapter_s1.gd")
const Wet=preload("res://sim_moisture_rate_adapter_s1.gd")
func _ready()->void:
 var c=Adapter.new()
 assert(c.initialize({"version":1,"absolute_minute":600.,"seed":149217}))
 assert(c.time_label()=="10:00" and c.clock.calendar().year==2027)
 var old:float=c.absolute_minute
 var sample0:Dictionary=c.sample();assert(sample0.has("temperature_c") or sample0.has("temperature_2m_c") or sample0.has("temperature_2m"));assert(sample0.has("wind_speed_mps") and sample0.has("source_year"))
 for i in range(3600):c.advance(1./60.)
 assert(absf(c.absolute_minute-old-10.)<.0001 and c.time_label()=="10:10")
 var wet=Wet.new();wet.sim_clock=c;wet.advance(.8,1.);var before:float=wet.saturation;wet.advance(.8,1.);assert(wet.saturation==before)
 c.running=false;c.advance(90.);assert(c.last_receipt.elapsed_game_ms==0 and c.time_label()=="10:10")
 c.running=true;c.advance_minutes(480.);assert(c.time_label()=="18:10" and c.last_receipt.hours_crossed==8)
 var c2=Adapter.new();assert(c2.initialize(JSON.parse_string(JSON.stringify(c.state()))));assert(c2.clock.game_ms==c.clock.game_ms and absf(c2.accumulated_rain_mm-c.accumulated_rain_mm)<.000001)
 assert(c2.sample().source_year==c.sample().source_year)
 print("S1_ADAPTER_CLOCK_WEATHER_ACTUAL_PASS ",{"real_minutes_60s":10,"paused_zero":true,"sleep_hours":8,"calendar":c2.clock.calendar_label(),"history_source_year":c2.sample().source_year,"rain_mm":c2.accumulated_rain_mm,"visual_wetness_duplicate_rejected":true,"save_roundtrip":true})
 get_tree().quit()
