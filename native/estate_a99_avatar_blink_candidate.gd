extends "res://estate_simulation_director_a99.gd"
# Optional isolated integration scene only. Existing entire A99 runtime,
# controls, simulation, actual estate and source actor except authored eyelid
# morph and independently tested A90 movement.
const AvatarBlink=preload("res://estate_player_a94_stable_blink.gd")
func create_player()->EstatePlayer:return AvatarBlink.new()
func a33_path()->String:return "user://elyfarm-a94-stable-blink-a99-qa-save.json"
func settings_path()->String:return "user://elyfarm-a94-stable-blink-a99-qa-settings.json"
func control_path()->String:return "user://elyfarm-a94-stable-blink-a99-qa-controls.json"
