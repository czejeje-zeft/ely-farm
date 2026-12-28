extends "res://estate_a99_avatar_blink_candidate.gd"
# Independent real estate movement-only successor on stable A86 source.
# A90R2 solver was native and Linux verified by stricter A90R3 route; no
# A80 visual/source substitution, no A94 blink or A91 nail additions.
const MotionPlayer=preload("res://estate_player_a94_stable_blink.gd")
var blink_samples:Array=[];var last_blink_count:int=0;var blink_events:Array=[];var blink_peak:float=0.
const SoleSource=preload("res://avatar_a90_sole_profile.gd")
var source_sole:=SoleSource.new();var motion_rig:Skeleton3D;var sample_motion:bool=false;var route_segment:String="";var movement_samples:Array=[];var movement_physics_ticks:int=0;var motion_output:String;var sampled_views:Dictionary={};var review_cam:Camera3D
func create_player()->EstatePlayer:return MotionPlayer.new()
func a33_path()->String:return "user://elyfarm-a94-blink-world-qa-save.json"
func settings_path()->String:return "user://elyfarm-a94-blink-world-qa-settings.json"
func _ready()->void:
 await super._ready();assert(player.human_source_path.ends_with("farmer-a28-blink-eco.glb") or player.human_source_path.ends_with("farmer-a28-blink-detail.glb"),"stable A28 source authored blink only")
 motion_output=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a94-blink-world/"+("headless" if DisplayServer.get_name()=="headless" else "compatibility"));DirAccess.make_dir_recursive_absolute(motion_output);out_a30=motion_output
 motion_rig=player.human_model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;assert(source_sole.initialize(motion_rig));review_cam=Camera3D.new();review_cam.name="ActualSourceFootContactReview";add_child(review_cam)
 if "--a94-blink-resume" in OS.get_cmdline_user_args():call_deferred("verify_motion_resume")
 else:call_deferred("actual_motion_route")
func sample_actual_motion()->void:
 if not is_instance_valid(player):return
 var b:Dictionary=player.call("authored_blink_metrics");assert(b.ready)
 for shape in b.actual_shapes:assert(absf(float(shape.actual_imported_weight)-float(b.weight))<.00001)
 if b.blink_count>last_blink_count:last_blink_count=b.blink_count;blink_events.append({"actual_physics_sec":b.simulation_seconds,"count":b.blink_count})
 blink_peak=maxf(blink_peak,float(b.weight));if b.weight>0.001:blink_samples.append({"weight":b.weight,"motion":player.motion_state,"has_can":candidate_inventory.equipped=="watering-can"})
 if not sample_motion:return
 movement_physics_ticks+=1;if movement_physics_ticks%3!=0 or not player.is_on_floor():return
 var proof:Dictionary=player.call("ground_support_metrics")
 for side in proof.support:
  var s:Dictionary=proof.support[side];if float(s.weight)<.88:continue
  var exact:Dictionary=source_sole.exact_sample_clearance(player,side);if int(exact.get("n",0))<20:continue
  movement_samples.append({"segment":route_segment,"actual_position":str(player.global_position),"clip":player.motion_state,"side":side,"floor_normal":str(player.get_floor_normal()),"solver":s,"actual_source_sole":exact})
  var label:String=route_segment.replace(" ","-")+"-"+side
  if DisplayServer.get_name()!="headless" and not sampled_views.has(label) and sampled_views.size()<8 and ("flagstone" in route_segment or "ramp" in route_segment):
   sampled_views[label]=true;player.avatar.show();if is_instance_valid(player.first_view_root):player.first_view_root.hide()
   review_cam.global_position=player.global_position+Vector3(1.6,.68,-1.5);review_cam.look_at(player.global_position+Vector3.UP*.65);review_cam.fov=43.;review_cam.make_current()
   RenderingServer.frame_post_draw.connect(func():
    if is_instance_valid(player):assert(get_viewport().get_texture().get_image().save_png(motion_output.path_join(label+".png"))==OK);player.set_pov(player.third_person),CONNECT_ONE_SHOT)
func walk_motion(target:Vector3,label:String)->void:
 route_segment=label;sample_motion=true;await walk_a30(target,label);sample_motion=false
func send_key(code:Key)->void:
 var k:=InputEventKey.new();k.physical_keycode=code;k.keycode=code;k.pressed=true;get_viewport().push_input(k,true);await wait_ticks(3);k=InputEventKey.new();k.physical_keycode=code;k.keycode=code;k.pressed=false;get_viewport().push_input(k,true);await wait_ticks(3)
