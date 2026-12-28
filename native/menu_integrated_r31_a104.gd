extends "res://menu_crop_simulation_a100.gd"
func sim_qa104()->bool:return "--a104-combined-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a104-combined-qa-settings.json" if sim_qa104() else "user://elyfarm-a104-combined-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a104-combined-qa-save.json" if sim_qa104() else "user://elyfarm-a104-combined-save.json")
 continue_game.disabled=d.get("version",0)!=2 or not d.has("farm_runtime_s4") or not d.has("crop_work_s4") or not d.has("player_needs_shared")
 for l in find_children("*","Label",true,false):
  if "A100 | Crop and transport candidate" in l.text:l.text=l.text.replace("A100 | Crop and transport candidate","A104 | Interior candidate")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_integrated_r31_a104.tscn")
