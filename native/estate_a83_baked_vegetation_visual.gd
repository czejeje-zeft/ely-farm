extends "res://estate_a71.gd"
const Veg=preload("res://estate_vegetation_a83_baked.gd")
var replacement83:Node3D
var rows83:Array=[]
var movement:Array=[]
var target83:int=-1
func a33_path()->String:return "user://elyfarm-a83-baked-vegetation-qa.json"
func _ready()->void:
 await super._ready();assert(DisplayServer.get_name()!="headless")
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/vegetation-a83/compatibility");DirAccess.make_dir_recursive_absolute(out_a30);lookdev_mode=true;climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED;get_viewport().scaling_3d_scale=.8;player.set_pov(false);call_deferred("review83")
func capture83(at:Vector2,t:Vector3,tag:String)->void:
 await staged_view(at,t);lawn_a54.refresh(true);stream_a54.refresh(true);gm66.refresh(true);gravel66.refresh(true);replacement83.refresh(true)
 var row:=await measure(tag,"a83-baked");row["vegetation"]=replacement83.proof();row["scale"]=get_viewport().scaling_3d_scale;rows83.append(row)
func walk83(action:String,end_z:float)->Dictionary:
 # Actual player input and physics, never teleport during the leg. Camera
 # remains pointed at the canonical tree so both LOD thresholds are crossed.
 player.set_orientation(PI,-.10);var first:=player.position;var last:=Time.get_ticks_usec();var intervals:Array[float]=[];var seen:Array=[];var previous_mode:String="";var samples:Array=[];var switch_start:int=replacement83.switches.size();Input.action_press("run");Input.action_press(action)
 for i in range(800):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();var ms:=float(now-last)/1000.;last=now;intervals.append(ms)
  var mode:String=str(replacement83.active[target83].mode) if replacement83.active.has(target83) else "card"
  if mode!=previous_mode:
   seen.append(mode);samples.append({"mode":mode,"frame_ms":ms,"position":str(player.position),"distance_m":absf(player.position.z-67.)});previous_mode=mode
  if (action=="back" and player.position.z<=end_z) or (action=="forward" and player.position.z>=end_z):break
 Input.action_release(action);Input.action_release("run");player.velocity=Vector3.ZERO
 for i in range(25):await RenderingServer.frame_post_draw
 var final_mode:String=str(replacement83.active[target83].mode) if replacement83.active.has(target83) else "card"
 if final_mode!=previous_mode:seen.append(final_mode);samples.append({"mode":final_mode,"settled_after_input":true,"position":str(player.position)})
 var end:=player.position;intervals.sort();var reached:bool=absf(end.z-end_z)<.8
 return {"input":action,"start":str(first),"end":str(end),"travel_m":first.distance_to(end),"reached":reached,"lod_sequence":seen,"lod_events":samples,"frames":intervals.size(),"median_frame_ms":intervals[intervals.size()/2],"p95_frame_ms":intervals[int(intervals.size()*.95)],"worst_frame_ms":intervals.back(),"switches":replacement83.switches.slice(switch_start)}
func review83()->void:
 var f:EstateFoliage=geometry.foliage;var c:Dictionary={}
 for i in range(f.candidates.size()):
  var t:Dictionary=f.candidates[i];var p:Vector3=t.position
  if Vector2(p.x+200.,p.z+125.).distance_to(Vector2(177.,192.))<.01:c=t;target83=i;break
 assert(not c.is_empty());set_time_a55(1935.)
 replacement83=Veg.new();geometry.add_child(replacement83);replacement83.install(f);replacement83.climate(climate.sample())
 var base:=Vector2(177.,192.);var h:float=c.height;var tgt:=geometry.v(base.x,base.y,h*.47)
 await capture83(base+Vector2(0.,-17.),tgt,"corridor-tree-mid");await capture83(base+Vector2(0.,-7.1),tgt,"corridor-tree-close")
 await staged_view(base+Vector2(0.,-6.2),tgt);replacement83.refresh(true);assert(replacement83.active[target83].mode=="eco")
 movement.append(await walk83("back",42.));movement.append(await walk83("forward",61.2))
 var fs:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE)
 fs.store_string(JSON.stringify({"actual_native":true,"canonical_target":target83,"fixed_scale":get_viewport().scaling_3d_scale,"movement":movement,"samples":rows83,"vegetation":replacement83.proof(),"a55_unchanged":lights_a55.fixture_count==45 and not use_a56_facade(),"animals_alive":living.agents.size()==206,"fish_alive":fish_school.fish.size()==60},"\t"));fs.close()
 print("A83_MOVEMENT_PROOF ",movement);assert(movement[0].reached and movement[1].reached and movement[0].lod_sequence.has("eco") and movement[0].lod_sequence.has("mid") and movement[0].lod_sequence.has("card") and movement[1].lod_sequence.has("eco") and movement[1].lod_sequence.has("mid") and movement[1].lod_sequence.has("card"),"both actual LOD corridors must be traversed")
 assert(replacement83.proof().runtime_mesh_edits==0 and replacement83.proof().all_exact_tree_sites==1130 and replacement83.proof().retained_legacy_background_sites==1087);print("A83_BAKED_NATIVE_PASS");get_tree().quit()
