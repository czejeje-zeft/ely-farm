extends "res://estate_a95.gd"
const ImmersiveR2=preload("res://immersive_hud_a95r2.gd")
var immersive_r2:ImmersiveR2
func qa_label60()->String:return "A95R2"
func a33_path()->String:
 if "--a95r2-qa" in OS.get_cmdline_user_args():return "user://elyfarm-a95r2-ui-qa-save.json"
 if "--a86-grip-qa" in OS.get_cmdline_user_args():return "user://elyfarm-a95r2-grip-qa-save.json"
 return "user://elyfarm-a95r2-qa-save.json" if "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-resume-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a95r2-save.json"
func settings_path()->String:
 return "user://elyfarm-a95r2-qa-settings.json" if "--a95r2-qa" in OS.get_cmdline_user_args() or "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-resume-qa" in OS.get_cmdline_user_args() or "--a86-grip-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a95r2-settings.json"
func control_path()->String:
 return "user://elyfarm-a95r2-qa-bindings.json" if "--a95r2-qa" in OS.get_cmdline_user_args() or "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-resume-qa" in OS.get_cmdline_user_args() or "--a86-grip-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a95r2-bindings.json"
func _ready()->void:
 await super._ready()
 if not "--a95r2-qa" in OS.get_cmdline_user_args():install_immersive_r2()
func install_immersive_r2()->void:
 assert(not is_instance_valid(immersive_r2))
 immersive_r2=ImmersiveR2.new();immersive_r2.name="Immersive_A95R2";add_child(immersive_r2);immersive_r2.install(self)
 print("A95R2_IMMERSIVE_HUD_READY")
func save_and_menu()->void:
 if write_a30_save():save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a95r2.tscn")
