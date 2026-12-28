extends "res://menu_simulation_director_a99.gd"
func sim_qa100()->bool:return "--a100-farm-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a100-farm-qa-settings.json" if sim_qa100() else "user://elyfarm-a100-farm-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a100-farm-qa-save.json" if sim_qa100() else "user://elyfarm-a100-farm-save.json")
 continue_game.disabled=d.get("version",0)!=2 or not d.has("farm_runtime_s4") or not d.has("crop_work_s4")
 for l in find_children("*","Label",true,false):
  if "A99 | Shared farm economy candidate" in l.text:l.text=l.text.replace("A99 | Shared farm economy candidate","A100 | Crop and transport candidate")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_crop_simulation_a100.tscn")
