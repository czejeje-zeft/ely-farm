extends "res://estate_integrated_r4_s6_a106.gd"
## Isolated A107 successor; no production menu / no implicit v3 migration.
const RuntimeS7=preload("res://sim_estate_runtime_s7_candidate.gd")
const PreservationBindings=preload("res://feed_preservation_bindings_s7.gd")
var preservation_bindings:PreservationBindings
func create_sim_runtime()->SimRuntime:return RuntimeS7.new()
func a33_path()->String:return "user://elyfarm-a107-s7-isolated.json"
func settings_path()->String:return "user://elyfarm-a107-s7-isolated-settings.json"
func control_path()->String:return "user://elyfarm-a107-s7-isolated-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 preservation_bindings=PreservationBindings.new();preservation_bindings.name="ActualSilagePreservationS7";add_child(preservation_bindings)
 if not preservation_bindings.install(grain,forage,player,(shared_runtime as RuntimeS7).preservation,Callable(self,"farm_world_control_s6")):
  simulation_fault="S7 actual bunker binding rejected";push_error(simulation_fault);return
 print("A107_S7_SOURCE_READY ",preservation_bindings.proof())
func write_a30_save()->bool:
 if not is_instance_valid(preservation_bindings):return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():print("A107 S7 isolated candidate saved")
