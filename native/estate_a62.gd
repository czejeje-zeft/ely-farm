extends "res://estate_a61.gd"
const FixtureBatch62=preload("res://static_batch_a53.gd")
var batch62:Node3D
var qa62:bool=false
var resume62:bool=false
func qa_label60()->String:return "A62"
func a33_path()->String:return "user://elyfarm-a62-qa-save.json" if qa62 or resume62 else "user://elyfarm-a62-save.json"
func _ready()->void:
 qa62="--a62-ground-qa" in OS.get_cmdline_user_args();resume62="--a62-resume-qa" in OS.get_cmdline_user_args();await super._ready();assert(not use_a56_facade() and lights_a55.fixture_count==45)
 batch62=FixtureBatch62.new();batch62.name="ExactFixtureMeshesBatchedA62";lights_a55.add_child(batch62);var stats:Dictionary=batch62.batch(lights_a55,4.5);assert(stats.original_triangles==stats.merged_triangles);batch62.set_batched(true);apply_quality();lights_a55.apply(climate.sample())
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a62/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A62"
 if qa62:call_deferred("route60")
 elif resume62:call_deferred("resume_route60")
func apply_quality()->void:
 super.apply_quality()
 if lights_a55:
  lights_a55.optimized_mode=GameState.quality<=1;geometry.sun.directional_shadow_max_distance=[16.,24.,36.][GameState.quality]
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a62.tscn")
