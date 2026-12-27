extends "res://play_a29.gd"
# Same actual input route, same camera/weather, dry vs ponded surface.
var sampling:bool=false
var frame_ms:Array[float]=[]
var last_us:int=0
var frames_drawn:int=0
var walked_m:float=0.
var previous_position:Vector3
var checkpoints:Array=[]
func _ready()->void:
 super._ready();call_deferred("benchmark")
func _process(dt:float)->void:
 super._process(dt)
 if sampling:
  var t:int=Time.get_ticks_usec();if last_us>0:frame_ms.append(float(t-last_us)/1000.)
  last_us=t;frames_drawn+=1;walked_m+=previous_position.distance_to(player.global_position);previous_position=player.global_position
func phase(label:String,wet:bool,target_seconds:float=0.)->Dictionary:
 moisture=SurfaceMoistureA29.new()
 if wet:
  for i in range(24):moisture.advance(1.,1.)
 weather.clock.running=false;weather.clock.absolute_minute=620.;weather.apply_sample();apply_wet()
 await walk_to(3.9,15.,"prepare "+label);for i in range(12):await get_tree().physics_frame
 var upd:int=reflection.updates if reflection else 0;var start:int=Time.get_ticks_msec();frame_ms.clear();last_us=0;frames_drawn=0;walked_m=0.;previous_position=player.global_position;sampling=true
 var loops:int=0;var last_checkpoint:float=0.
 while loops<6 or (target_seconds>0. and float(Time.get_ticks_msec()-start)/1000.<target_seconds):
  await walk_to(3.35,11.7,label+" inward "+str(loops));await walk_to(3.9,15.,label+" outward "+str(loops));loops+=1
  var elapsed:float=float(Time.get_ticks_msec()-start)/1000.
  if target_seconds>0. and elapsed-last_checkpoint>=60.:
   last_checkpoint=elapsed;var copy:=frame_ms.duplicate();copy.sort();checkpoints.append({"seconds":elapsed,"loops":loops,"walk_m":walked_m,"median_fps":1000./copy[copy.size()/2],"p95_frame_ms":copy[int(copy.size()*.95)],"reflection_updates":reflection.updates-upd});var cp:=FileAccess.open(out.path_join("sustained-wet-checkpoints.json"),FileAccess.WRITE);cp.store_string(JSON.stringify(checkpoints,"\t"));cp.close();print("A29_WET_CHECKPOINT ",checkpoints[-1])
 sampling=false;var duration:float=float(Time.get_ticks_msec()-start)/1000.;frame_ms.sort();assert(frame_ms.size()>100 and duration>15.,"actual rendered moving route")
 var sum:float=0.;for x in frame_ms:sum+=x
 var result:={"label":label,"dry_or_wet_surface":moisture.state(),"actual_seconds":duration,"frames":frame_ms.size(),"mean_fps":1000.*frame_ms.size()/sum,"median_fps":1000./frame_ms[frame_ms.size()/2],"p95_frame_ms":frame_ms[int(frame_ms.size()*.95)],"reflection_updates":(reflection.updates-upd if reflection else 0),"loops":loops,"actual_walk_m":walked_m,"viewport_size":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"physical_android":false}
 print("A29_PERF_PHASE ",result);return result
func benchmark()->void:
 assert(rendered and is_instance_valid(reflection));begin(false)
 if "--a29-sustained" in OS.get_cmdline_user_args():
  var sustained:=await phase("sustained-wet",true,600.);var sf:=FileAccess.open(out.path_join("sustained-wet-perf.json"),FileAccess.WRITE);sf.store_string(JSON.stringify({"wet":sustained,"checkpoints":checkpoints,"target_seconds":600.,"median_target_fps":30.,"p95_target_ms":40.,"passes_desktop_proxy":sustained.median_fps>=30. and sustained.p95_frame_ms<=40.,"physical_android":false},"\t"));sf.close();print("A29_WET_SUSTAINED_OK ",sustained);get_tree().quit();return
 var dry:=await phase("dry",false);var wet:=await phase("wet",true);assert(dry.reflection_updates==0 and wet.reflection_updates>8,"actual reflection runtime gating")
 var f:=FileAccess.open(out.path_join("wet-dry-perf.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"renderer":RenderingServer.get_current_rendering_method(),"dry":dry,"wet":wet,"note":"short same actual desktop-proxy route, not sustained 10 minute or Android performance"},"\t"));f.close();print("A29_WET_DRY_PERF_OK");get_tree().quit()
