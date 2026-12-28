extends "res://estate_integrated_a112_lunar_candidate.gd"
## A113: accepted A112 lunar plus validated Year1 resource deferral.
## Exact R5.1 geometry/layout, S7 clock, 45 fixtures and old visuals retained.
const WorldResources113=preload("res://estate_geometry_a111_greenhouse_proxy_skip_candidate.gd")
const ResourceGate113=preload("res://estate_resource_gate_a113.gd")
func create_geometry()->EstateGeometry:return WorldResources113.new()
func sim_qa113()->bool:return "--a113-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a113-combined-qa-save.json" if sim_qa113() else "user://elyfarm-a113-combined-save.json"
func settings_path()->String:return "user://elyfarm-a113-combined-qa-settings.json" if sim_qa113() else "user://elyfarm-a113-combined-settings.json"
func control_path()->String:return "user://elyfarm-a113-combined-qa-controls.json" if sim_qa113() else "user://elyfarm-a113-combined-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 print("A113_VALIDATED_RESOURCE_GATE_READY ",JSON.stringify(ResourceGate113.validate(self)))
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a113_resource_candidate.tscn")
