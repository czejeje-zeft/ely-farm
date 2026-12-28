extends "res://menu_integrated_a111_candidate.gd"
## Reader and writer paths exactly match A112. Never overwrite A111 saves.
func sim_qa112()->bool:return "--a112-combined-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a112-combined-qa-settings.json" if sim_qa112() else "user://elyfarm-a112-combined-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a112-combined-qa-save.json" if sim_qa112() else "user://elyfarm-a112-combined-save.json")
 continue_game.disabled=d.get("version",0)!=2 or not d.has("farm_runtime_s4") or int(d.get("farm_runtime_s4",{}).get("version",0))!=4 or not d.has("crop_work_s4") or not d.has("player_needs_shared")
 for l in find_children("*","Label",true,false):
  if "A111 | Farm estate candidate" in l.text:l.text=l.text.replace("A111 | Farm estate candidate","A112 | Farm estate candidate")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_integrated_a112_lunar_candidate.tscn")
