extends "res://estate_a84_a86_candidate.gd"
const Shortcuts89=preload("res://estate_shortcuts_a89.gd")
const Router89=preload("res://mobile_touch_router_a89.gd")
var shortcuts89:Shortcuts89
func settings_path()->String:
 return "user://elyfarm-a89-qa-settings.json" if "--a89-controls-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a89-candidate-settings.json"
func a33_path()->String:
 return "user://elyfarm-a89-qa-save.json" if "--a89-controls-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a89-candidate-save.json"
func control_path()->String:
 return "user://elyfarm-a89-qa-bindings.json" if "--a89-controls-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a89-candidate-bindings.json"
func use_mobile_hud()->bool:return OS.has_feature("mobile") or "--a89-mobile-controls-qa" in OS.get_cmdline_user_args()
func install_touch84(qa:bool=false)->void:
 if is_instance_valid(router84):return
 assert(mobile84 and (OS.has_feature("android") or "--a89-mobile-controls-qa" in OS.get_cmdline_user_args()))
 router84=Router89.new();router84.name="NativeTouchRouter_A89";add_child(router84);router84.call("set_world",self);router84.configure(player,mobile84.touch_buttons,qa)
func _ready()->void:
 await super._ready()
 shortcuts89=Shortcuts89.new();shortcuts89.name="ControlBindingsAndGuide_A89";add_child(shortcuts89);shortcuts89.install(self,control_path())
 if "--a89-mobile-controls-qa" in OS.get_cmdline_user_args():install_touch84(true);router84.call("register_button",shortcuts89.bag_button)
func save_and_menu()->void:
 if write_a30_save():save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a89_controls_candidate.tscn")
