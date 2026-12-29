extends "res://estate_integrated_a114_apiary_candidate.gd"
## Exact A114 verified apiary and R61 home/kitchen factory integration.
## A113R2 garden, greenhouse, crop, clock and S7 runtime retained.
const CombinedWorld115=preload("res://estate_geometry_a115_combined_candidate.gd")
const KitchenR61=preload("res://kitchen_stations_a112_r61_candidate.gd")
func create_geometry()->EstateGeometry:return CombinedWorld115.new()
func create_kitchen_ui()->KitchenUI:return KitchenR61.new()
func sim_qa115()->bool:return "--a115-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a115-combined-qa-save.json" if sim_qa115() else "user://elyfarm-a115-combined-save.json"
func settings_path()->String:return "user://elyfarm-a115-combined-qa-settings.json" if sim_qa115() else "user://elyfarm-a115-combined-settings.json"
func control_path()->String:return "user://elyfarm-a115-combined-qa-controls.json" if sim_qa115() else "user://elyfarm-a115-combined-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 var proof:Dictionary=geometry.get("apiary_proof114")
 print("A115_SUCCESSOR_APIARY_GATE ",JSON.stringify(proof))
 assert(home.house.doors.size()==12 and home.house.window_count==17 and home.house.furniture_count==51 and lights_a55.fixture_count==45 and not use_a56_facade())
 assert(home.house.get("r6_spine_count")==206 and home.house.get("r6_soft_goods").size()==9 and home.house.get("r6_source_contacts").size()==3)
 assert(kitchen_ui.model==shared_runtime.kitchen and climate_director.climate==simulation_climate and lights_a55.clock==simulation_climate)
 print("A115_SUCCESSOR_R61_READY ",home.house.get("r6_source_contacts"))
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a115_combined_candidate.tscn")
