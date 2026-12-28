extends Node
const SAVE_PATH := "user://elyfarm-save.json"
const SETTINGS_PATH := "user://elyfarm-settings.json"
var quality: int = 0 # 0 Eco, 1 Balanced, 2 Detail
var sensitivity: float = 1.0
var render_quality: int = 0 # A78 render settings, Eco asset geometry remains unchanged
var adaptive_resolution: bool = false # A78 explicit opt-in, no silent scale reduction
var resume_requested: bool = false

func _ready() -> void:
	var saved := read_json(SETTINGS_PATH)
	quality = clampi(int(saved.get("quality",0)),0,2)
	sensitivity = clampf(float(saved.get("sensitivity",1.0)),0.4,2.5)

func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}

func write_json(path: String,data: Dictionary) -> void:
	var f := FileAccess.open(path,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func save_settings() -> void:
	write_json(SETTINGS_PATH,{"quality":quality,"sensitivity":sensitivity})

func has_save() -> bool:
	var v := read_json(SAVE_PATH)
	return v.get("version",0)==1 and v.get("position",[]) is Array and v["position"].size()==3

func save_player(pos: Vector3,yaw: float,pitch: float,third: bool, climate: Dictionary = {}, interactables: Dictionary = {}) -> void:
	write_json(SAVE_PATH,{"version":1,"position":[pos.x,pos.y,pos.z],"yaw":yaw,"pitch":pitch,"third_person":third,"climate":climate,"interactables":interactables})

func get_saved_player() -> Dictionary:
	return read_json(SAVE_PATH) if resume_requested and has_save() else {}

func start_world(resume: bool) -> void:
	resume_requested=resume
	get_tree().change_scene_to_file("res://estate.tscn")

