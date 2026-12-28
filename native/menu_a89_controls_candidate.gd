extends "res://menu_a84_a86_candidate.gd"
func settings_path()->String:return "user://elyfarm-a89-qa-settings.json" if "--a89-controls-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a89-candidate-settings.json"
func _ready()->void:
 super._ready()
 continue_game.disabled=GameState.read_json("user://elyfarm-a89-candidate-save.json").get("version",0)!=2
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_a89_controls_candidate.tscn")
