extends "res://estate_simulation_a98.gd"
## One actual full world; no scene substitution or changed lighting assets.
func a33_path()->String:return "user://elyfarm-a98-light-sync-qa-save.json"
func _ready()->void:
 await super._ready()
 assert(climate==simulation_climate and climate_director.climate==simulation_climate and lights_a55.clock==simulation_climate)
 assert(lights_a55.fixture_count==45)
 call_deferred("actual_light_sync")
func wait_frames(n:int)->void:
 for i in range(n):await get_tree().process_frame
func actual_light_sync()->void:
 var clock=simulation_climate.clock
 var start_minute:float=simulation_climate.absolute_minute
 assert(start_minute>=0. and start_minute<1260.)
 await wait_frames(48)
 var day:Dictionary=lights_a55.metrics()
 simulation_climate.advance_minutes(21.*60.-fposmod(simulation_climate.absolute_minute,1440.))
 climate_director.apply_sample();apply_a55_sample(simulation_climate.sample())
 await wait_frames(50) # >.23s independent periodic lighting update at 60fps.
 var night:Dictionary=lights_a55.metrics()
 assert(clock.calendar().hour==21 and lights_a55.clock==simulation_climate)
 assert(float(night.groups.outside.total_energy)>float(day.groups.outside.total_energy)+.1,"A55 periodic lighting must follow current game time")
 simulation_climate.advance_minutes(1440.-fposmod(simulation_climate.absolute_minute,1440.)+10.*60.)
 climate_director.apply_sample();apply_a55_sample(simulation_climate.sample());await wait_frames(50)
 var next_day:Dictionary=lights_a55.metrics()
 assert(clock.calendar().hour==10 and float(next_day.groups.outside.total_energy)<float(night.groups.outside.total_energy))
 print("A98_ACTUAL_LIGHT_CLOCK_SYNC_PASS ",{"fixtures":lights_a55.fixture_count,"same_clock":lights_a55.clock==simulation_climate,"day":day.groups.outside,"night":night.groups.outside,"next_day":next_day.groups.outside,"actual_full_estate":true})
 get_tree().quit()
