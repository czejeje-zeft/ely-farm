extends "res://estate_crop_simulation_a100.gd"
var route:Array=[]
func a33_path()->String:return "user://elyfarm-a100-crop-integration-qa.json"
func _ready()->void:
 GameState.resume_requested="--a100-crop-resume" in OS.get_cmdline_user_args()
 await super._ready()
 if not simulation_fault.is_empty():push_error(simulation_fault);get_tree().quit(1);return
 if GameState.resume_requested:call_deferred("review_saved")
 else:call_deferred("review_full")
func review_saved()->void:
 await wait_ticks(10)
 var g=shared_runtime.director.goods;var c=farm_bindings.cell
 assert(not loaded.is_empty() and loaded.has("crop_work_s4"))
 assert(c.phase_name=="harvested" and c.harvested_receipt.ok and shared_runtime.director.crops.receipts.size()==1)
 assert(g.stock(c.FIELD_ZONE,"maize_grain")==0 and g.stock(c.FIELD_ZONE,"maize_stover")==0)
 assert(g.stock("farm","maize_grain")>0 and g.stock("feedbank","maize_stover")>0 and g.cash_idr==2505000)
 assert(player.inventory.items["field-spade"].location=="inventory" and player.inventory.items["wooden-bucket"].location=="inventory")
 assert(not c.work_active and c.last_work_receipt_ms<=simulation_climate.clock.game_ms and not legacy_livestock_tick_enabled())
 print("A100_ACTUAL_CROP_CONTINUE_PASS ",{"crop_stage":c.phase_name,"grain_dispatch_g":g.stock("farm","maize_grain"),"stover_feedbank_g":g.stock("feedbank","maize_stover"),"cash_idr":g.cash_idr,"actual_spade_restored":true,"bucket_restored":true,"single_harvest":true,"legacy_livestock_paused":true})
 get_tree().quit()
func tap_at(target:EstateInteractable,approach:Vector3,height:float=.0)->void:
 player.global_position=approach;player.velocity=Vector3.ZERO
 await wait_ticks(5)
 await aim_a30(target.global_position+Vector3.UP*height)
 assert(player.hit_interactable()==target,"ray failed: "+target.name)
 await tap_a30("interact")
 route.append({"target":str(target.name),"position":str(player.global_position),"message":target.last_message})
func click_button(button:Button)->void:
 assert(button and button.is_visible_in_tree() and not button.disabled)
 var p:=button.get_global_rect().get_center()
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;get_viewport().push_input(e,true)
 await wait_ticks(2)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;get_viewport().push_input(e,true)
 await wait_ticks(3)
