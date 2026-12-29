extends "res://menu_integrated_a115_combined_candidate.gd"
func settings_path()->String:return "user://elyfarm-a115-r5-seating-overlay-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a115-r5-seating-overlay-save.json")
 continue_game.disabled=d.get("version",0)!=2 or not d.has("farm_runtime_s4") or int(d.get("farm_runtime_s4",{}).get("version",0))!=4 or not d.has("crop_work_s4") or not d.has("player_needs_shared")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_integrated_a115_r5_seating_overlay.tscn")
