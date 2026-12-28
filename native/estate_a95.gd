extends "res://estate_a89_controls_candidate.gd"
# A95 ships the verified A86 world plus the independently reviewed cross-platform controls.
func qa_label60()->String:return "A95"
func a33_path()->String:
 if "--a86-grip-qa" in OS.get_cmdline_user_args():return "user://elyfarm-a95-grip-qa-save.json"
 return "user://elyfarm-a95-qa-save.json" if "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-resume-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a95-save.json"
func settings_path()->String:
 return "user://elyfarm-a95-qa-settings.json" if "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-resume-qa" in OS.get_cmdline_user_args() or "--a86-grip-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a95-settings.json"
func control_path()->String:
 return "user://elyfarm-a95-qa-bindings.json" if "--a86-ground-qa" in OS.get_cmdline_user_args() or "--a86-resume-qa" in OS.get_cmdline_user_args() or "--a86-grip-qa" in OS.get_cmdline_user_args() else "user://elyfarm-a95-bindings.json"
func _ready()->void:
 await super._ready()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a95/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 assert(is_instance_valid(shortcuts89) and shortcuts89.profile!=null)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A95"
 print("A95_CONTROL_CANDIDATE_READY")
func save_and_menu()->void:
 if write_a30_save():save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a95.tscn")
