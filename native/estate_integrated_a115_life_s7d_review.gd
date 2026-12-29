extends "res://estate_integrated_a115_r5_seating_overlay.gd"
## Combined review only: A115 R61 house, cache, R5 chair recovery, source bed and shower, S7D canonical ports.
const LifeNeeds=preload("res://needs_stations_a115_shower_occupancy.gd")
func create_needs_ui101()->StationsR2:return LifeNeeds.new()
func a33_path()->String:return "user://elyfarm-a115-life-s7d-review-save.json"
func settings_path()->String:return "user://elyfarm-a115-life-s7d-review-settings.json"
func control_path()->String:return "user://elyfarm-a115-life-s7d-review-controls.json"
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a115_life_s7d_review.tscn")
func _ready()->void:
 await super._ready()
 if simulation_fault.is_empty():
  assert(not is_instance_valid(finish57) and lights_a55.fixture_count==45)
  print("A55_EXACT_FACADE_SOURCE_GATE ",JSON.stringify(home.house.facade_a55_proof()))
