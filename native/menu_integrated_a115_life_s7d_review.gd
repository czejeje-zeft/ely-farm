extends "res://menu_integrated_a115_r5_seating_overlay.gd"
func settings_path()->String:return "user://elyfarm-a115-life-s7d-review-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a115-life-s7d-review-save.json")
 continue_game.disabled=d.get("version",0)!=2 or not d.has("farm_runtime_s4") or int(d.get("farm_runtime_s4",{}).get("version",0))!=4 or not d.has("crop_work_s4") or not d.has("player_needs_shared")
 if scene_file_path=="res://menu_integrated_a115_life_s7d_review.tscn" and "--verify-default-startup" in OS.get_cmdline_user_args():
  assert(ProjectSettings.get_setting("application/run/main_scene")==scene_file_path and scene_file_path=="res://menu_integrated_a115_life_s7d_review.tscn")
  print("A55_DEFAULT_PROJECT_MENU_REAL ",scene_file_path)
 if scene_file_path=="res://menu_integrated_a115_life_s7d_review.tscn" and "--a55-default-facade-qa" in OS.get_cmdline_user_args() and not get_tree().root.has_node("A55DefaultFacadeQA"):
  var runner:Node=load("res://a55_default_facade_qa.gd").new();runner.name="A55DefaultFacadeQA";get_tree().root.add_child.call_deferred(runner)
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_integrated_a115_life_s7d_review.tscn")