func review_full()->void:
 var c=farm_bindings.cell
 var g=shared_runtime.director.goods
 var st:Dictionary=farm_bindings.stations
 assert(c.phase_name=="empty" and g.stock("seedbank","maize_grain_seed")==200)
 var legacy_snapshot:Dictionary=grain.ledger.state()
 # Actual R2 field approach recorded in prior native QA. No fixture floor.
 var approach:=geometry.v(158.9025,119.97,.12)
 await tap_at(c,approach,.30);assert(c.phase_name=="empty")
 await tap_at(field_spade,geometry.v(165.,122.5,.12),field_spade.bounds.size.y*.5)
 assert(player.inventory.items["field-spade"].location=="inventory")
 await tap_a30("equip_toggle");assert(player.inventory.equipped=="field-spade")
 await tap_at(c,approach,.30);assert(c.phase_name=="empty" and c.last_message.contains("seed"))
 # Use existing A35 actual shutter + central aisle route; exact source port
 # body transforms match previously verified A35/37 approach waypoints.
 player.global_position=grain.to_global(Vector3(0,.04,11.05));player.velocity=Vector3.ZERO
 if not grain.shutter.opened:
  await actual_bank_interact(grain.shutter,0.,-.04,330);assert(grain.shutter.opened)
 await bank_go(0.,8.6,"actual grain entry")
 await bank_go(0.,3.03,"actual central aisle")
 await bank_go(.9,-2.03,"actual maize seed source port")
 await tap_at(st.seedbank,grain.to_global(Vector3(.9,.17,-2.03)),0.)
 assert(g.stock("house-carried","maize_grain_seed")==20 and g.stock("seedbank","maize_grain_seed")==180)
 await tap_at(c,approach,.30);assert(c.phase_name=="sown" and g.stock("house-carried","maize_grain_seed")==0)
 explicit_crop_sleep=true
 simulation_climate.advance_minutes(1440.*180.)
 # Legacy A42 hourly sample catch-up is not canonical crop simulation; the
 # unrelated animal migration is owned by S5. Avoid replaying old fake feed.
 last_feed_hour=floori(simulation_climate.absolute_minute/60.)
 assert(shared_runtime.consume_receipt(simulation_climate.last_receipt).ok)
 farm_bindings.consume_receipt(simulation_climate.last_receipt,true);explicit_crop_sleep=false
 assert(c.phase_name=="mature" and shared_runtime.director.crops.stage(c.active_cycle_id())=="harvestable")
 # Actual existing source bucket on house tool rack, unique item pickup.
 await tap_at(home.tool_bucket,home_target(1.72,11.05),home.tool_bucket.bounds.size.y*.53)
 assert(player.inventory.items["wooden-bucket"].location=="inventory")
 await tap_a30("equip_next");if player.inventory.equipped!="wooden-bucket":await tap_a30("equip_next")
 assert(player.inventory.equipped=="wooden-bucket")
 await tap_at(c,approach,.30);assert(c.work_active)
 # No second clock. Explicit QA real-time receipts from actual active world
 # with player present; actual work cannot be produced by sleeping.
 for i in range(24):
  simulation_climate.advance(1.)
  assert(shared_runtime.consume_receipt(simulation_climate.last_receipt).ok)
  farm_bindings.consume_receipt(simulation_climate.last_receipt,false)
  await get_tree().physics_frame
 assert(c.phase_name=="harvested" and c.harvested_receipt.ok)
 var grain_g:int=g.stock(c.FIELD_ZONE,"maize_grain");var stover_g:int=g.stock(c.FIELD_ZONE,"maize_stover")
 assert(grain_g>1000 and stover_g>0 and g.stock("farm","maize_grain")==0)
 await tap_at(st["field-crate"],geometry.v(162.2,122.3,.12),st["field-crate"].interaction_height)
 assert(g.stock("house-carried","maize_grain")==grain_g)
 await tap_at(st.dispatch,grain.to_global(Vector3(.9,.17,-1.07)),0.)
 assert(g.stock("farm","maize_grain")==grain_g and g.stock("house-carried","maize_grain")==0)
 var trips:int=0
 while g.stock(c.FIELD_ZONE,"maize_stover")>0 and trips<10:
  await tap_at(st["field-crate"],geometry.v(162.2,122.3,.12),st["field-crate"].interaction_height)
  assert(g.stock("house-carried","maize_stover")>0)
  await tap_at(st.feedbank,forage.to_global(Vector3(-.85,.04,10.15)),0.)
  assert(g.stock("house-carried","maize_stover")==0);trips+=1
 assert(trips>1 and g.stock("feedbank","maize_stover")==stover_g)
 # Existing old actual rice-3 button cannot focus/transfer anymore.
 player.global_position=grain.to_global(Vector3(-.9,.17,2.99));player.velocity=Vector3.ZERO
 await aim_a30(grain.ports["rice-3-in"].global_position);assert(player.hit_interactable()!=grain.ports["rice-3-in"])
 await tap_a30("interact")
 assert(grain.ledger.state()==legacy_snapshot)
 # Actual root merchant menu sale using the existing modal buttons (not direct ledger call).
 player.global_position=grain.to_global(Vector3(.9,.17,-1.07))
 assert(farm_shop.open_panel("sell"))
 assert(farm_shop.modal.visible and farm_shop.mode=="sell")
 for i in range(farm_shop.public_zones.size()):
  if farm_shop.from_zone()=="farm":break
  await click_button(farm_shop.source_btn)
 assert(farm_shop.from_zone()=="farm" and farm_shop.item_buttons.has("maize_grain"))
 farm_shop.scroll.ensure_control_visible(farm_shop.item_buttons.maize_grain)
 await wait_ticks(3);await click_button(farm_shop.item_buttons.maize_grain)
 assert(farm_shop.qty==1000)
 var cash:int=g.cash_idr;await click_button(farm_shop.buttons.commit)
 assert(g.cash_idr==cash+5000 and g.stock("farm","maize_grain")==grain_g-1000)
 farm_shop.close_panel()
 var report:Dictionary=farm_bindings.proof();report.merge({"actual_full_world":true,"actual_input_route":route,"staged_cross_farm_approaches":true,"actual_inside_warehouse_travel_m":travel_m,"grain_g":grain_g,"stover_g":stover_g,"stover_trips":trips,"sale_idr":g.cash_idr-cash,"actual_ui_sale":true,"single_harvest_receipt":shared_runtime.director.crops.receipts.size(),"legacy_stock_untouched":grain.ledger.state()==legacy_snapshot},true)
 assert(write_a30_save(),"A100 actual canonical crop save")
 assert(player.inventory.items["field-spade"].location=="inventory" and player.inventory.items["wooden-bucket"].location=="inventory")
 report["actual_save"]=true;print("A100_ACTUAL_CROP_INTEGRATION_PASS ",JSON.stringify(report));get_tree().quit()
