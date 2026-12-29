extends SceneTree
func _initialize()->void:
 call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.size()!=1:quit(1);return
 var script:=load(args[0]) as Script
 if not script or not script.can_instantiate():quit(1);return
 print("A136_VISUAL_QA_ACTUAL_SOURCE_PARSE_PASS ",args[0]);quit(0)
