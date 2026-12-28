extends "res://estate_solar_a109_successor_proposal.gd"
## Integrated candidate: verified R5.1 interior + S7 preservation + A109
## direct solar positioning, prior R4 light rig, no physical Android claim.
const WorldR51=preload("res://estate_geometry_a100_r51_candidate.gd")
func create_geometry()->EstateGeometry:return WorldR51.new()
func sim_qa111()->bool:return "--a111-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a111-combined-qa-save.json" if sim_qa111() else "user://elyfarm-a111-combined-save.json"
func settings_path()->String:return "user://elyfarm-a111-combined-qa-settings.json" if sim_qa111() else "user://elyfarm-a111-combined-settings.json"
func control_path()->String:return "user://elyfarm-a111-combined-qa-controls.json" if sim_qa111() else "user://elyfarm-a111-combined-controls.json"
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a111_candidate.tscn")
