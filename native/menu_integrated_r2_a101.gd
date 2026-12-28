extends "res://menu_crop_simulation_a100.gd"
func sim_qa101()->bool:return "--a101-combined-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a101-combined-qa-settings.json" if sim_qa101() else "user://elyfarm-a101-combined-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a101-combined-qa-save.json" if sim_qa101() else "user://elyfarm-a101-combined-save.json")
 continue_game.disabled=d.get("version",0)!=2 or not d.has("farm_runtime_s4") or not d.has("crop_work_s4") or not d.has("player_needs_shared")
 for l in find_children("*","Label",true,false):
  if "A100 | Crop and transport candidate" in l.text:l.text=l.text.replace("A100 | Crop and transport candidate","A101 | Combined functional candidate")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_integrated_r2_a101.tscn")
