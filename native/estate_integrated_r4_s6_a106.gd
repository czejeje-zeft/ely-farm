extends "res://estate_integrated_r4_a105.gd"
## Isolated successor of exact A106; never redirects to incompatible v1 menu.
const RuntimeS6=preload("res://sim_estate_runtime_s6_candidate.gd")
const FarmServices=preload("res://estate_livestock_utility_installer_s6_a104.gd")
var farm_services:FarmServices
func create_sim_runtime()->SimRuntime:return RuntimeS6.new()
func a33_path()->String:return "user://elyfarm-a106-s6-qa.json" if "--a106-s6-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a106-s6-combined.json"
func settings_path()->String:return "user://elyfarm-a106-s6-combined-settings.json"
func control_path()->String:return "user://elyfarm-a106-s6-combined-controls.json"
func farm_world_control_s6()->bool:
 return simulation_fault.is_empty() and is_instance_valid(player) and player.control_enabled and not other_actual_modal101() and not calendar_hud.modal.visible and not life_hud.modal.visible and not pause_ui.visible and not map_ui.visible and not active_car() and not active_bike() and not tractor.has_driver() and not simulation_climate.clock.paused
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 farm_services=FarmServices.new();farm_services.name="S5S6ActualFarmServices";add_child(farm_services)
 if not farm_services.install_guarded(geometry as EstateGeometryA42,player,forage.ports["hay-out"],shared_runtime as RuntimeS6,Callable(self,"farm_world_control_s6")):
  simulation_fault="A106 S5/S6 farm service installation rejected";push_error(simulation_fault);return
 print("A106_S5S6_INSTALLER_READY ",farm_services.proof())
func _process(dt:float)->void:
 super._process(dt)
 if is_instance_valid(farm_services) and simulation_fault.is_empty():farm_services.sync_after_shared_receipt()
func advance_shared_sleep101(seconds:float)->void:
 super.advance_shared_sleep101(seconds)
 if is_instance_valid(farm_services) and simulation_fault.is_empty():farm_services.sync_after_shared_receipt()
func write_a30_save()->bool:
 if not is_instance_valid(farm_services):return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_r4_s6_a106.tscn")
