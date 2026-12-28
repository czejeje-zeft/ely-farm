extends "res://menu_integrated_a112_lunar_candidate.gd"
## A113 menu reader and actual world writer share exact paths. Never overwrite
## A112 or earlier saves. Same schema v4, no automatic migration.
func sim_qa113()->bool:return "--a113-combined-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a113-combined-qa-settings.json" if sim_qa113() else "user://elyfarm-a113-combined-settings.json"
func _ready()->void:
 super._ready()
 var d:Dictionary=GameState.read_json("user://elyfarm-a113-combined-qa-save.json" if sim_qa113() else "user://elyfarm-a113-combined-save.json")
 continue_game.disabled=d.get("version",0)!=2 or not d.has("farm_runtime_s4") or int(d.get("farm_runtime_s4",{}).get("version",0))!=4 or not d.has("crop_work_s4") or not d.has("player_needs_shared")
 for l in find_children("*","Label",true,false):
  if "A112 | Farm estate candidate" in l.text:l.text=l.text.replace("A112 | Farm estate candidate","A113 | Farm estate candidate")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_integrated_a113_resource_candidate.tscn")
