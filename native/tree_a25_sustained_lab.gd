extends "res://tree_a25_courtyard_lab.gd"
# Ten-minute continuously input-driven native desktop-proxy route.
var duration_s:float=600.
var running:bool=false
var started:int=0
var previous:int=0
var next_report:float=60.
var frames_ms:Array[float]=[]
var samples:Array=[]
var frame_count:int=0
var walk_distance:float=0.
var previous_pos:Vector3
var cycles:int=0
var door_event:bool=false
var last_lod_transitions:int=0
func _ready()->void:
 super._ready()
 for flag in OS.get_cmdline_user_args():
  if flag.begins_with("--sustained-seconds="):duration_s=clampf(float(flag.get_slice("=",1)),20.,600.)
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/tree-a25/sustained-mobile-wide");DirAccess.make_dir_recursive_absolute(out)
 call_deferred("run_route")
func elapsed()->float:
 return float(Time.get_ticks_usec()-started)/1000000.
func _process(dt:float)->void:
 super._process(dt)
 if not running:return
 var now:=Time.get_ticks_usec()
 if previous>0:frames_ms.append(float(now-previous)/1000.);frame_count+=1
 previous=now;walk_distance+=player.position.distance_to(previous_pos);previous_pos=player.position
 if elapsed()>=next_report:
  report(false);next_report+=60.
func report(done:bool)->void:
 var sorted:Array=frames_ms.duplicate();sorted.sort();var n:int=sorted.size()
 if n<2:return
 var median_ms:float=sorted[int(n*.5)];var p95_ms:float=sorted[mini(n-1,int(ceil(n*.95))-1)]
 var total_transitions:int=0;for tree in dynamic_trees:total_transitions+=tree.transitions
 var stats:Dictionary={"elapsed_s":elapsed(),"target_s":duration_s,"complete":done,"frames":frame_count,"median_fps":1000./maxf(.001,median_ms),"p95_frame_ms":p95_ms,"mean_fps":frame_count/maxf(.001,elapsed()),"frames_over_40ms":frames_ms.filter(func(v):return v>40.).size(),"distance_m":walk_distance,"loops":cycles,"door_opened_with_E":door_event,"tree_lod_transitions":total_transitions,"grass_lod":grass_field.metrics(),"static_memory_bytes":OS.get_static_memory_usage(),"output_size":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"internal_scale":get_viewport().scaling_3d_scale}
 samples.append(stats)
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"current":stats,"samples":samples,"actual_route":route,"desktop_proxy":true},"\t"));f.close()
 print("A25_SUSTAINED_PROGRESS ",stats.elapsed_s," sec median FPS ",stats.median_fps," p95 ms ",stats.p95_frame_ms," cycles ",cycles," distance ",walk_distance)
 if rendered:
  var im:=get_viewport().get_texture().get_image();im.save_png(out.path_join("capture-%03d.png"%int(elapsed())))
func run_route()->void:
 assert(rendered,"sustained profile requires rendered desktop proxy")
 for i in range(20):await get_tree().physics_frame
 started=Time.get_ticks_usec();previous=started;previous_pos=player.position;running=true
 await walk_to(3.9,15.0,"stone approach");await walk_to(3.35,11.7,"ramp approach");await walk_to(3.35,10.14,"deck entry")
 player.set_orientation(0.,-.08)
 for i in range(8):await get_tree().physics_frame
 var door:=house.doors["front-entry"] as EstateDoor
 assert(player.focused_interactable==door,"real E raycast front entry")
 Input.action_press("interact")
 for i in range(3):await get_tree().physics_frame
 Input.action_release("interact")
 for i in range(76):await get_tree().physics_frame
 assert(door.opened and not door.moving);door_event=true;route.append({"event":"actual E gate opened"})
 await walk_to(3.35,8.1,"living arrival")
 while elapsed()<duration_s:
  for p in [[3.35,10.14],[3.35,11.7],[3.9,15.0],[3.35,18.2],[3.9,15.0],[3.35,11.7],[3.35,10.14],[3.35,8.1]]:
   if elapsed()>=duration_s:break
   await walk_to(p[0],p[1],"sustained loop")
  cycles+=1
 running=false;Input.action_release("forward");report(true);print("A25_SUSTAINED_OK ",elapsed()," seconds ",cycles," cycles");get_tree().quit()
