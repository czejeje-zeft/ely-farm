extends "res://estate_a95r2.gd"
## Runtime candidate only. Install the passed actual aerial helper after A95R2
## immersive HUD, retaining original map_ui, shortcuts, vehicle context and saves.
const LiveMap=preload("res://estate_live_aerial_map_a97.gd")
var live_map97:Node
func qa_label60()->String:return "A97-LIVE-MAP"
func map_qa97()->bool:return "--a97-map-menu-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a97-map-qa-save.json" if map_qa97() else "user://elyfarm-a97-map-save.json"
func settings_path()->String:return "user://elyfarm-a97-map-qa-settings.json" if map_qa97() else "user://elyfarm-a97-map-settings.json"
func control_path()->String:return "user://elyfarm-a97-map-qa-controls.json" if map_qa97() else "user://elyfarm-a97-map-controls.json"
func _ready()->void:
 await super._ready()
 assert(is_instance_valid(immersive_r2) and is_instance_valid(shortcuts89))
 live_map97=LiveMap.new();live_map97.name="ActualLiveAerialMapA97";add_child(live_map97);live_map97.install(self)
 assert(live_map97.map_panel==map_ui and live_map97.sub.world_3d==get_viewport().world_3d and live_map97.sub.render_target_update_mode==SubViewport.UPDATE_DISABLED)
 print("A97_RUNTIME_MAP_INSTALLED")
func save_and_menu()->void:
 if write_a30_save():save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_live_aerial_map_a97.tscn")
