extends "res://estate_integrated_r4_s6_a106.gd"
## Actual New/Continue proof. No purchased or generated fixture water/feed.
## Explicit historical fast-forward for initial rain/PV and actual bed sleep.
var route:Array=[]
func a33_path()->String:return "user://elyfarm-a106-s6-route-qa.json"
func _ready()->void:
 GameState.resume_requested="--a106-s6-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 assert(simulation_fault.is_empty() and needs_ready and is_instance_valid(farm_services))
 call_deferred("review_resume" if GameState.resume_requested else "review_new")
func click_control(b:Button)->void:
 assert(b and b.is_visible_in_tree() and not b.disabled)
 if needs_ui.actions.is_ancestor_of(b):
  (needs_ui.get("scroll_ui") as ScrollContainer).ensure_control_visible(b);await wait_ticks(5)
 var at:=b.get_global_rect().get_center()
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=at;e.global_position=at;e.pressed=true;get_viewport().push_input(e,true)
 await wait_ticks(2)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=at;e.global_position=at;e.pressed=false;get_viewport().push_input(e,true)
 await wait_ticks(3)
func actual_key(k:int)->void:
 var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=true;Input.parse_input_event(e);await wait_ticks(3)
 e=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=false;Input.parse_input_event(e);await wait_ticks(3)
func actual_needs_station_s6(id:String)->void:
 var row:Dictionary=needs_ui.definitions[id];var p:Vector2=row.approach_plan
 player.global_position=home.house.to_global(home.house.at(p.x,p.y,home.house.floor_y+.035));player.velocity=Vector3.ZERO
 await wait_ticks(12);await aim_a30(needs_ui.targets[id].global_position)
 assert(player.hit_interactable()==needs_ui.targets[id] and needs_ui.actual_reach(id))
 await tap_a30("interact");assert(needs_ui.active_station==id and not player.control_enabled)
 route.append({"target":id,"actual_input":true})
func tap_at(target:EstateInteractable,approach:Vector3,height:float)->void:
 player.global_position=approach;player.velocity=Vector3.ZERO
 await wait_ticks(5);await aim_a30(target.global_position+Vector3.UP*height)
 assert(player.hit_interactable()==target,"actual ray failed "+str(target.name))
 await tap_a30("interact")
 route.append({"target":str(target.name),"message":target.last_message,"actual_input":true})
func qa_advance(seconds:float)->void:
 simulation_climate.advance_minutes(seconds/60.)
 var r:Dictionary=simulation_climate.last_receipt
 var x:Dictionary=shared_runtime.consume_receipt(r);assert(x.ok)
 var jobs:Array[Dictionary]=[];jobs.assign(x.get("kitchen_receipts",[]));kitchen_ui.apply_job_receipts(jobs)
 farm_bindings.consume_receipt(r,true);assert(feed_needs_receipt101(r))
 farm_services.sync_after_shared_receipt()
 moisture.advance(float(r.elapsed_game_ms)/60000.,float(simulation_climate.sample().rain));climate_director.apply_sample();apply_a55_sample(simulation_climate.sample())
func roster_proof()->Dictionary:
 var r:RuntimeS6=shared_runtime as RuntimeS6
 assert(living==(geometry as EstateGeometryA42).animals and living.agents.size()==206 and not living.visible and not living.active and not r.livestock_arrived and r.livestock.processed_hours==0)
 assert(living.aquatic_controller.get_parent()==living and not r.arrival_readiness().ready)
 var colliders:int=0
 for rec in living.visual_nodes.values():
  assert(not rec.node.is_visible_in_tree())
  for b in rec.node.find_children("*","PhysicsBody3D",true,false):
   colliders+=1;assert(b.collision_layer==0)
 return {"source_ids":living.agents.size(),"visible":living.visible,"active":living.active,"aquatic_inherits_hidden_manager":true,"loaded_near_collision_bodies":colliders,"headless_no_near_meshes":DisplayServer.get_name()=="headless","fish_separate":(geometry as EstateGeometryA52).fish_school.get_parent()==geometry}
