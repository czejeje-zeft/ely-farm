extends "res://needs_stations_a100_r2_qa.gd"
# Same shared canonical action and actual keyboard/UI input. Chair pull/sit,
# actual seated dining, stand and physical replace. No actor teleport after setup.
const SeatHouse=preload("res://house_a115_r61_seating_overlay.gd")
const SeatActor=preload("res://estate_player_a94_stable_blink.gd")
const SeatNeeds=preload("res://needs_stations_a115_r5_recovery.gd")
func _ready()->void:
 h=SeatHouse.new();h.position=Vector3(-70.5,.04,-90.);add_child(h);h.build();h.body_box(h.shell,Vector3(60,.10,60),Vector3(0,-.05,0))
 actor=SeatActor.new();actor.position=at(Vector2(4.67,6.2));actor.interaction_enabled=true;add_child(actor)
 var body:=actor.avatar.get_child(0) as MeshInstance3D;var face:=actor.avatar.get_child(1) as MeshInstance3D
 actor.setup_human_candidate(body,face,"res://assets/generated/human-a28/farmer-a28-eco.glb");actor.set_pov(true);assert(actor.human_candidate)
 call_deferred("run")
func plane(world:Vector3)->Vector2:
 var p:=h.to_local(world);return Vector2(p.x+7.5,p.z+9.)
func wait_state(test:Callable,ticks:int)->bool:
 for i in range(ticks):
  if test.call():return true
  await frames(1)
 return false
func actual_e_target(target:EstateInteractable)->void:
 await aim(target.global_position);assert(actor.focused_interactable==target,"Actual focus "+str(target.name)+" got "+str(actor.focused_interactable));await tap()
