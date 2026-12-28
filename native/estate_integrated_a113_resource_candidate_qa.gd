extends "res://estate_integrated_a112_lunar_candidate_qa.gd"
## Exact inherited actual A112 route and celestial assertions, A113 resources.
## New: --a113-route-qa ; Continue: --a113-route-qa --a112-resume-qa.
const WorldResources113=preload("res://estate_geometry_a111_greenhouse_proxy_skip_candidate.gd")
const ResourceGate113=preload("res://estate_resource_gate_a113.gd")
func create_geometry()->EstateGeometry:return WorldResources113.new()
func a33_path()->String:return "user://elyfarm-a113-integrated-route-qa.json"
func settings_path()->String:return "user://elyfarm-a113-integrated-route-qa-settings.json"
func control_path()->String:return "user://elyfarm-a113-integrated-route-qa-controls.json"
func _ready()->void:
 assert("--a113-route-qa" in OS.get_cmdline_user_args())
 await super._ready()
 print("A113_ACTUAL_INHERITED_ROUTE_RESOURCE_GATE ",JSON.stringify(ResourceGate113.validate(self)))
