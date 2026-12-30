extends "res://estate_integrated_a124_farm_life_review.gd"
## Same actual R5 world, motor and pose tick; A/B raster switches ONLY the two visual sibling nodes while frozen. No default install.
const WALK_VISUAL=preload("res://r21_walk_visual_diagnostic.gd")
var candidate
var camera_r21:Camera3D
var out_r21:String
var shots_r21:Array=[]
var route_r21:Array=[]
var failure_r21:bool=false
const MATERIAL=preload("res://r26_groom_diagnostic.gd")
var adapter
var capture_weather:Dictionary={}
var original_clock:Dictionary={}
func a33_path()->String:return "user://ely-r26r2-avatar-world-qa-save.json"
func settings_path()->String:return "user://ely-r26r2-avatar-world-qa-settings.json"
func control_path()->String:return "user://ely-r26r2-avatar-world-qa-controls.json"
func write_a30_save()->bool:return false
func fail_r21(reason:String)->void:
 failure_r21=true
 if InputMap.has_action("forward"):Input.action_release("forward")
 if is_instance_valid(candidate):candidate.hide()
 if adapter!=null:adapter.mode("R21")
 if is_instance_valid(player) and is_instance_valid(player.human_model):player.human_model.show()
 get_tree().paused=false;push_error("R26R2_WORLD_REJECTED "+reason)
 if not out_r21.is_empty():write_r21("rejected.json",{"reason":reason,"route":route_r21,"shots":shots_r21})
 get_tree().quit(1)
func write_r21(file:String,data:Variant)->void:
 var f:=FileAccess.open(out_r21.path_join(file),FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(data,"\t"));f.close()
func _ready()->void:
 out_r21=OS.get_environment("ELY_R26R2_WORLD_OUT")
 if DisplayServer.get_name()=="headless" or out_r21.is_empty():fail_r21("native raster and explicit output required");return
 if DirAccess.make_dir_recursive_absolute(out_r21)!=OK:fail_r21("output unavailable");return
 if FileAccess.file_exists(a33_path()) or FileAccess.file_exists(settings_path()) or FileAccess.file_exists(control_path()):fail_r21("isolated fresh user files required");return
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 if not simulation_fault.is_empty() or not player.human_candidate or not player.human_source_path.contains("a94") or not source_ready8 or not source_ready12:fail_r21("canonical review/A94 source not ready");return
 candidate=WALK_VISUAL.new();candidate.name="R26R2_ONLY_R21_GROOM_REVIEW";player.avatar.add_child(candidate)
 if not candidate.call("install",player):fail_r21("exact R21 asset/rig mismatch");return
 adapter=MATERIAL.new();if not adapter.install(candidate.model):fail_r21("exact R26R2 groom mesh binding mismatch");return
 write_r21("groom-setup.json",adapter.setup_proof)
 camera_r21=Camera3D.new();camera_r21.name="R26R2_Matched_Camera";camera_r21.fov=43.;add_child(camera_r21)
 get_window().size=Vector2i(1280,720);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 call_deferred("run_r21")
func xyz(p:Vector3)->Array:return [p.x,p.y,p.z]
func state_r21()->Dictionary:
 var col:Array=[];var rig_rows:Array=[]
 for i in range(candidate.rig.get_bone_count()):rig_rows.append(str(candidate.rig.get_bone_pose(i)))
 for c in player.find_children("*","CollisionShape3D",true,false):
  var o:=c as CollisionShape3D;col.append([str(o.get_path()),str(o.global_transform),o.disabled,o.shape.get_instance_id()])
 return {"position":xyz(player.global_position),"velocity":xyz(player.velocity),"real_velocity":xyz(player.get_real_velocity()),"player_rotation":xyz(player.rotation),"floor":player.is_on_floor(),"normal":xyz(player.get_floor_normal()),"camera":str(camera_r21.global_transform),"clock":simulation_climate.clock.game_ms,"motor_source":player.get_script().resource_path,"source_clip":player.motion_state,"source_phase":player.human_animator.current_animation_position,"colliders":col,"candidate_phase":candidate.phase_seconds,"candidate_distance":candidate.travelled,"candidate_pose_digest":JSON.stringify(rig_rows).sha256_text(),"candidate_model_transform":str(candidate.model.global_transform),"fov":camera_r21.fov}
