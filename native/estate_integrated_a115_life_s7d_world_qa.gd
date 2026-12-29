extends "res://estate_integrated_a115_life_s7d_review.gd"
## Source composition guard. No claim of new actual full-world verification until run.
func a33_path()->String:return "user://elyfarm-a115-life-s7d-world-qa-save.json"
func settings_path()->String:return "user://elyfarm-a115-life-s7d-world-qa-settings.json"
func control_path()->String:return "user://elyfarm-a115-life-s7d-world-qa-controls.json"
func _ready()->void:
 assert("--a115-life-s7d-world-qa" in OS.get_cmdline_user_args())
 var resume:bool="--a115-life-s7d-resume-qa" in OS.get_cmdline_user_args()
 assert(FileAccess.file_exists(a33_path())==resume)
 GameState.resume_requested=resume;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(simulation_fault.is_empty() and needs_ready and is_instance_valid(preservation_bindings))
 var gate:Dictionary=ResourceGate113.validate(self)
 assert(farm_bindings.registry_s8!=null and farm_bindings.registry_s8.validate_history() and farm_bindings.cell.binding_ok)
 var seat:Dictionary=home.house.get("seat_source_proof");assert(seat.ok and seat.same_original_shape_and_visual and seat.shape_global_unchanged and seat.visual_global_unchanged)
 var cache:Dictionary=home.house.call("metrics");assert(cache.enabled and cache.hits>0)
 var p:Dictionary=preservation_bindings.proof()
 assert(p.physical_source_controls.size()==27 and p.grain_physical_source_controls.size()==2 and p.total_reused_source_controls==29 and p.other_storage_ports_pending==5 and p.additional_physical_hay_controls==1)
 assert(home.house.get("r6_spine_count")==206 and home.house.get("r6_soft_goods").size()==9 and home.house.furniture_count==51 and not use_a56_facade())
 assert(is_instance_valid(needs_ui.get("sleep_berth")) and is_instance_valid(needs_ui.get("shower_fixture")))
 assert(meal_bridge.goods==shared_runtime.director.goods and meal_bridge.clock==simulation_climate.clock and kitchen_ui.model==shared_runtime.kitchen)
 assert(not needs_ui.seating_blocks_save())
 for i in range(4):await get_tree().process_frame
 assert(write_a30_save());var saved:Dictionary=GameState.read_json(a33_path());assert(saved.version==2 and int(saved.farm_runtime_s4.version)==4 and saved.has("player_needs_shared"))
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a115-life-s7d-review");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("world-"+("continue" if resume else "new")+".json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify({"resource_gate":gate,"exact_source_chair":seat,"cache":cache,"source_storage":p,"same_clock_ledger":true,"bed_shower_present":true,"save_schema_v2_runtime_v4":true,"resume":resume,"production_integrated":false},"\t"));f.close();print("A115_LIFE_S7D_WORLD_SEAM_PASS resume=",resume);get_tree().quit(0)
