extends "res://estate_a60.gd"
# User-requested exact A55 facade: no A56 cladding or plinth, no additional exterior lamp fixtures.
var qa61:bool=false
var resume61:bool=false
func use_a56_facade()->bool:return false
func qa_label60()->String:return "A61"
func a33_path()->String:return "user://elyfarm-a61-qa-save.json" if qa61 or resume61 else "user://elyfarm-a61-save.json"
func house_layout_valid61()->bool:return home.house.doors.size()==15 and home.house.window_count==16
func _ready()->void:
 qa61="--a61-ground-qa" in OS.get_cmdline_user_args();resume61="--a61-resume-qa" in OS.get_cmdline_user_args();await super._ready();assert(not is_instance_valid(finish57) and lights_a55.fixture_count==45 and house_layout_valid61(),"A55 facade and lamp count retained")
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a61/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A61"
 if qa61:call_deferred("route60")
 elif resume61:call_deferred("resume_route60")
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a61.tscn")