func run()->void:
 await frames(8);assert(actor.is_on_floor() and stand_clear(actor.global_position+Vector3.UP*.035))
 assert(h.metrics().hits>0 and h.metrics().enabled and h.seat_source_proof.ok and h.r6_spine_count==206 and h.r6_soft_goods.size()==9 and h.r6_source_contacts.size()==3 and h.doors.size()==12 and h.window_count==17 and h.furniture_count==51)
 climate=Climate.new();assert(climate.initialize({"version":1,"absolute_minute":600.,"seed":149217}));runtime=Shared.new();assert(runtime.initialize(climate));needs=Needs.new();assert(needs.reset_at(climate.absolute_minute));bridge=Bridge.new()
 station=SeatNeeds.new();h.add_child(station);utility=station.utility_schema(0);assert(bridge.setup(runtime.director.goods,climate.clock,needs,utility,"meal-reserve"));source_layout=station.install(h,actor,bridge);station.sleep_skip_requested.connect(advance_shared)
 ready_needs=true;last_ms=int(climate.clock.game_ms)
 var goods:SimGoodsLedgerS4=runtime.director.goods
 var purchases:Dictionary={"rice-raw":150,"water-potable":225,"egg":2,"oil":10,"salt":1}
 for item in purchases:assert(goods.buy("a112-meal:"+item,"shop","kitchen-prep",item,purchases[item]).ok)
 assert(runtime.kitchen.start("kitchen-stove","rice-pot").ok);advance_shared(1200.)
 assert(runtime.kitchen.start("kitchen-stove","omelette-pan").ok);advance_shared(360.)
 assert(runtime.kitchen.transfer("kitchen-output","house-carried","cooked-rice",180).ok and runtime.kitchen.transfer("kitchen-output","house-carried","omelette",100).ok)
 assert(bridge.goods==runtime.director.goods and bridge.clock==climate.clock and runtime.kitchen.clock==climate.clock)
 await frames(6);var visual:Node3D=station.chair.get_meta("actual_chair_source_wrapper");var shape:CollisionShape3D=station.chair_shape;var original_visual:=visual.global_transform;var original_shape:=shape.global_transform;var original_chair:Transform3D=station.chair.global_transform
 await actual_e_target(station.pull_target)
 assert(await wait_state(func():return station.pulled and not station.pull_active,100),"Actual chair pull "+str(station.last_seat_error))
 assert(actor.control_enabled and station.seating_blocks_save() and absf(station.chair.global_position.distance_to(original_chair.origin)-.70)<.001)
 var offset:Vector3=station.chair.global_position-original_chair.origin
 assert(visual.global_position.distance_to(original_visual.origin+offset)<.001 and shape.global_position.distance_to(original_shape.origin+offset)<.001)
 station_events.append({"actual_E_pull_chair":true,"chair_offset_m":offset.length(),"source_visual_and_shape_translated_together":true})
 var ap:Vector2=plane(station.approach_world())
 await route("actual walking to pulled chair front",[[4.67,ap.y],[ap.x,ap.y]])
 assert(actor.is_on_floor() and station.target_ray(station.sit_target))
 await actual_e_target(station.sit_target)
 assert(await wait_state(func():return station.motion.seated() and station.layer.visible,470),"Actual source seat transition "+str(station.last_seat_error))
 await frames(6)
 assert(station.motion.seated() and station.layer.visible and not actor.control_enabled and station.actual_reach("main_table"))
 assert(actor.human_animator.current_animation=="chair_source_a112/Seated" and station.motion.duplicate_ticks==0)
 var paired:Dictionary=station.motion.metrics().paired_scoot;assert(paired.actual_offset_m>.40 and paired.actual_pair_error_max_m<.002 and paired.actual_nonfloor_collision_count==0 and paired.actual_source_foot_IK_p95_m<.012 and paired.actual_weighted_sole_min_gap_m>-.025 and paired.actual_lifted_foot_samples>0,"actual paired source foot and chair support "+str(paired))
 assert(station.motion.travel_m>.20 and station.motion.max_step_m<.025 and station.motion.actual_collision_count==0)
 station_events.append({"actual_E_sit_and_visible_canonical_table":true,"actual_motion":station.motion.metrics(),"actual_source_seated":true})
 station.quantities["cooked-rice"].value=180;station.quantities["omelette"].value=100;await click(station.start_button)
 assert(station.last_result.ok and goods.stock("meal-reserve","cooked-rice")==180 and needs.consumed_total.kcal==0.)
 advance_shared(240.);assert(needs.consumed_total.kcal==0.)
 advance_shared(240.);assert(not station.action_active() and goods.lots["meal-reserve"].is_empty() and absf(needs.consumed_total.kcal-505.8994285714)<.0001)
 station_events.append({"actual_seated_meal_complete":true,"nutrition":needs.consumed_total.duplicate(true)})
 # Add a real physical obstruction at the rear of the pulled chair return
 # path, outside the present scooted chair. Verify recoverable GUI rejection.
 var blocker:=StaticBody3D.new();blocker.name="ActualBlockedChairReturnTest";add_child(blocker);blocker.global_position=station.current_chair_center()-station.chair_forward*.45
 var block_shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.16,.24,.12);block_shape.shape=box;blocker.add_child(block_shape)
 await frames(4);var offset_before:float=station.motion.scoot_offset;var chair_before:Vector3=station.chair.global_position;var actor_before:=actor.global_position
 assert(not station.chair_sweep_clear(station.chair.global_position-station.chair_forward*offset_before,true),"real obstruction intersects reverse chair sweep")
 await click(station.close_button);await frames(4)
 assert(station.actual_recovery_refusals==1 and station.seat_recovery_pending and station.motion.seated() and station.layer.visible and not actor.control_enabled and station.close_button.text=="Retry stand up")
 assert(station.chair.global_position.distance_to(chair_before)<.0001 and actor.global_position.distance_to(actor_before)<.002 and absf(station.motion.scoot_offset-offset_before)<.0001 and not station.action_active())
 station_events.append({"actual_obstructed_reverse_recoverable":true,"single_refusal":station.actual_recovery_refusals,"same_actor_chair_offset":true,"no_action_credit":true})
 blocker.queue_free();await frames(4)
 await click(station.close_button);var stood:bool=await wait_state(func():return not station.motion.busy(),470);print("A112_STAND_DIAGNOSTIC ",station.motion.metrics()," actual_reach ",station.actual_reach("main_table")," chair_clear ",station.motion.safe_clear_chair()," action ",station.action_active()," ui ",station.layer.visible," head ",actor.head.position," current clip ",actor.human_animator.current_animation);assert(stood,"Actual stand up motion "+str(station.last_seat_error))
 assert(actor.control_enabled and actor.is_on_floor() and station.chair not in actor.get_collision_exceptions() and station.motion.duplicate_ticks==0 and station.motion.actual_collision_count==0 and station.motion.max_step_m<.025)
 var returned:Dictionary=station.motion.metrics().paired_scoot;assert(absf(returned.actual_offset_m)<.006 and returned.actual_pair_error_max_m<.002 and returned.actual_nonfloor_collision_count==0 and returned.actual_source_foot_IK_p95_m<.012 and returned.actual_weighted_sole_min_gap_m>-.025,"actual paired reverse support "+str(returned))
 station_events.append({"actual_stand_and_physical_exit":true,"motion":station.motion.metrics()})
 var west:Vector2=plane(station.current_chair_center())-Vector2(.73,0)
 await route("physical chair west approach",[[west.x,ap.y],[west.x,west.y]])
 await actual_e_target(station.pull_target)
 assert(await wait_state(func():return not station.pulled and not station.pull_active,100),"Actual chair push "+str(station.last_seat_error))
 assert(actor.control_enabled and not station.seating_blocks_save() and visual.global_transform.is_equal_approx(original_visual) and shape.global_transform.is_equal_approx(original_shape))
 assert(runtime.director.last_game_ms==climate.clock.game_ms and bridge.is_synced() and station.pull_max_physics_step<.025)
 station_events.append({"actual_E_restore_chair":true,"source_visual_and_shape_exact_restore":true})
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/seating-a115-r61-r5/headless");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("actual-seating-route.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify({"actual_source_ownership":h.seat_source_proof,"actual_station_source_layout":source_layout,"exact_cache_metrics":h.metrics(),"actual_seating":station.actual_seating_metrics(),"actual_continuous_walk_m":travel,"station_events":station_events,"shared_clock_ms":climate.clock.game_ms,"same_goods_and_clock":true,"actor_teleport_after_setup":false,"production_integrated":false},"\t"));f.close();print("A115_R61_R5_ACTUAL_PAIRED_SEATED_MEAL_PASS ",station_events.size()," travel ",travel);get_tree().quit(0)
