extends SceneTree
## Use an actual A113R2 route save (written by game QA) in a fresh isolated
## XDG user-data directory. Never run this against a player's directory.
const SOURCE="user://elyfarm-a113r2-combined-qa-save.json"
const TARGET="user://elyfarm-a113r2-combined-save.json"
const SCENE="res://menu_integrated_a113_r2_garden_candidate.tscn"
func _initialize()->void:
 call_deferred("review")
func review()->void:
 assert("--a113r2-isolated-menu-qa" in OS.get_cmdline_user_args())
 assert(FileAccess.file_exists(SOURCE) and not FileAccess.file_exists(TARGET))
 assert(not ("--a113r2-combined-qa" in OS.get_cmdline_user_args()))
 var m:=load(SCENE).instantiate() as Control
 root.add_child(m);current_scene=m
 for i in range(12):await process_frame
 assert((m.get("continue_game") as Button).disabled)
 m.queue_free();await process_frame
 assert(DirAccess.copy_absolute(ProjectSettings.globalize_path(SOURCE),ProjectSettings.globalize_path(TARGET))==OK)
 m=load(SCENE).instantiate() as Control
 root.add_child(m);current_scene=m
 for i in range(12):await process_frame
 var b:=m.get("continue_game") as Button
 assert(not b.disabled and b.is_visible_in_tree())
 var p:=b.get_global_rect().get_center()
 var move:=InputEventMouseMotion.new();move.position=p;move.global_position=p;root.push_input(move,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;root.push_input(e,true)
 await process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;root.push_input(e,true)
 for i in range(600):
  await process_frame
  var w:=current_scene
  if is_instance_valid(w) and w.scene_file_path=="res://estate_integrated_a113_r2_garden_candidate.tscn":
   var state:Variant=w.get("shared_runtime")
   if state==null or not w.get("needs_ready"):continue
   var loaded:Dictionary=w.get("loaded")
   assert(not loaded.is_empty() and loaded.farm_runtime_s4.version==4)
   assert((w.get("simulation_fault") as String).is_empty())
   assert(w.call("a33_path")==TARGET and state.state().version==4)
   print("A113R2_PRODUCTION_MENU_CONTINUE_PASS actual GUI input, loaded v4, matched real save path")
   call_deferred("quit");return
 push_error("A113R2 menu failed to restore actual world before deadline");quit(3)