func actual_motion_route()->void:
 get_tree().physics_frame.connect(sample_actual_motion)
 player.set_pov(false);await wait_ticks(12)
 var pos:=home.to_global(home.stone_positions[7]);var ray:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.30,pos-Vector3.UP*.10,1,[player.get_rid()]);var stone_hit:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(ray);assert(not stone_hit.is_empty() and stone_hit.collider.get_parent()==stone60,"real flagstone collider unchanged")
 await walk_motion(home_target(3.9,15.),"actual flagstone path");await walk_motion(home_target(3.35,11.7),"actual porch ramp");await walk_motion(home_target(3.35,10.14),"actual deck");await walk_motion(home_target(2.5,11.4),"actual watering can bench")
 await aim_a30(home.tool_can.global_position+Vector3.UP*home.tool_can.bounds.size.y*.53);assert(player.focused_interactable==home.tool_can);await tap_a30("interact");await tap_a30("equip_toggle");assert(candidate_inventory.equipped=="watering-can");await wait_ticks(25)
 var first:Dictionary=player.call("grip_metrics");assert(first.active and first.finger_target_error_deg<2. and first.first_handle_attachment_error_m<.002);await tap_pov86();assert(player.third_person)
 await walk_motion(home_target(3.35,10.14),"actual carry deck");await walk_motion(home_target(3.35,11.7),"actual carry ramp down");await walk_motion(home_target(3.9,15.),"actual carry flagstones");await wait_ticks(12)
 var third:Dictionary=player.call("grip_metrics");assert(third.active and third.finger_target_error_deg<2. and third.wrist_handle_attachment_error_m<.004)
 var initial_y:float=player.global_position.y;var max_y:float=initial_y;var airborne:int=0;await tap_a30("jump")
 for i in range(55):
  await get_tree().physics_frame;max_y=maxf(max_y,player.global_position.y)
  if not player.is_on_floor():
   airborne+=1;assert(player.call("plant_metrics").clip.is_empty(),"no source stance lock airborne");var g:Dictionary=player.call("grip_metrics");assert(g.finger_target_error_deg<2. and g.wrist_handle_attachment_error_m<.004)
 await wait_ticks(18);assert(player.is_on_floor() and airborne>10 and max_y-initial_y>.70)
 assert(blink_events.size()>=2 and blink_peak>=.749 and blink_samples.size()>10,"actual source blink timing during physical route")
 for n in player.first_view_root.find_children("*","MeshInstance3D",true,false):assert((n as MeshInstance3D).get_blend_shape_count()==0,"first person source unaffected")
 await tap_pov86();assert(not player.third_person);await send_key(KEY_ESCAPE);assert(pause_ui.visible and not player.control_enabled);var p0:=player.global_position;var a0:Dictionary=player.call("physics_animation_metrics");var b0:Dictionary=player.call("authored_blink_metrics");await wait_ticks(24);var a1:Dictionary=player.call("physics_animation_metrics");var b1:Dictionary=player.call("authored_blink_metrics");assert(b1.shape_ticks==b0.shape_ticks and b1.weight==b0.weight and b1.simulation_seconds==b0.simulation_seconds);assert(p0.distance_to(player.global_position)<.001 and a0.actual_source_advance_ticks==a1.actual_source_advance_ticks)
 # Actual Save estate button click while paused, unique QA save only.
 var save_button:Button
 for b in pause_ui.find_children("*","Button",true,false):
  if b.text=="Save estate":save_button=b;break
 assert(save_button!=null);var pp:=save_button.get_global_rect().get_center();var ev:=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.position=pp;ev.global_position=pp;ev.pressed=true;get_viewport().push_input(ev,true);await get_tree().process_frame;ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.position=pp;ev.global_position=pp;ev.pressed=false;get_viewport().push_input(ev,true);await wait_ticks(5)
 var saved:=GameState.read_json(save_path);assert(saved.get("version",0)==2 and saved.get("inventory",{}).get("equipped","")==candidate_inventory.equipped,"actual Save input equipped state matches")
 var records:Dictionary=saved.inventory.get("items",{});assert(records.size()==candidate_inventory.items.size(),"actual Save unique inventory count")
 for id in candidate_inventory.items:
  var rec:Dictionary=records.get(id,{});var current:Dictionary=candidate_inventory.items[id];assert(rec.get("kind","")==current.kind and rec.get("location","")==current.location and rec.get("position",[]).size()==3,"actual Save item identity/location")
  var xyz:=Vector3(float(rec.position[0]),float(rec.position[1]),float(rec.position[2]));assert(xyz.distance_to(candidate_inventory.world_position(id))<.001,"actual Save item position")
 var saved_pos:=Vector3(float(saved.position[0]),float(saved.position[1]),float(saved.position[2]));assert(saved_pos.distance_to(player.global_position)<.001,"actual Save player position")
 var resume_button:Button
 for b in pause_ui.find_children("*","Button",true,false):
  if b.text=="Resume":resume_button=b;break
 assert(resume_button!=null,"actual Resume button in pause menu")
 var rp:=resume_button.get_global_rect().get_center();var me:=InputEventMouseMotion.new();me.position=rp;me.global_position=rp;get_viewport().push_input(me,true);ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.position=rp;ev.global_position=rp;ev.pressed=true;get_viewport().push_input(ev,true);await get_tree().process_frame;ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.position=rp;ev.global_position=rp;ev.pressed=false;get_viewport().push_input(ev,true);await wait_ticks(8)
 print("A90_ACTUAL_RESUME_BUTTON_PROOF ",pause_ui.visible," control ",player.control_enabled," animation ",player.call("physics_animation_metrics"))
 assert(not pause_ui.visible and player.control_enabled,"actual Resume GUI restored player control")
 var a2:Dictionary=player.call("physics_animation_metrics");assert(a2.duplicate_source_advance_ticks==0,"source animation double-advance")
 assert(a2.actual_source_advance_ticks>a1.actual_source_advance_ticks,"source animation resumed after real GUI Resume");assert(player.call("authored_blink_metrics").shape_ticks>b1.shape_ticks)
 var clearances:Array=[];var penetrations:Array=[];var support_slope:Array=[]
 for q in movement_samples:clearances.append(absf(q.actual_source_sole.min_clearance_m));penetrations.append(q.actual_source_sole.max_penetration_m);support_slope.append(q.solver.actual_floor_slope_deg)
 assert(movement_samples.size()>20,"real estate source shoe samples")
 var f:=FileAccess.open(motion_output.path_join("actual-world-source-contact.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":DisplayServer.get_name()!="headless","source":player.human_source_path,"real_physical_route_m":travel_m,"real_flagstone_hit":str(stone_hit.position),"samples":movement_samples,"support_sample_count":movement_samples.size(),"max_actual_slope_deg":support_slope.max(),"max_penetration_m":penetrations.max(),"max_absolute_gap_m":clearances.max(),"first_grip":first,"third_grip":third,"jump_peak_m":max_y-initial_y,"air_ticks":airborne,"pause_source_stopped":true,"actual_save_button":true,"actual_resume_button":true,"saved_position":saved.position,"saved_grip":saved.inventory,"runtime":player.call("ground_support_metrics"),"actual_authored_blink_events":blink_events,"actual_peak_shape":blink_peak,"actual_blink_samples":blink_samples,"first_person_unchanged":true},"\t"));f.close();print("A94_ACTUAL_WORLD_BLINK_MOTION_PASS ",movement_samples.size()," route ",travel_m," max penetration ",penetrations.max()," max slope ",support_slope.max());get_tree().quit()
