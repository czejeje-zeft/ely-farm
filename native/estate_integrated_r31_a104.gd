extends "res://estate_integrated_r2_a101.gd"
## A104 combined R3.1 functional candidate. Structural navigation independently
## verified by native review; photographic visual quality still FAIL.
const WorldR31=preload("res://estate_geometry_a100_r31_candidate.gd")
const ResponsiveNeeds=preload("res://needs_stations_a101_water_ui.gd")
func create_geometry()->EstateGeometry:return WorldR31.new()
func create_needs_ui101()->StationsR2:return ResponsiveNeeds.new()
func sim_qa104()->bool:return "--a104-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a104-combined-qa-save.json" if sim_qa104() else "user://elyfarm-a104-combined-save.json"
func settings_path()->String:return "user://elyfarm-a104-combined-qa-settings.json" if sim_qa104() else "user://elyfarm-a104-combined-settings.json"
func control_path()->String:return "user://elyfarm-a104-combined-qa-controls.json" if sim_qa104() else "user://elyfarm-a104-combined-controls.json"
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_r31_a104.tscn")
