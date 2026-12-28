extends "res://estate_a66.gd"
const Replacement71=preload("res://forage_a71_replacement.gd")
var foliage71:RefCounted
var qa71:bool=false
var resume71:bool=false
func qa_label60()->String:return "A71"
func a33_path()->String:return "user://elyfarm-a71-qa-save.json" if qa71 or resume71 else "user://elyfarm-a71-save.json"
func _ready()->void:
 qa71="--a71-ground-qa" in OS.get_cmdline_user_args();resume71="--a71-resume-qa" in OS.get_cmdline_user_args();await super._ready()
 # A64 fixed-resolution repeat found no reproducible FPS gain; retain exact
 # existing visibility rather than advertising adaptive-scale results.
 living.optimized_visuals=false;fish_school.optimized_visuals=false;stream_a54.optimized_visuals=false
 foliage71=Replacement71.new();var proof:Dictionary=foliage71.apply((geometry as EstateGeometryA47).source_crops);assert(proof.canonical_points>9000 and not use_a56_facade() and lights_a55.fixture_count==45);print("A71_ACTUAL_FORAGE ",proof);foliage71.climate(climate.sample())
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a71/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A71"
 if qa71:call_deferred("route60")
 elif resume71:call_deferred("resume_route60")
func apply_a55_sample(s:Dictionary)->void:
 super.apply_a55_sample(s)
 if foliage71:foliage71.climate(s)
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a71.tscn")