func select_weather(wanted:String)->bool:
 original_clock=simulation_climate.clock.state().duplicate(true)
 var seed:int=simulation_climate.seed_value
 var start:int=simulation_climate.clock.start_local_unix
 for day in range(365):
  var elapsed:int=day*86400000+36000000
  var hist:Dictionary=simulation_climate.history.sample(float(start)+float(elapsed)/1000.,seed)
  if hist.is_empty():continue
  var qualifies:bool=float(hist.rain_mm_per_hr)<.25 and (float(hist.cloud_cover_pct)<40. if wanted=="day-clear" else float(hist.cloud_cover_pct)>85.)
  if not qualifies:continue
  var next:Dictionary=original_clock.duplicate(true);next.elapsed_game_ms=elapsed;next.fractional_game_ms=0.
  if not simulation_climate.clock.restore(next):return false
  simulation_climate._sync();climate_director.apply_sample();apply_a55_sample(climate.sample())
  capture_weather={"label":wanted,"cloud_cover_pct":float(hist.cloud_cover_pct),"rain_mm_per_hr":float(hist.rain_mm_per_hr),"source_local_unix":hist.source_local_unix,"actual_history_sample":true,"day":day}
  return true
 return false
func restore_weather()->bool:
 if not simulation_climate.clock.restore(original_clock):return false
 simulation_climate._sync();climate_director.apply_sample();apply_a55_sample(climate.sample())
 return simulation_climate.clock.state()==original_clock
func measure_frames()->Dictionary:
 var draws:Array=[];var prim:Array=[];var ms:Array=[];var t:int=Time.get_ticks_usec()
 for i in range(8):
  await RenderingServer.frame_post_draw
  var n:int=Time.get_ticks_usec();ms.append(float(n-t)/1000.);t=n
  draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  prim.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 return {"software_X11_not_mobile":true,"frame_ms":ms,"draw_calls":draws,"render_primitives":prim}
func capture_r21(tag:String)->bool:
 # Compare the exact same R21 avatar, motion pose, world and camera. Only reversible mesh swaps vary.
 if not candidate.valid_walk or not player.is_on_floor():return false
 var p:=player.global_position;var rig:Skeleton3D=candidate.rig;var li:int=rig.find_bone("Bip01 LEye");var ri:int=rig.find_bone("Bip01 REye")
 if li<0 or ri<0:fail_r21("source eye bones missing");return false
 var eye_center:Vector3=(rig.to_global(rig.get_bone_global_pose(li).origin)+rig.to_global(rig.get_bone_global_pose(ri).origin))*.5
 var forward:Vector3=candidate.model.global_basis*Vector3.BACK;var right:Vector3=candidate.model.global_basis*Vector3.RIGHT
 var old_pause:bool=get_tree().paused;get_tree().paused=true;player.human_model.hide();candidate.show()
 if not select_weather("day-clear" if tag.begins_with("source-lawn") else "overcast"):get_tree().paused=old_pause;fail_r21("actual historical daylight selection");return false
 for distance in ["close","medium"]:
  if distance=="close":
   camera_r21.fov=35.;camera_r21.global_position=eye_center+forward*.82+right*.30+Vector3.UP*.02;camera_r21.look_at(eye_center-Vector3.UP*.055)
  else:
   camera_r21.fov=43.;camera_r21.global_position=p+forward*1.8+right*1.6+Vector3.UP*.85;camera_r21.look_at(p+Vector3.UP*.87)
  camera_r21.make_current();var before:Dictionary=state_r21();var paths:Array=[]
  for mode in ["R21","R26-near","R26-mid"]:
   if not adapter.mode(mode):get_tree().paused=old_pause;fail_r21("mesh swap state "+mode);return false
   for i in range(4):await RenderingServer.frame_post_draw
   var cost:Dictionary=await measure_frames()
   var im:=get_viewport().get_texture().get_image();var name:String=tag+"-"+str(distance)+"-"+str(mode)+".png"
   if im==null or im.is_empty() or im.save_png(out_r21.path_join(name))!=OK:get_tree().paused=old_pause;fail_r21("native image write");return false
   paths.append({"mode":mode,"file":name,"size":[im.get_width(),im.get_height()],"exact_state":state_r21()==before,"groom":adapter.evidence(),"diagnostic_render_cost":cost})
  if not adapter.mode("R21"):get_tree().paused=old_pause;fail_r21("mesh restore");return false
  var exact:bool=paths.all(func(q):return bool(q.exact_state))
  shots_r21.append({"label":tag,"weather":capture_weather.duplicate(true),"distance":distance,"matched_state":before,"same_state":exact,"files":paths,"original_restored":adapter.evidence()});write_r21("shots.json",shots_r21)
  if not exact:get_tree().paused=old_pause;fail_r21("matched state changed during capture");return false
 if not restore_weather():get_tree().paused=old_pause;fail_r21("historical weather clock restore");return false
 player.human_model.show();candidate.hide();get_tree().paused=old_pause;player.set_pov(true);return true
