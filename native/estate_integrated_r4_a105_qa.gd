extends "res://estate_integrated_r4_a105.gd"
## Actual combined world regression. Staged tested room approaches; exact
## R2 continuous room route tested separately. QA-only fast-forward/purchases
## use one actual canonical ledger; no fake water or self-only needs clock.
func a33_path()->String:return "user://elyfarm-a105-integrated-route-qa.json"
func _ready()->void:
 GameState.resume_requested="--a105-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 assert(simulation_fault.is_empty() and needs_ready)
 call_deferred("run_resume" if GameState.resume_requested else "run_new")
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
func approach(id:String)->void:
 var row:Dictionary=needs_ui.definitions[id];var p:Vector2=row.approach_plan
 player.global_position=home.house.to_global(home.house.at(p.x,p.y,home.house.floor_y+.035));player.velocity=Vector3.ZERO
 await wait_ticks(12);await aim_a30(needs_ui.targets[id].global_position)
 assert(player.hit_interactable()==needs_ui.targets[id] and needs_ui.actual_reach(id))
 await tap_a30("interact");assert(needs_ui.active_station==id and not player.control_enabled)
func qa_advance(seconds:float)->void:
 simulation_climate.advance_minutes(seconds/60.)
 var receipt:Dictionary=simulation_climate.last_receipt
 var x:Dictionary=shared_runtime.consume_receipt(receipt);assert(x.ok)
 var jobs:Array[Dictionary]=[];jobs.assign(x.get("kitchen_receipts",[]));kitchen_ui.apply_job_receipts(jobs)
 farm_bindings.consume_receipt(receipt,true)
 assert(feed_needs_receipt101(receipt))
 moisture.advance(float(receipt.elapsed_game_ms)/60000.,float(simulation_climate.sample().rain));climate_director.apply_sample();apply_a55_sample(simulation_climate.sample())
func run_new()->void:
 var g=shared_runtime.director.goods
 assert(home.house.doors.size()==12 and home.house.window_count==17 and lights_a55.fixture_count==45 and player.blink_ready and proof_lights.get("r4_lounge_existing_fixture_relocated",false))
 assert(kitchen_ui.model.ledger==g and meal_bridge.goods==g and meal_bridge.clock==simulation_climate.clock and farm_bindings.runtime.director.goods==g and life_hud.model==needs_model)
 assert(g.stock("house-carried","water-potable")==0 and int(needs_utility.water_ml.house_tank)==0)
 # Actual paid setup from finite merchant; actual physical kitchen UI
 # transfer separately covered by R2 UI route. No external water stock.
 assert(g.buy("a105-paid-water-qa","shop","kitchen-dry","water-potable",6000).ok)
 assert(shared_runtime.kitchen.transfer("kitchen-dry","house-carried","water-potable",6000).ok)
 await approach("house_shower")
 var refill:=needs_ui.actions.find_child("RefillActualTank",true,false) as Button
 await click_control(refill);assert(needs_ui.last_result.ok and g.stock("house-carried","water-potable")==0 and int(needs_utility.water_ml.house_tank)==6000)
 assert(needs_ui.start_button.disabled and int(needs_utility.water_ml.house_tank)==6000 and not needs_ui.action_active())
 await actual_key(KEY_F3);assert(not calendar_hud.modal.visible and needs_ui.active_station=="house_shower")
 await click_control(needs_ui.close_button);assert(player.control_enabled)
 for i in {"rice-raw":150,"water-potable":225}:
  assert(g.buy("a105-paid:"+i,"shop","kitchen-prep",i,{"rice-raw":150,"water-potable":225}[i]).ok)
 assert(shared_runtime.kitchen.start("kitchen-stove","rice-pot").ok)
 qa_advance(1200.);assert(g.stock("kitchen-output","cooked-rice")==350)
 assert(shared_runtime.kitchen.transfer("kitchen-output","house-carried","cooked-rice",180).ok)
 await approach("main_table")
 needs_ui.quantities["cooked-rice"].value=180
 await click_control(needs_ui.start_button);assert(needs_ui.last_result.ok and g.stock("meal-reserve","cooked-rice")==180)
 qa_advance(480.);assert(not needs_ui.action_active() and g.stock("meal-reserve","cooked-rice")==0 and needs_model.consumed_total.kcal>0.)
 await click_control(needs_ui.close_button)
 await approach("main_bed");await click_control(needs_ui.start_button)
 assert(needs_ui.last_result.ok and needs_model.action.kind=="sleep")
 var before:int=simulation_climate.clock.game_ms
 await click_control(needs_ui.sleep_now_button)
 assert(not needs_ui.action_active() and simulation_climate.clock.game_ms-before>28700000 and simulation_climate.clock.game_ms-before<28810000 and last_needs_ms==shared_runtime.director.last_game_ms)
 await click_control(needs_ui.close_button)
 await actual_key(KEY_F5);assert(life_hud.modal.visible);await actual_key(KEY_F4);assert(not farm_shop.modal.visible);await actual_key(KEY_ESCAPE);assert(not life_hud.modal.visible and player.control_enabled)
 assert(write_a30_save(),"actual combined save")
 print("A105_ACTUAL_COMBINED_FUNCTIONAL_PASS ",{"one_ledger":true,"same_clock":true,"r2_actual":true,"avatar_source":true,"refill_ml":6000,"shower_denied_insufficient_water":true,"prepared_meal_kcal":needs_model.consumed_total.kcal,"actual_sleep_ms":simulation_climate.clock.game_ms-before,"real_life_modal":true,"save":true})
 get_tree().quit()
func run_resume()->void:
 await wait_ticks(10)
 var g=shared_runtime.director.goods
 assert(not loaded.is_empty() and loaded.has("player_needs_shared") and loaded.has("crop_work_s4"))
 assert(needs_ready and meal_bridge.is_synced() and int(needs_utility.water_ml.house_tank)==6000 and needs_model.consumed_total.kcal>0. and g.stock("kitchen-output","cooked-rice")==170 and g.stock("meal-reserve","cooked-rice")==0)
 assert(home.house.doors.size()==12 and player.blink_ready and farm_bindings.cell.phase_name=="empty" and not needs_ui.action_active() and g==meal_bridge.goods)
 print("A105_ACTUAL_COMBINED_CONTINUE_PASS ",{"r2_doors":12,"same_goods":true,"saved_kcal":needs_model.consumed_total.kcal,"saved_house_water_ml":needs_utility.water_ml.house_tank,"empty_crop_cell":true,"no_double_meal":true,"avatar_source":true})
 get_tree().quit()
