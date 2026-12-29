extends "res://needs_stations_a100_r2_qa.gd"
## One actual grounded R61 bed route. Explicit fade abstraction rather than
## unearned animation. Same source collider, canonical clock/needs/ledger.
const BedHouse=preload("res://house_a115_r61_seating_overlay.gd")
const BedActor=preload("res://estate_player_a94_stable_blink.gd")
const BedNeeds=preload("res://needs_stations_a115_sleep_occupancy.gd")
func _ready()->void:
 h=BedHouse.new();h.position=Vector3(-70.5,.04,-90.);add_child(h);h.build();h.body_box(h.shell,Vector3(60,.10,60),Vector3(0,-.05,0))
 actor=BedActor.new();actor.position=at(Vector2(3.7125,3.0625));actor.interaction_enabled=true;add_child(actor)
 var body:=actor.avatar.get_child(0) as MeshInstance3D;var face:=actor.avatar.get_child(1) as MeshInstance3D;actor.setup_human_candidate(body,face,"res://assets/generated/human-a28/farmer-a28-eco.glb");actor.set_pov(true);assert(actor.human_candidate)
 call_deferred("run")
func run()->void:
 await frames(8);assert(actor.is_on_floor() and h.r6_soft_goods.size()==9)
 climate=Climate.new();assert(climate.initialize({"version":1,"absolute_minute":600.,"seed":149217}));runtime=Shared.new();assert(runtime.initialize(climate));needs=Needs.new();assert(needs.reset_at(climate.absolute_minute));bridge=Bridge.new()
 station=BedNeeds.new();h.add_child(station);utility=station.utility_schema(0);assert(bridge.setup(runtime.director.goods,climate.clock,needs,utility,"meal-reserve"));source_layout=station.install(h,actor,bridge);station.sleep_skip_requested.connect(advance_shared);ready_needs=true;last_ms=int(climate.clock.game_ms)
 var berth:Node=station.sleep_berth;var shape_instance_id:int=berth.coarse_shape.shape.get_instance_id();var shape_pose:Transform3D=berth.coarse_shape.global_transform;var initial_actor:=actor.global_position
 await approach("main_bed");assert(travel>.1 and actor.global_position.distance_to(initial_actor)>.10)
 var actor_before:=actor.global_transform;assert(not actor.control_enabled and station.actual_reach("main_bed") and not berth.occupied())
 # Physical obstruction on the proposed berth (not the existing bed collider)
 # must prevent sleep reservation/credit. No forced sleep or source edits.
 var obstruction:=StaticBody3D.new();obstruction.name="ActualObstructedMattressQA";add_child(obstruction);obstruction.global_transform=berth.reservation_pose
 var col:=CollisionShape3D.new();var block:=BoxShape3D.new();block.size=Vector3(.22,.18,.22);col.shape=block;obstruction.add_child(col);await frames(3)
 await click(station.start_button);assert(not station.last_result.ok and not berth.occupied() and berth.actual_refusals==1 and needs.action.is_empty() and not station.sleep_fade.visible and not station.seating_blocks_save())
 station_events.append({"actual_mattress_obstruction_refused":true,"no_canonical_sleep_action":true,"no_fade":true});obstruction.queue_free();await frames(4)
 await click(station.start_button);assert(station.last_result.ok and berth.occupied() and station.sleeping() and station.sleep_fade.visible and station.seating_blocks_save() and station.actual_reach("main_bed"))
 var action_before:float=needs.minute;advance_shared(60.);assert(station.sleeping() and needs.minute>=action_before+1.)
 await click(station.cancel_button);assert(not berth.occupied() and not station.sleeping() and not station.sleep_fade.visible and berth.actual_releases==1 and not station.seating_blocks_save())
 assert(actor.global_transform.is_equal_approx(actor_before) and not actor.control_enabled)
 station_events.append({"actual_partial_sleep_canceled":true,"actual_elapsed_game_minutes":needs.minute-action_before,"released_occupancy":true,"exact_bedside_pose":true})
 await click(station.start_button);assert(station.sleeping() and berth.occupied() and berth.actual_claims==2)
 var t:int=climate.clock.game_ms;var prev_fatigue:float=needs.fatigue
 await click(station.sleep_now_button)
 assert(climate.clock.game_ms-t>28700000 and climate.clock.game_ms-t<28805000 and needs.fatigue<=prev_fatigue and runtime.director.last_game_ms==climate.clock.game_ms and bridge.is_synced())
 assert(not station.sleeping() and not berth.occupied() and berth.actual_releases==2 and not station.sleep_fade.visible and not station.seating_blocks_save())
 station_events.append({"actual_full_sleep_advance_ms":climate.clock.game_ms-t,"canonical_calendar":climate.clock.calendar(),"released_occupancy":true})
 await click(station.close_button);assert(actor.control_enabled and actor.global_transform.is_equal_approx(actor_before) and berth.coarse_shape.shape.get_instance_id()==shape_instance_id and berth.coarse_shape.global_transform.is_equal_approx(shape_pose))
 assert(bridge.goods==runtime.director.goods and bridge.clock==climate.clock and runtime.kitchen.clock==climate.clock and needs.action.is_empty())
 var folder:=ProjectSettings.globalize_path("res://../qa/quality/M6/sleep-a115-occupancy/headless");DirAccess.make_dir_recursive_absolute(folder);var f:=FileAccess.open(folder.path_join("actual-bed-route.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify({"actual_source_bed":berth.proof(),"actual_continuous_walk_m":travel,"events":station_events,"actual_needs":needs.stats(),"canonical_same_ledger_and_clock":true,"exact_actor_bedside_restore":true,"original_bed_shape_preserved":true,"not_lying_animation":true,"production_integrated":false},"\t"));f.close();print("A115_ACTUAL_PHYSICAL_BED_SLEEP_OCCUPANCY_PASS ",station_events.size()," travel ",travel);get_tree().quit(0)