func move_r21(target:Vector3,label:String,with_shots:bool)->bool:
 var initial:=player.global_position;var distance:=Vector2(target.x-initial.x,target.z-initial.z).length();var limit:=ceili(distance/1.45*60.*1.8)+120
 var first:float=candidate.travelled;var captured:int=0;var frames:int=0
 Input.action_press("forward")
 for i in range(limit):
  var d:=target-player.global_position;d.y=0.;if d.length()<.115:break
  player.set_orientation(atan2(-d.x,-d.z),-.055);await get_tree().physics_frame;frames+=1
  if with_shots and captured<1 and candidate.valid_walk and candidate.travelled-first>.65:
   if not await capture_r21(label+"-%02d"%captured):
    if failure_r21:return false
   else:captured+=1
 Input.action_release("forward");for i in range(6):await get_tree().physics_frame
 var error:=Vector2(target.x-player.position.x,target.z-player.position.z).length();route_r21.append({"label":label,"start":xyz(initial),"target":xyz(target),"actual":xyz(player.global_position),"endpoint_error_m":error,"actual_forward_input_frames":frames,"candidate_walk_m":candidate.travelled-first,"captures":captured});write_r21("route.json",route_r21)
 if error>=.48:fail_r21("real motor route endpoint "+label);return false
 return true
func run_r21()->void:
 player.set_pov(true);await wait_ticks(12)
 # Known inherited real A30/A94 route through existing homestead, no teleport or collision rewrite.
 if not await move_r21(home_target(3.9,15.),"source-lawn",true):return
 if not await move_r21(home_target(3.35,11.7),"source-ramp",true):return
 if not await move_r21(home_target(3.35,10.14),"source-deck",false):return
 candidate.hide();player.human_model.show()
 if shots_r21.size()!=4 or candidate.frames_active<30:fail_r21("insufficient real walk evidence");return
 if candidate.max_removed_root_error>.001:fail_r21("candidate double counted root translation");return
 if not adapter.mode("R21") or not adapter.unchanged():fail_r21("original R21 mesh restore or body identity mismatch");return
 write_r21("proof.json",{"actual_world":true,"renderer":DisplayServer.get_name(),"candidate_stage_only":true,"original_A94_motor_and_collision_preserved":true,"exact_same_pose_camera_triplets":shots_r21.size(),"groom_setup":adapter.setup_proof,"exact_R21_appearance_restored":adapter.evidence(),"original_A94_kept_for_idle_jog_actions":true,"native_raster":true,"technical_source_proof_sha256":candidate.receipt.proof_archive_sha256,"travelled_m":candidate.travelled,"walk_cycles":candidate.cycle_count,"active_ticks":candidate.frames_active,"root_removed_error_m":candidate.max_removed_root_error,"shots":shots_r21,"route":route_r21,"visual_acceptance":false,"physical_slope_acceptance":false});print("R26R2_ACTUAL_WORLD_DIAGNOSTIC_COMPLETE ",shots_r21.size()," groom LOD triplets and ",candidate.travelled," m");get_tree().quit()
