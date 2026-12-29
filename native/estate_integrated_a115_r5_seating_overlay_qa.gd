extends "res://estate_integrated_a115_r5_seating_overlay.gd"
func _ready()->void:
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(simulation_fault.is_empty() and needs_ready and is_instance_valid(preservation_bindings))
 var gate:Dictionary=ResourceGate113.validate(self)
 var s:Dictionary=home.house.get("seat_source_proof");assert(s.ok and s.same_original_shape_and_visual and s.shape_global_unchanged and s.visual_global_unchanged)
 var seat:AnimatableBody3D=needs_ui.get("chair");assert(is_instance_valid(seat) and needs_ui.get("motion").get("chair")==seat and seat.get_meta("actual_chair_source_wrapper").get_parent()==seat and seat.get_meta("actual_chair_collision_shape").get_parent()==seat)
 var cache:Dictionary=home.house.call("metrics");assert(cache.enabled and cache.hits>0)
 assert(home.house.get("r6_spine_count")==206 and home.house.get("r6_soft_goods").size()==9 and home.house.get("r6_source_contacts").size()==3 and home.house.furniture_count==51)
 assert(meal_bridge.goods==shared_runtime.director.goods and meal_bridge.clock==simulation_climate.clock and kitchen_ui.model==shared_runtime.kitchen)
 assert(not needs_ui.seating_blocks_save())
 # Exact isolated save, no synthetic chair move or receipt mutation.
 for i in range(4):await get_tree().process_frame
 assert(write_a30_save());var saved:Dictionary=GameState.read_json(a33_path());assert(saved.version==2 and int(saved.farm_runtime_s4.version)==4 and saved.has("player_needs_shared"))
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a115-r5-overlay");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("world-seam.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify({"resource_gate":gate,"exact_source_chair":s,"same_ledger_and_clock":true,"exact_cache_metrics":cache,"r61_contacts":3,"r61_spines":206,"r61_soft_goods":9,"same_save_schema":true,"world_save":a33_path(),"route_is_separate_r61_specimen":true,"production_integrated":false},"\t"));f.close();print("A115_R5_OVERLAY_WORLD_SEAM_PASS");get_tree().quit(0)
