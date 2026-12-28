extends "res://estate_integrated_a111_candidate.gd"
## A112 successor: independently accepted actual A110R2.1 lunar geometry.
## Retains A111 S7 runtime, A109 solar math, R5.1 interior and A55 facade.
## No R6/R61 or packing visual candidates included.
const Celestial112=preload("res://climate_director_a111_lunar_proposal.gd")
func create_climate_director()->ClimateDirector:
 var d:=Celestial112.new();d.home=home;return d
func sim_qa112()->bool:return "--a112-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a112-combined-qa-save.json" if sim_qa112() else "user://elyfarm-a112-combined-save.json"
func settings_path()->String:return "user://elyfarm-a112-combined-qa-settings.json" if sim_qa112() else "user://elyfarm-a112-combined-settings.json"
func control_path()->String:return "user://elyfarm-a112-combined-qa-controls.json" if sim_qa112() else "user://elyfarm-a112-combined-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 assert(simulation_climate==climate and lights_a55.clock==climate and climate_director.climate==climate and lights_a55.fixture_count==45)
 var binding:Variant=climate_director.get("celestial_binding110");assert(binding!=null and binding.sun==geometry.sun)
 assert(home.house.doors.size()==12 and home.house.window_count==17 and not use_a56_facade())
 print("A112_SINGLE_CELESTIAL_CLOCK_READY ",simulation_climate.clock.calendar_label()," fixtures=",lights_a55.fixture_count)
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a112_lunar_candidate.tscn")
