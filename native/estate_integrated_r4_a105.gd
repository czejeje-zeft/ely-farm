extends "res://estate_integrated_r31_a104.gd"
## R4 functional interior candidate, no photographic quality claim.
const WorldR4=preload("res://estate_geometry_a100_r4_candidate.gd")
const LightR4=preload("res://estate_lighting_a100_r4_candidate.gd")
func create_geometry()->EstateGeometry:return WorldR4.new()
func create_light_adapter101()->LightR2:return LightR4.new()
func sim_qa105()->bool:return "--a105-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a105-combined-qa-save.json" if sim_qa105() else "user://elyfarm-a105-combined-save.json"
func settings_path()->String:return "user://elyfarm-a105-combined-qa-settings.json" if sim_qa105() else "user://elyfarm-a105-combined-settings.json"
func control_path()->String:return "user://elyfarm-a105-combined-qa-controls.json" if sim_qa105() else "user://elyfarm-a105-combined-controls.json"
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_r4_a105.tscn")
