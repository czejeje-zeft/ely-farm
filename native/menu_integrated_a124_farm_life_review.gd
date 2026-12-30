extends "res://menu_integrated_a115_life_s7d_review.gd"
func settings_path()->String:return "user://elyfarm-a124-farm-life-review-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a124-farm-life-review-save.json")
 continue_game.disabled=d.get("version",0)!=2 or int(d.get("farm_runtime_s4",{}).get("version",0)) not in [4,5] or not d.has("crop_work_s4") or not d.has("player_needs_shared") or int(d.get("inventory",{}).get("version",0)) not in [1,2]
 if "--verify-default-startup" in OS.get_cmdline_user_args():
  assert(ProjectSettings.get_setting("application/run/main_scene")==scene_file_path and scene_file_path=="res://menu_integrated_a124_farm_life_review.tscn")
  print("A136_DEFAULT_PROJECT_MENU_REAL ",scene_file_path)
 if "--a136-default-facade-qa" in OS.get_cmdline_user_args() and not get_tree().root.has_node("A136DefaultFarmLifeQA"):
  var runner:Node=load("res://a136_default_farmlife_qa.gd").new();runner.name="A136DefaultFarmLifeQA";get_tree().root.add_child.call_deferred(runner)
 if "--a150-grass-qa" in OS.get_cmdline_user_args() and not get_tree().root.has_node("A150GrassRuntimeQA"):
  var runner:Node=load("res://a150_grass_runtime_qa.gd").new();runner.name="A150GrassRuntimeQA";get_tree().root.add_child.call_deferred(runner)
 if "--a151-grass-qa" in OS.get_cmdline_user_args() and not get_tree().root.has_node("A151GrassR5RuntimeQA"):
  var runner:Node=load("res://a151_grass_r5_runtime_qa.gd").new();runner.name="A151GrassR5RuntimeQA";get_tree().root.add_child.call_deferred(runner)
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_integrated_a124_farm_life_review.tscn")

