extends "res://menu_integrated_a115_life_s7d_review.gd"
func settings_path()->String:return "user://elyfarm-a124-farm-life-review-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a124-farm-life-review-save.json")
 continue_game.disabled=d.get("version",0)!=2 or int(d.get("farm_runtime_s4",{}).get("version",0)) not in [4,5] or not d.has("crop_work_s4") or not d.has("player_needs_shared") or int(d.get("inventory",{}).get("version",0)) not in [1,2]
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_integrated_a124_farm_life_review.tscn")
