extends "res://needs_stations_a100_r2_qa.gd"
## One real R61 bathroom fixture route, not a repeat of A101 water treatment
## QA. Initial water charge is explicitly QA-only, then canonical reservation
## and hygiene model accounts for actual time/partial/full completion.
const WashHouse=preload("res://house_a115_r61_seating_overlay.gd")
const WashActor=preload("res://estate_player_a94_stable_blink.gd")
const WashNeeds=preload("res://needs_stations_a115_shower_occupancy.gd")
func _ready()->void:
 h=WashHouse.new();h.position=Vector3(-70.5,.04,-90.);add_child(h);h.build();h.body_box(h.shell,Vector3(60,.10,60),Vector3(0,-.05,0))
 actor=WashActor.new();actor.position=at(Vector2(13.48,7.60));actor.interaction_enabled=true;add_child(actor);var body:=actor.avatar.get_child(0) as MeshInstance3D;var face:=actor.avatar.get_child(1) as MeshInstance3D;actor.setup_human_candidate(body,face,"res://assets/generated/human-a28/farmer-a28-eco.glb");actor.set_pov(true);assert(actor.human_candidate)
 call_deferred("run")
func precise_walk(dst:Vector2)->bool:
 var i:int=0;var prev:=xy()
 while xy().distance_to(dst)>.025 and i<180:
  var d:=dst-xy();actor.set_orientation(atan2(-d.x,-d.y),0.);Input.action_press("forward");await frames(1);travel+=xy().distance_to(prev);prev=xy();i+=1
 Input.action_release("forward");actor.velocity.x=0.;actor.velocity.z=0.;await frames(3)
 return xy().distance_to(dst)<.045
func open_valve()->void:
 await aim(station.targets.house_shower.global_position);assert(actor.focused_interactable==station.targets.house_shower,"actual source valve ray");await tap();assert(station.active_station=="house_shower" and not actor.control_enabled)
func run()->void:
 await frames(8);assert(actor.is_on_floor())
 climate=Climate.new();assert(climate.initialize({"version":1,"absolute_minute":600.,"seed":149217}));runtime=Shared.new();assert(runtime.initialize(climate));needs=Needs.new();assert(needs.reset_at(climate.absolute_minute));bridge=Bridge.new()
 station=WashNeeds.new();h.add_child(station);utility=station.utility_schema(84000);assert(bridge.setup(runtime.director.goods,climate.clock,needs,utility,"meal-reserve"));source_layout=station.install(h,actor,bridge);ready_needs=true;last_ms=int(climate.clock.game_ms)
 var fixture:Node=station.shower_fixture;var original_glass:Transform3D=fixture.glass_shape.global_transform;var original_id:int=fixture.glass_shape.shape.get_instance_id()
 await frames(4);assert(not fixture.inside() and actor.is_on_floor());await open_valve();assert(station.start_button.disabled)
 var r:Dictionary=station.start_nonmeal("shower",6.);assert(not r.ok and not station.showering() and int(utility.water_ml.house_tank)==84000 and fixture.refusals==1)
 station_events.append({"actual_outside_valve_reachable_but_shower_refused":true,"no_water_reserved":true});await click(station.close_button);assert(actor.control_enabled)
 # Physical walk through the real glass half-panel opening, stepping onto
 # 55mm source tray. No actor teleport after scene setup.
 var before_y:float=actor.global_position.y;assert(await precise_walk(Vector2(13.61,7.96)),"actual approach outside opening");assert(await precise_walk(Vector2(13.61,8.50)),"actual walk onto tray behind glass")
 var support:Dictionary=fixture.actual_support();assert(not support.is_empty() and fixture.inside() and actor.is_on_floor() and actor.global_position.y-before_y>.045 and actor.global_position.y-before_y<.105)
 station_events.append({"actual_grounded_tray_walk":true,"actual_floor_contact":support,"actual_step_rise_m":actor.global_position.y-before_y,"actual_plan":str(xy())})
 await open_valve();assert(not station.start_button.disabled);var pose:=actor.global_transform;var cleanliness:float=needs.cleanliness
 await click(station.start_button);assert(station.last_result.ok and station.showering() and fixture.active and station.wash_cover.visible and station.seating_blocks_save() and int(utility.water_ml.house_tank)==42000)
 advance_shared(180.);var water_before:int=needs.action.water_used_ml;assert(water_before>=21000 and water_before<21250)
 await click(station.cancel_button);var tank:int=int(utility.water_ml.house_tank);var used:int=84000-tank;assert(not station.showering() and not fixture.active and not station.wash_cover.visible and not station.seating_blocks_save() and utility.action_reservations.is_empty())
 assert(used>=water_before and used<21350 and needs.cleanliness>cleanliness and pose.is_equal_approx(actor.global_transform))
 station_events.append({"actual_partial_shower_cancel":true,"actual_consumed_ml":used,"actual_refunded_ml":42000-used,"remaining_tank_ml":tank,"hygiene_before":cleanliness,"hygiene_after":needs.cleanliness,"actual_pose_preserved":true})
 await click(station.start_button);assert(station.showering() and fixture.active and int(utility.water_ml.house_tank)==tank-42000)
 var t:int=climate.clock.game_ms;advance_shared(360.);assert(not station.showering() and not fixture.active and not station.wash_cover.visible and not station.seating_blocks_save() and int(utility.water_ml.house_tank)==tank-42000 and utility.action_reservations.is_empty() and needs.cleanliness>=99.)
 station_events.append({"actual_full_shower_complete":true,"consumed_ml":42000,"elapsed_game_ms":climate.clock.game_ms-t,"remaining_tank_ml":utility.water_ml.house_tank,"hygiene":needs.cleanliness})
 await click(station.close_button);assert(actor.control_enabled and actor.global_transform.is_equal_approx(pose) and fixture.exact_source() and fixture.glass_shape.shape.get_instance_id()==original_id and fixture.glass_shape.global_transform.is_equal_approx(original_glass))
 # Leave through the existing opening, back to original dry floor support.
 assert(await precise_walk(Vector2(13.61,7.96)));assert(await precise_walk(Vector2(13.48,7.60)));assert(actor.is_on_floor() and not fixture.inside() and absf(actor.global_position.y-before_y)<.025)
 assert(bridge.goods==runtime.director.goods and bridge.clock==climate.clock and runtime.director.last_game_ms==climate.clock.game_ms and bridge.is_synced())
 var folder:=ProjectSettings.globalize_path("res://../qa/quality/M6/shower-a115-physical/headless");DirAccess.make_dir_recursive_absolute(folder);var f:=FileAccess.open(folder.path_join("actual-shower-route.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify({"actual_source_fixture":fixture.proof(),"actual_continuous_walk_m":travel,"events":station_events,"qa_initial_water_ml":84000,"same_clock_and_ledger":true,"actual_original_glass_unchanged":true,"actor_teleport_after_setup":false,"production_integrated":false,"visible_washing_animation":false},"\t"));f.close();print("A115_ACTUAL_SOURCE_SHOWER_OCCUPANCY_PASS ",station_events.size()," travel ",travel);get_tree().quit(0)
