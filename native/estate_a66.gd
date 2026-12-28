extends "res://estate_a62.gd"
const Global66=preload("res://global_micro_a63.gd")
const Gravel66=preload("res://road_aggregate_a65.gd")
var gm66:Node3D
var gravel66:Node3D
var qa66:bool=false
var resume66:bool=false
func qa_label60()->String:return "A66"
func a33_path()->String:return "user://elyfarm-a66-qa-save.json" if qa66 or resume66 else "user://elyfarm-a66-save.json"
func _ready()->void:
 qa66="--a66-ground-qa" in OS.get_cmdline_user_args();resume66="--a66-resume-qa" in OS.get_cmdline_user_args();await super._ready()
 living.optimized_visuals=true;fish_school.optimized_visuals=true;stream_a54.optimized_visuals=true
 assert(not use_a56_facade() and lights_a55.fixture_count==45 and living.agents.size()==206 and fish_school.fish.size()==60)
 if DisplayServer.get_name()!="headless":
  gm66=Global66.new();gm66.name="ContinuousTerrainMicroLOD";geometry.add_child(gm66);gm66.install(geometry,GameState.quality)
  gravel66=Gravel66.new();gravel66.name="PhysicalRoadGravel";geometry.add_child(gravel66);gravel66.setup(road60,gm66)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a66/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVING ESTATE A66"
 if qa66:call_deferred("route60")
 elif resume66:call_deferred("resume_route60")
func shot_a30(name:String)->void:
 if is_instance_valid(gm66):
  gm66.refresh(true);gravel66.refresh(true)
  if name=="02-actual-farm-road" or name=="03-continue-road":
   assert(gm66.active and gravel66.visible_stones>10,"actual world surface and aggregate at player road")
   print("A66_ACTUAL_GROUND ",gm66.proof()," gravel ",gravel66.proof())
 await super.shot_a30(name)
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a66.tscn")