func verify_motion_resume()->void:
 assert(loaded.get("version",0)==2 and candidate_inventory.equipped=="watering-can" and not player.third_person);await wait_ticks(24);var g:Dictionary=player.call("grip_metrics");assert(player.call("authored_blink_metrics").ready);assert(g.active and g.finger_target_error_deg<2. and g.wrist_handle_attachment_error_m<.004);await tap_pov86();assert(player.third_person)
 get_tree().physics_frame.connect(sample_actual_motion);await walk_motion(home_target(3.35,11.7),"continued actual flagstone ramp");await walk_motion(home_target(3.35,10.14),"continued actual porch deck");await walk_motion(home_target(3.35,11.7),"continued actual ramp down");await walk_motion(home_target(3.9,15.),"continued actual flagstone return");await wait_ticks(12);assert(movement_samples.size()>20 and player.call("grip_metrics").finger_target_error_deg<2.);await tap_a30("drop_equipped");assert(candidate_inventory.equipped.is_empty());var f:=FileAccess.open(motion_output.path_join("actual-world-resume-source-contact.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":DisplayServer.get_name()!="headless","source":player.human_source_path,"continued_real_route_m":travel_m,"samples":movement_samples,"actual_visible_avatar_capture_tags":sampled_views.keys(),"source_grip_restored":g,"actual_drop":true,"actual_authored_blink_events":blink_events,"actual_peak_shape":blink_peak,"actual_blink_samples":blink_samples},"\t"));f.close();print("A94_ACTUAL_WORLD_BLINK_CONTINUE_PASS ",g," actual source samples ",movement_samples.size()," route ",travel_m);get_tree().quit()