func review_new()->void:
 var r:RuntimeS6=shared_runtime as RuntimeS6;var g=r.director.goods;var u=r.utility;var treatment=farm_services.treatment
 assert(home.house.doors.size()==12 and home.house.window_count==17 and player.blink_ready and lights_a55.fixture_count==45 and proof_lights.get("r4_lounge_existing_fixture_relocated",false))
 assert(meal_bridge.goods==g and kitchen_ui.model.ledger==g and farm_bindings.runtime.director.goods==g and u.goods==g and r.livestock.goods==g and u.climate.clock==simulation_climate.clock)
 assert(u.treated_ml==0 and g.stock("livestock-water-utility","water-potable")==0 and int(needs_utility.water_ml.house_tank)==0 and g.stock("house-carried","water-potable")==0)
 var roster:=roster_proof();var motion:float=living.moved_distance
 var aquatic:Dictionary=living.aquatic_controller.metrics(living)
 var old:Dictionary=grain.ledger.state();var old_water:int=water_station.tank_ml;var old_cash:int=g.cash_idr
 var crop_proof:Dictionary=farm_bindings.proof()
 var at:=geometry.v(242.6,139.2,.12)
 await tap_at(treatment,at,.75);assert(not treatment.last_result.ok and u.treated_ml==0)
 # Historical sample, not fabricated stock; one root receipt, one clock.
 qa_advance(3.*86400.);assert(u.raw_ml>=8000 and u.battery_wh>0)
 # Real modal opens at the actual treatment ray; E and direct adapter guard
 # must not run treatment while A104 Life HUD owns input.
 await actual_key(KEY_F5);assert(life_hud.modal.visible and not farm_world_control_s6())
 var before:int=u.treated_ml;await tap_a30("interact")
 assert(u.treated_ml==before and not treatment.toggle(player.global_position))
 await actual_key(KEY_ESCAPE);assert(not life_hud.modal.visible and player.control_enabled)
 await tap_at(treatment,at,.75);assert(treatment.last_result.ok and u.treated_ml==8000 and u.energy_used_wh==16 and g.stock("livestock-water-utility","water-potable")==8000)
 await tap_at(home.tool_bucket,home_target(1.72,11.05),home.tool_bucket.bounds.size.y*.53)
 assert(player.inventory.items["wooden-bucket"].location=="inventory")
 await tap_a30("equip_toggle");assert(player.inventory.equipped=="wooden-bucket")
 # Actual existing potable tank service is common canonical distribution;
 # carry it to household shower, NOT livestock feed/water trough.
 await tap_at(farm_services.herd_bindings.ports.water,geometry.v(173.5,188.,.12),.59)
 assert(g.stock("house-carried","water-potable")==8000 and g.stock("livestock-water-utility","water-potable")==0)
 await actual_needs_station_s6("house_shower")
 var refill:=needs_ui.actions.find_child("RefillActualTank",true,false) as Button
 await click_control(refill)
 assert(needs_ui.last_result.ok and int(needs_utility.water_ml.house_tank)==8000 and g.stock("house-carried","water-potable")==0 and g.stock("livestock-trough-cow","water-potable")==0)
 await click_control(needs_ui.close_button)
 await actual_needs_station_s6("main_bed");await click_control(needs_ui.start_button)
 assert(needs_ui.last_result.ok and needs_model.action.kind=="sleep")
 var clock_before:int=simulation_climate.clock.game_ms;var power_before:int=u.energy_generated_wh
 await click_control(needs_ui.sleep_now_button)
 assert(not needs_ui.action_active() and simulation_climate.clock.game_ms-clock_before>28700000 and simulation_climate.clock.game_ms-clock_before<28810000)
 assert(u.last_game_ms==simulation_climate.clock.game_ms and r.director.last_game_ms==u.last_game_ms and last_needs_ms==u.last_game_ms and u.energy_generated_wh>=power_before)
 var u_after:Dictionary=u.state()
 assert(r.consume_receipt(simulation_climate.last_receipt).ok and u.state()==u_after)
 await click_control(needs_ui.close_button)
 assert(living.moved_distance==motion and living.aquatic_controller.metrics(living)==aquatic)
 assert(grain.ledger.state()==old and water_station.tank_ml==old_water and old_cash==g.cash_idr)
 assert(farm_bindings.proof().canonical_reused_ports==crop_proof.canonical_reused_ports and farm_bindings.cell.phase_name=="empty")
 assert(player.inventory.items["wooden-bucket"].location=="inventory" and r.state().version==3 and write_a30_save())
 print("A106_S6_ACTUAL_NEW_PASS ",JSON.stringify({"one_clock_ledger":true,"actual_treatment_ml":u.treated_ml,"house_refill_ml":needs_utility.water_ml.house_tank,"used_wh":u.energy_used_wh,"modal_guard":true,"sleep_ms":simulation_climate.clock.game_ms-clock_before,"duplicate_receipt_no_change":true,"old_ledger_cash_unchanged":true,"crop_source_ports_unchanged":true,"roster":roster,"aquatic_motion_unchanged":true,"save_v3":true,"staged_cross_estate_approaches":true,"route":route}))
 get_tree().quit()
func review_resume()->void:
 await wait_ticks(10)
 var r:RuntimeS6=shared_runtime as RuntimeS6;var u=r.utility;var g=r.director.goods
 assert(not loaded.is_empty() and loaded.farm_runtime_s4.version==3 and needs_ready and meal_bridge.is_synced() and u.mass_balanced())
 assert(u.treated_ml==8000 and u.energy_used_wh==16 and int(needs_utility.water_ml.house_tank)==8000 and g.stock("house-carried","water-potable")==0 and g.stock("livestock-water-utility","water-potable")==0 and g.stock("livestock-trough-cow","water-potable")==0)
 assert(not needs_ui.action_active() and farm_bindings.cell.phase_name=="empty" and player.inventory.items["wooden-bucket"].location=="inventory" and water_station.tank_ml==500000 and g.cash_idr==2500000)
 assert(u.last_game_ms==simulation_climate.clock.game_ms and r.director.last_game_ms==u.last_game_ms and last_needs_ms==u.last_game_ms)
 var roster:=roster_proof()
 print("A106_S6_ACTUAL_CONTINUE_PASS ",JSON.stringify({"save_v3":true,"same_clock":true,"treated_ml":u.treated_ml,"used_wh":u.energy_used_wh,"house_tank_ml":needs_utility.water_ml.house_tank,"no_water_duplication":true,"actual_bucket_restored":true,"roster":roster,"crop_empty":true}))
 get_tree().quit()
