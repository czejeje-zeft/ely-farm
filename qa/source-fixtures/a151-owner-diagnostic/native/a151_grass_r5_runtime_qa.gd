extends "res://a136_default_farmlife_qa.gd"
func wait_scene(path:String)->Node:
 var w:=await super.wait_scene(path)
 if path==WORLD and is_instance_valid(w):
  for i in range(18000):
   if w.terrain_a151_ready:return w
   await get_tree().process_frame
  push_error("A151 owner diagnostic readiness deadline");get_tree().quit(1);return null
 return w
func grass_gate(w:Node,expected:bool)->void:
 a125_gate(w)
 assert(w.source_ready8 and w.source_ready12 and w.simulation_fault.is_empty())
 assert(w.shared_runtime.state().version==5 and w.shared_runtime.tool_inventory_state().version==2)
 assert(w.home.house.facade_a55_proof().all_wall_surfaces_exact_material and w.lights_a55.fixture_count==45)
 assert(w.grass_proof_a150.applied==expected and w.grass_proof_a150.r5_terrain==expected and w.terrain_proof_a151.applied==expected)
func run()->void:
 assert(ProjectSettings.get_setting("application/run/main_scene")==MENU)
 assert(not FileAccess.file_exists(SAVE),"owner diagnostic requires isolated empty user data")
 assert(DisplayServer.get_name()!="headless")
 var out:=OS.get_environment("ELY_A151_OUT");assert(not out.is_empty());DirAccess.make_dir_recursive_absolute(out)
 var menu:=await wait_scene(MENU);assert(is_instance_valid(menu) and menu.continue_game.disabled)
 await click(menu.new_game);var w:=await wait_scene(WORLD);assert(is_instance_valid(w))
 await frames(2);grass_gate(w,false)
 var d:Dictionary=w.terrain_proof_a151.get("detail",{})
 assert(d.get("diagnostic_only",false) and d.get("actual_world",false) and d.get("full_receipt_written",false) and d.get("native_preparation_passed",false))
 assert(d.source_tile_never_hidden and d.a57_visible and d.candidate_collision_zero_and_never_active and d.clock_monotonic)
 assert(FileAccess.file_exists(out.path_join("owner-diagnostic-full.json")))
 print("A151_OWNER_DIAGNOSTIC_ACTUAL_NORMAL_MENU_CAPTURED ",JSON.stringify(d))
 get_tree().quit(0)
