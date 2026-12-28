extends "res://menu_a89_controls_candidate.gd"
func settings_path()->String:
 return "user://elyfarm-a95-qa-settings.json" if "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-resume-qa" in OS.get_cmdline_user_args() or "--a86-grip-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a95-settings.json"
func _ready()->void:
 super._ready()
 var qa:bool="--a86-resume-qa" in OS.get_cmdline_user_args()
 continue_game.disabled=GameState.read_json("user://elyfarm-a95-qa-save.json" if qa else "user://elyfarm-a95-save.json").get("version",0)!=2
 for l in find_children("*","Label",true,false):
  if "Native estate candidate A86" in l.text:l.text=l.text.replace("A86","A95 | Cross-platform controls")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_a95.tscn")
