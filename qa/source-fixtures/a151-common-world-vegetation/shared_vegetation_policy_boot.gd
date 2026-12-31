extends SceneTree
func _initialize()->void:call_deferred("start")
func start()->void:
 assert(ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a124_farm_life_review.tscn")
 assert("--a151-grass-r5" in OS.get_cmdline_user_args() and not "--a151-grass-qa" in OS.get_cmdline_user_args())
 var runner:=load("res://shared_vegetation_policy_route.gd").new() as Node
 assert(runner);runner.name="A151SharedVegetationPolicyNativeQA";root.add_child(runner)
 assert(change_scene_to_file("res://menu_integrated_a124_farm_life_review.tscn")==OK)
