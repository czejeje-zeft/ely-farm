extends "res://estate_integrated_a113_resource_candidate.gd"
## A113R2 = exact A113 S7 resource/clock/house + root-validated A112R2
## garden patch. Isolated world saves/menu, no prior save migration.
const VerifiedGarden113R2=preload("res://garden_layers_a113_r2_verified_binding.gd")
var garden113r2:VerifiedGarden113R2
var garden_proof113r2:Dictionary={}
func sim_qa113r2()->bool:return "--a113r2-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a113r2-combined-qa-save.json" if sim_qa113r2() else "user://elyfarm-a113r2-combined-save.json"
func settings_path()->String:return "user://elyfarm-a113r2-combined-qa-settings.json" if sim_qa113r2() else "user://elyfarm-a113r2-combined-settings.json"
func control_path()->String:return "user://elyfarm-a113r2-combined-qa-controls.json" if sim_qa113r2() else "user://elyfarm-a113r2-combined-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 # No visual node/texture/mesh/source allocation in headless simulation.
 if DisplayServer.get_name()=="headless":
  garden_proof113r2={"applied":false,"headless_visual_skip":true,"native_selected_count":0,"reason":"headless visual allocations skipped","native_proof":false};print("A113R2_GARDEN_HEADLESS_SKIP");return
 if not is_instance_valid(ground57) or not is_instance_valid(micro60) or not is_instance_valid(home):
  garden_proof113r2={"applied":false,"headless_visual_skip":false,"native_selected_count":0,"reason":"inherited ground not ready"};push_warning("A113R2 garden disabled: inherited ground not ready");return
 garden113r2=VerifiedGarden113R2.new();garden113r2.name="ExactA112R2GardenVisual24";garden113r2.hide();ground57.add_child(garden113r2)
 garden_proof113r2=garden113r2.install_exact_world(ground57,home,micro60)
 if not bool(garden_proof113r2.get("applied",false)):
  # Fail closed: do not touch old decoration or farm/house/clock. Remove the
  # hidden candidate and report a precise reason; no silent replanning.
  var why:String=str(garden_proof113r2.get("reason","source visual receipt invalid"));garden113r2.hide();garden113r2.queue_free();garden113r2=null;push_warning("A113R2 garden disabled: "+why);return
 print("A113R2_VERIFIED_GARDEN_READY source sites=",garden_proof113r2.native_selected_count," clearance=",garden_proof113r2.actual_native_clearance_min_m)
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a113_r2_garden_candidate.tscn")