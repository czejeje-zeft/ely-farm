extends "res://estate_live_aerial_map_a97_runtime.gd"
## Simulation clock/ERA5 successor only; existing A97 map and A95R2 controls.
## Goods, crops and needs remain independent until actual vertical-slice QA.
const Historical=preload("res://sim_world_climate_adapter_s1.gd")
const WetRate=preload("res://sim_moisture_rate_adapter_s1.gd")
const CalendarHUD=preload("res://sim_calendar_hud_s0.gd")
var simulation_climate:Historical
var calendar_hud:CalendarHUD
func sim_qa98()->bool:return "--a98-clock-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a98-simulation-qa-save.json" if sim_qa98() else "user://elyfarm-a98-simulation-save.json"
func settings_path()->String:return "user://elyfarm-a98-simulation-qa-settings.json" if sim_qa98() else "user://elyfarm-a98-simulation-settings.json"
func control_path()->String:return "user://elyfarm-a98-simulation-qa-controls.json" if sim_qa98() else "user://elyfarm-a98-simulation-controls.json"
func _ready()->void:
 await super._ready()
 var old:Dictionary=climate.state()
 if not loaded.is_empty() and loaded.has("climate"):old=loaded.climate
 var old_wet:Dictionary=moisture.state()
 simulation_climate=Historical.new();assert(simulation_climate.initialize(old),"verified historical clock/weather bank")
 climate=simulation_climate;climate_director.climate=simulation_climate
 # A55 has its own periodic sample loop; it must follow the same clock.
 lights_a55.clock=simulation_climate
 var wet:=WetRate.new();assert(wet.restore(old_wet));wet.sim_clock=simulation_climate;moisture=wet
 climate_director.apply_sample();apply_a55_sample(climate.sample())
 calendar_hud=CalendarHUD.new();calendar_hud.name="RealWIBCalendarS0";add_child(calendar_hud);calendar_hud.install_estate(self)
 print("A98_ACTUAL_CLOCK_WEATHER_CALENDAR_READY ",simulation_climate.clock.calendar_label()," replay source ",simulation_climate.sample().source_year)
func save_and_menu()->void:
 if write_a30_save():save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_simulation_a98.tscn")
