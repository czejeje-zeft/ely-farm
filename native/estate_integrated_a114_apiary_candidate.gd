extends "res://estate_integrated_a113_r2_garden_candidate.gd"
## Isolated source-only native successor. Exact A113R2 resource, garden,
## clock, house, greenhouse, crop and S7 runtime. Only apiary visuals change.
const VerifiedWorld114=preload("res://estate_geometry_a114_verified_apiary_candidate.gd")
func create_geometry()->EstateGeometry:return VerifiedWorld114.new()
func sim_qa114()->bool:return "--a114-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a114-combined-qa-save.json" if sim_qa114() else "user://elyfarm-a114-combined-save.json"
func settings_path()->String:return "user://elyfarm-a114-combined-qa-settings.json" if sim_qa114() else "user://elyfarm-a114-combined-settings.json"
func control_path()->String:return "user://elyfarm-a114-combined-qa-controls.json" if sim_qa114() else "user://elyfarm-a114-combined-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 var proof:Dictionary=geometry.get("apiary_proof114")
 print("A114_SUCCESSOR_SOURCE_GATE ",JSON.stringify(proof))
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a114_apiary_candidate.tscn")
