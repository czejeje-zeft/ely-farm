extends "res://menu_live_aerial_map_a97.gd"
func sim_qa98()->bool:return "--a98-clock-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a98-simulation-qa-settings.json" if sim_qa98() else "user://elyfarm-a98-simulation-settings.json"
func _ready()->void:
 super._ready()
 continue_game.disabled=GameState.read_json("user://elyfarm-a98-simulation-qa-save.json" if sim_qa98() else "user://elyfarm-a98-simulation-save.json").get("version",0)!=2
 for l in find_children("*","Label",true,false):
  if "A97 | Live aerial map" in l.text:l.text=l.text.replace("A97 | Live aerial map","A98 | Calendar and historical climate")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_simulation_a98.tscn")
