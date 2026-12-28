extends "res://menu_a95r2.gd"
func map_qa97()->bool:return "--a97-map-menu-qa" in OS.get_cmdline_user_args()
func settings_path()->String:return "user://elyfarm-a97-map-qa-settings.json" if map_qa97() else "user://elyfarm-a97-map-settings.json"
func _ready()->void:
 super._ready()
 var path:="user://elyfarm-a97-map-qa-save.json" if map_qa97() else "user://elyfarm-a97-map-save.json"
 continue_game.disabled=GameState.read_json(path).get("version",0)!=2
 for l in find_children("*","Label",true,false):
  if "A95R2 | Immersive estate" in l.text:l.text=l.text.replace("A95R2 | Immersive estate","A97 | Live aerial map")
func start(resume:bool)->void:
 GameState.resume_requested=resume;get_tree().change_scene_to_file("res://estate_live_aerial_map_a97_runtime.tscn")
