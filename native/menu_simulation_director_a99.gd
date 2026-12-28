extends "res://menu_simulation_a98.gd"
func sim_qa99()->bool:return "--a99-simulation-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a99-qa-settings.json" if sim_qa99() else "user://elyfarm-a99-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a99-qa-save.json" if sim_qa99() else "user://elyfarm-a99-save.json")
 continue_game.disabled=d.get("version",0)!=2 or not d.has("farm_runtime_s4")
 for l in find_children("*","Label",true,false):
  if "A98 | Calendar and historical climate" in l.text:l.text=l.text.replace("A98 | Calendar and historical climate","A99 | Shared farm economy candidate")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_simulation_director_a99.tscn")
