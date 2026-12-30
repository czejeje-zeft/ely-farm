extends SceneTree
# Separate diagnostic entry; exact project main scene stays unchanged.
func _initialize()->void:
 call_deferred("_start")
func _start()->void:
 assert(ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a124_farm_life_review.tscn")
 assert("--a151-grass-r5" in OS.get_cmdline_user_args())
 assert(not "--a151-grass-qa" in OS.get_cmdline_user_args())
 var runner:=load("res://wet_scene_diagnostic.gd").new() as Node
 assert(runner!=null);runner.name="A151WetSceneIndependentQA";root.add_child(runner)
 assert(change_scene_to_file("res://menu_integrated_a124_farm_life_review.tscn")==OK)
