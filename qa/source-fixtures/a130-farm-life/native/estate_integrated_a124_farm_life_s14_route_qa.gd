extends Node
## QA-only extension. Requires exact joint candidate plus S14 recipes; does
## not run by default. No stock minting, no direct transfer/produce/start/sell
## calls, no new world clock. Cross-estate travel is explicitly staged.
const Base=preload("res://estate_integrated_a124_farm_life_menu_qa.gd")
func _ready()->void:
 var runner:=S14Runner.new();runner.name="ActualS14FarmKitchenMenuRunner";get_tree().root.add_child.call_deferred(runner)
class S14Runner extends Base.Runner:
 var route_s14:Array=[]
 func apply_shared_qa_receipt(w:Node,explicit_sleep:bool)->Dictionary:
  # Exact previously accepted A115 source-route clock receipt path, same
  # authoritative clock and all consumers. No passive manual labour credits.
  var r:Dictionary=w.simulation_climate.last_receipt
  var x:Dictionary=w.shared_runtime.consume_receipt(r);assert(x.ok)
  var jobs:Array[Dictionary]=[];jobs.assign(x.get("kitchen_receipts",[]));w.kitchen_ui.apply_job_receipts(jobs)
  w.farm_bindings.consume_receipt(r,explicit_sleep);assert(w.feed_needs_receipt101(r))
  w.farm_services.sync_after_shared_receipt()
  w.moisture.advance(float(r.elapsed_game_ms)/60000.,float(w.simulation_climate.sample().rain));w.climate_director.apply_sample();w.apply_a55_sample(w.simulation_climate.sample())
  assert(w.shared_runtime.director.last_game_ms==w.simulation_climate.clock.game_ms and w.meal_bridge.clock==w.simulation_climate.clock)
  return x
 func advance_qa_minutes(w:Node,minutes:float)->Dictionary:
  assert(not w.simulation_climate.clock.paused and minutes>0.)
  w.explicit_crop_sleep=true
  w.simulation_climate.advance_minutes(minutes)
  var x:=apply_shared_qa_receipt(w,true)
  w.explicit_crop_sleep=false
  return x
 func actual_maize_harvest_s14(w:Node)->Dictionary:
  var g=w.shared_runtime.director.goods;var c:Node=w.farm_bindings.cell;var reg=w.shared_runtime.registry
  assert(c.phase_name=="sown" and g.stock(c.FIELD_ZONE,"maize_grain")==0 and g.stock("house-carried","maize_grain")==0)
  var cycle:String=c.active_cycle_id()
  advance_qa_minutes(w,1440.*180.)
  assert(c.phase_name=="mature" and w.shared_runtime.director.crops.stage(cycle)=="harvestable")
  # Actual original bucket pickup in R61 residence, previously accepted A100
  # source path. The purchased spade remains issued but not equipped.
  var bucket:Node=w.home.tool_bucket
  await place(w,w.home_target(1.72,11.05))
  await actual_e(w,bucket,bucket.global_position+Vector3.UP*float(bucket.bounds.size.y)*.53)
  assert(w.player.inventory.items["wooden-bucket"].location=="inventory")
  for i in range(4):
   if w.player.inventory.equipped=="wooden-bucket":break
   await w.tap_a30("equip_next")
  assert(w.player.inventory.equipped=="wooden-bucket" and c.registry==reg)
  await place(w,w.geometry.v(158.9025,119.97,.12))
  await actual_e(w,c,c.global_position+Vector3.UP*.30);assert(c.work_active)
  var explicit_ticks:=0
  for i in range(24):
   if not c.work_active:break
   w.simulation_climate.advance(1.);apply_shared_qa_receipt(w,false);explicit_ticks+=1;await get_tree().physics_frame
  assert(c.phase_name=="harvested" and c.harvested_receipt.ok and reg.active(reg.MAIZE)==cycle)
  assert(w.shared_runtime.director.crops.receipts.size()==1 and g.stock(c.FIELD_ZONE,"maize_grain")>=150)
  var wet:int=g.stock(c.FIELD_ZONE,"maize_grain");var stover:int=g.stock(c.FIELD_ZONE,"maize_stover")
  var crate:Node=w.farm_bindings.stations["field-crate"]
  await place(w,w.geometry.v(162.2,122.3,.12))
  await actual_e(w,crate,crate.global_position+Vector3.UP*float(crate.interaction_height))
  assert(not crate.results.is_empty() and crate.results[-1].ok)
  var carried:int=g.stock("house-carried","maize_grain")
  assert(carried>=150 and g.stock(c.FIELD_ZONE,"maize_grain")+carried==wet and g.stock(c.FIELD_ZONE,"maize_stover")==stover)
  route_s14.append({"step":"physical crop E + real bucket crate E","cycle_uid":cycle,"actual_work_ticks":explicit_ticks,"field_grain_wet_g":wet,"field_stover_g":stover,"carried_g":carried,"crate_transfer_receipt":crate.results[-1].duplicate(true)})
  return {"cycle_uid":cycle,"harvest_receipt":c.harvested_receipt.duplicate(true),"wet_g":wet,"carried_g":carried,"stover_g":stover}
 func shop_standard_s14(w:Node,item:String,mode:String,zone:String)->Dictionary:
  var shop:Node=w.farm_shop;var g=w.shared_runtime.director.goods
  await key(KEY_F4);assert(shop.modal.visible)
  if shop.mode!=mode:await click(shop.buttons[mode])
  var choices:Array=shop.delivery_destinations if mode=="buy" else shop.sale_sources
  for i in range(choices.size()):
   if (shop.to_zone() if mode=="buy" else shop.from_zone())==zone:break
   await click(shop.dest_btn if mode=="buy" else shop.source_btn)
  assert((shop.to_zone() if mode=="buy" else shop.from_zone())==zone and shop.item_buttons.has(item))
  shop.scroll.ensure_control_visible(shop.item_buttons[item]);await frames(4);await click(shop.item_buttons[item])
  var qty:int=int(g.catalog[item].price_basis);assert(shop.qty==qty)
  var q:Dictionary=shop.quote(item,qty);assert(q.ok)
  var cash:int=g.cash_idr;var merchant:int=g.stock("shop",item);var local:int=g.stock(zone,item)
  await click(shop.buttons.commit);assert(shop.result.ok and int(shop.result.details.total_idr)==int(q.total_idr))
  var sign_value:int=1 if mode=="buy" else -1
  assert(g.cash_idr==cash-sign_value*int(q.total_idr) and g.stock(zone,item)==local+sign_value*qty and g.stock("shop",item)==merchant-sign_value*qty)
  var rec:Dictionary=shop.result.duplicate(true);await click(shop.buttons.close);assert(not shop.modal.visible and w.player.input_available())
  route_s14.append({"step":"actual Shop "+mode,"item":item,"qty":qty,"receipt":rec})
  return rec
 func open_kitchen_s14(w:Node,id:String)->Node:
  var ui:Node=w.kitchen_ui;var t:Node=ui.stations[id];var d:Dictionary=ui.definitions[id];var ap:Vector2=d.actual_standing_approach
  await place(w,w.home_target(ap.x,ap.y))
  assert(w.player.is_on_floor(),"Actual kitchen standing support "+id)
  await actual_e(w,t,t.global_position)
  assert(ui.active_station==id and ui.modal_active() and not w.player.control_enabled and ui.station_reachable(id))
  return ui
 func close_kitchen_s14(w:Node)->void:
  var ui:Node=w.kitchen_ui
  await click(ui.close_ui);assert(not ui.modal_active() and w.player.input_available())
 func option_s14(ui:Node,which:String,value:String)->void:
  var field:OptionButton=ui.get(which)
  var button_name:String={"source_option":"SourceZone","item_option":"SourceItem","destination_option":"DestinationZone"}[which]
  for i in range(field.item_count):
   if ui.source_id(field)==value:return
   var b:Button=ui.option_next[button_name];ui.scroll_ui.ensure_control_visible(b);await frames(2);await click(b)
   field=ui.get(which)
  assert(ui.source_id(field)==value,"Actual kitchen option unavailable: "+which+" "+value)
 func click_control_s14(c:Control)->void:
  assert(c.is_visible_in_tree())
  var p:=c.get_global_rect().get_center();var vp:=get_viewport()
  var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;vp.push_input(m,true)
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=true;vp.push_input(e,true);await frames(2)
  e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=false;vp.push_input(e,true);await frames(2)
 func gui_key_s14(code:int,unicode_value:int=0,control:bool=false)->void:
  for down in [true,false]:
   var k:=InputEventKey.new();k.keycode=code;k.physical_keycode=code;k.unicode=unicode_value if down else 0;k.ctrl_pressed=control;k.pressed=down;get_viewport().push_input(k,true)
   await frames(1)
 func actual_qty_s14(ui:Node,qty:int)->void:
  var spin:SpinBox=ui.quantity
  assert(qty>=int(spin.min_value) and qty<=int(spin.max_value))
  var line:LineEdit=spin.get_line_edit()
  await click_control_s14(line);assert(line.has_focus())
  await gui_key_s14(KEY_A,0,true)
  for digit in str(qty):await gui_key_s14(KEY_0+int(digit),48+int(digit))
  await gui_key_s14(KEY_ENTER);await frames(2)
  assert(int(spin.value)==qty,"Actual keyboard SpinBox did not commit requested quantity")
 func transfer_kitchen_s14(w:Node,station:String,from:String,to:String,item:String,qty:int)->Dictionary:
  var ui:=await open_kitchen_s14(w,station);var g=w.shared_runtime.director.goods
  await option_s14(ui,"source_option",from);await option_s14(ui,"item_option",item);await option_s14(ui,"destination_option",to)
  await actual_qty_s14(ui,qty)
  var src:int=g.stock(from,item);var dest:int=g.stock(to,item);var n:int=g.transactions.size()
  await click(ui.transfer_button)
  assert(g.stock(from,item)==src-qty and g.stock(to,item)==dest+qty and g.transactions.size()==n+1 and ui.outcomes[-1].ok)
  var receipt:Dictionary=ui.outcomes[-1].duplicate(true);route_s14.append({"step":"actual kitchen station E + transfer button","station":station,"item":item,"qty":qty,"receipt":receipt})
  await close_kitchen_s14(w);return receipt
 func start_actual_cooking_s14(w:Node,harvest:Dictionary)->Dictionary:
  var g=w.shared_runtime.director.goods;var k=w.shared_runtime.kitchen
  assert(k.ledger==g and k.clock==w.simulation_climate.clock and k.recipes.has("whole-maize-pot"))
  var ui:=await open_kitchen_s14(w,"kitchen-stove")
  assert(ui.recipe_buttons.has("whole-maize-pot") and ui.recipe_buttons["whole-maize-pot"].disabled)
  await close_kitchen_s14(w)
  var water:=await shop_standard_s14(w,"water-potable","buy","kitchen-dry")
  var salt:=await shop_standard_s14(w,"salt","buy","kitchen-dry")
  var grain:=await transfer_kitchen_s14(w,"kitchen-prep","house-carried","kitchen-prep","maize_grain",150)
  await transfer_kitchen_s14(w,"kitchen-dry","kitchen-dry","kitchen-prep","water-potable",450)
  await transfer_kitchen_s14(w,"kitchen-dry","kitchen-dry","kitchen-prep","salt",1)
  assert(g.stock("house-carried","maize_grain")==int(harvest.carried_g)-150)
  ui=await open_kitchen_s14(w,"kitchen-stove");var button:Button=ui.recipe_buttons["whole-maize-pot"]
  assert(not button.disabled);ui.scroll_ui.ensure_control_visible(button);await frames(3)
  await click(button)
  assert(k.jobs.has("kitchen-stove") and k.jobs["kitchen-stove"].recipe_id=="whole-maize-pot")
  assert(g.stock("kitchen-reserve-stove","maize_grain")==150 and g.stock("kitchen-reserve-stove","water-potable")==450 and g.stock("kitchen-reserve-stove","salt")==1 and g.stock("kitchen-output","cooked-maize")==0)
  var j:Dictionary=k.jobs["kitchen-stove"].duplicate(true);assert(k.reserved_wh==650)
  route_s14.append({"step":"actual source stove E + recipe button","reserve_receipt":g.transactions[j.reserve_tx].duplicate(true),"recipe":j})
  await close_kitchen_s14(w)
  advance_qa_minutes(w,60.)
  assert(k.jobs.has("kitchen-stove") and g.stock("kitchen-output","cooked-maize")==0)
  return {"job":j,"water_purchase":water,"salt_purchase":salt,"grain_transfer":grain,"elapsed_half_game_minutes":60}
 func compare_final_save_s19(live_goods:Dictionary,live_inventory:Dictionary,disk:Dictionary)->Dictionary:
  # The actual EstateA30 writer uses JSON.stringify(state_a30(),"\t").
  # Compare EVERY key, receipt, lot, count and cash value to its exact
  # writer/parser round-trip, never via an epsilon or subset comparison.
  # Separately preserve the raw first mismatch as a diagnostic rather than
  # pretending Godot's default float serialization is bitwise lossless.
  if disk.get("version",0)!=2 or not disk.get("farm_runtime_s4") is Dictionary or disk.farm_runtime_s4.get("version",0)!=5 or not disk.get("inventory") is Dictionary or disk.inventory.get("version",0)!=2:
   return {"ok":false,"reason":"Unexpected final save schema: outer="+str(disk.get("version","absent"))+", runtime="+str(disk.get("farm_runtime_s4","absent") if not disk.get("farm_runtime_s4") is Dictionary else disk.farm_runtime_s4.get("version","absent"))+", inventory="+str(disk.get("inventory","absent") if not disk.get("inventory") is Dictionary else disk.inventory.get("version","absent"))}
  if not disk.farm_runtime_s4.get("director") is Dictionary or not disk.farm_runtime_s4.director.get("goods") is Dictionary:
   return {"ok":false,"reason":"Final save missing director goods"}
  var final_goods:Dictionary=disk.farm_runtime_s4.director.goods
  var canonical_expected:Variant=JSON.parse_string(JSON.stringify({"goods":live_goods,"inventory":live_inventory},"\t"))
  if not canonical_expected is Dictionary:return {"ok":false,"reason":"Could not encode actual expected save ledger"}
  var why:=mismatch(canonical_expected.goods,final_goods,"final sale save")
  if why.is_empty():why=mismatch(canonical_expected.inventory,disk.inventory,"final tool return save")
  var raw:=mismatch(live_goods,final_goods,"raw live-vs-disk goods")
  if raw.is_empty():raw=mismatch(live_inventory,disk.inventory,"raw live-vs-disk inventory")
  var proof:Dictionary={"ok":why.is_empty(),"reason":why,"raw_first_mismatch":raw,"writer_normalized_exact":why.is_empty(),"transaction_count_expected":live_goods.get("transactions",{}).size(),"transaction_count_saved":final_goods.get("transactions",{}).size(),"cash_expected":live_goods.get("cash_idr",-1),"cash_saved":final_goods.get("cash_idr",-1),"schema":[disk.version,disk.farm_runtime_s4.version,disk.inventory.version]}
  print("S14_FINAL_SAVE_COMPARE ",JSON.stringify(proof));return proof
 func run()->void:
  assert(DisplayServer.get_name()=="headless" and "--a124-farm-life-s14-route-qa" in OS.get_cmdline_user_args())
  # Headless driver may start at 64x64 despite --resolution. Set actual
  # logical QA viewport explicitly before any native pointer events.
  get_window().size=Vector2i(1280,576);await frames(3)
  assert(get_viewport().get_visible_rect().size.x>=1280. and get_viewport().get_visible_rect().size.y>=576.)
  assert(ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a115_life_s7d_review.tscn")
  # Inherit base scene/path constants (A130 renamed paths must be adapted in
  # base joint gate once, not forked here). Unique isolated APPDATA required.
  assert(not FileAccess.file_exists(SAVE),"Isolated save exists; refuse overwrite")
  GameState.resume_requested=false
  get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU)
  if not is_instance_valid(menu):return
  assert(menu.continue_game.disabled)
  await click(menu.new_game);var w:=await wait_scene(WORLD)
  if not is_instance_valid(w):return
  assert(not GameState.resume_requested)
  receipts["new"]=world_check(w)
  if not stage_result_ok("s14_new_world_check",receipts["new"]):return
  var purchase:=await buy_and_issue(w);receipts["purchase"]=purchase
  if not stage_result_ok("s14_tool_purchase_issue",purchase):return
  var first:String=purchase.first;var second:String=purchase.second
  receipts["tool_usage"]=await actual_sow_and_drop_pick(w,first)
  if not stage_result_ok("s14_maize_sow",receipts["tool_usage"]):return
  receipts["rice_usage"]=await actual_rice_seed_and_sow(w,first)
  if not stage_result_ok("s14_rice_sow",receipts["rice_usage"]):return
  var harvest:=await actual_maize_harvest_s14(w);receipts["harvest"]=harvest
  if not stage_result_ok("s14_harvest",harvest):return
  var cooking:=await start_actual_cooking_s14(w,harvest);receipts["cooking"]=cooking
  if not stage_result_ok("s14_cooking",cooking):return
  var pos:Vector3=w.player.global_position
  assert(w.shared_runtime.tool_custody.valid() and w.player.inventory.items[first].location=="inventory" and w.player.inventory.equipped=="wooden-bucket")
  await key(KEY_ESCAPE);assert(w.pause_ui.visible)
  await click(find_button(w.pause_ui,"Save & Main Menu"));menu=await wait_scene(MENU)
  if not is_instance_valid(menu):return
  assert(not menu.continue_game.disabled)
  var saved:Dictionary=GameState.read_json(SAVE)
  assert(saved.version==2 and saved.inventory.version==2 and saved.farm_runtime_s4.version==5 and saved.inventory.equipped=="wooden-bucket" and saved.inventory.purchased[first].location=="issued")
  var saved_k:Dictionary=saved.farm_runtime_s4.kitchen;assert(saved_k.jobs.has("kitchen-stove") and str(saved_k.jobs["kitchen-stove"].tx)==str(cooking.job.tx) and int(saved_k.reserved_wh)==650)
  assert(get_tree().get_nodes_in_group("ely_android_back_router_s10").is_empty())
  await click(menu.continue_game);w=await wait_scene(WORLD)
  if not is_instance_valid(w):return
  assert(GameState.resume_requested)
  receipts["continue"]=world_check(w)
  if not stage_result_ok("s14_continue_world_check",receipts["continue"]):return
  assert(receipts["new"].facade_proof==receipts["continue"].facade_proof)
  var runtime=w.shared_runtime;var g=runtime.director.goods;var k=runtime.kitchen;var custody=runtime.tool_custody
  assert(w.player.global_position.distance_to(pos)<.25 and w.player.inventory.equipped=="wooden-bucket" and custody.records[second].location=="storage")
  assert(mismatch(saved.farm_runtime_s4.director.goods,g.state(),"restored goods").is_empty() and mismatch(saved.inventory,custody.state(),"restored inventory").is_empty())
  assert(mismatch(saved_k.jobs,k.jobs,"restored kitchen job").is_empty() and k.reserved_wh==650)
  assert(w.farm_bindings.cell.phase_name=="harvested" and runtime.registry.active(runtime.registry.MAIZE)==harvest.cycle_uid and runtime.registry.active(runtime.registry.RICE)==receipts["rice_usage"].cycle_uid)
  # Complete same canonical job (no new recipe call after Continue). Exact
  # finish remains based on shared elapsed clock; small live time included.
  advance_qa_minutes(w,60.)
  assert(k.jobs.is_empty() and k.reserved_wh==0 and k.energy_used_wh==650 and g.stock("kitchen-output","cooked-maize")==500 and g.stock("kitchen-reserve-stove","maize_grain")==0)
  assert(g.transactions.has(cooking.job.tx) and g.transactions[cooking.job.tx].kind=="craft")
  var craft:Dictionary=g.transactions[cooking.job.tx];assert(craft.details.recipe=="whole-maize-pot" and int(craft.details.output_qty)==500)
  receipts["actual_craft"]=craft
  var out_ui:=await open_kitchen_s14(w,"kitchen-output")
  await option_s14(out_ui,"item_option","cooked-maize")
  assert(int(out_ui.quantity.max_value)==500);await close_kitchen_s14(w)
  receipts["sale"]=await shop_standard_s14(w,"cooked-maize","sell","kitchen-output")
  if not stage_result_ok("s14_sale",receipts["sale"]):return
  assert(g.stock("kitchen-output","cooked-maize")==0 and g.stock("house-carried","cooked-maize")==0 and not runtime.livestock_arrived)
  var before_cash:int=g.cash_idr
  await approach_store(w);await click(w.store_ui8.return_buttons[first]);assert(w.store_ui8.last_result.ok)
  get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(4);assert(w.android_back_s10.last_route=="tool-store" and not w.store_ui8.root.visible and w.player.input_available())
  assert(custody.valid() and custody.records[first].location=="storage" and custody.records[second].location=="storage" and w.player.inventory.equipped=="wooden-bucket" and g.cash_idr==before_cash)
  assert(g.stock("tool-store","spade")==2 and g.stock("tool-issued","spade")==0)
  var final_goods:Dictionary=g.state();var final_inventory:Dictionary=custody.state()
  await key(KEY_ESCAPE)
  if not w.pause_ui.visible:qa_abort("s14_final_pause","Actual Escape did not open pause");return
  # No active cook, queued farm work, livestock arrival or water treatment
  # remains. Any ledger/inventory mutation between actual return and pause
  # is a failure, rather than captured as a new expected value.
  var live_change:=mismatch(final_goods,g.state(),"sale-to-pause goods")
  if live_change.is_empty():live_change=mismatch(final_inventory,custody.state(),"return-to-pause inventory")
  if not live_change.is_empty():qa_abort("s14_unexpected_live_mutation",live_change);return
  var expected:Dictionary=w.state_a30()
  if expected.is_empty() or not expected.get("farm_runtime_s4") is Dictionary or not expected.farm_runtime_s4.get("director") is Dictionary or not expected.farm_runtime_s4.director.get("goods") is Dictionary:
   qa_abort("s14_final_snapshot","Actual paused state_a30 did not provide canonical goods");return
  var snapshot_change:=mismatch(final_goods,expected.farm_runtime_s4.director.goods,"paused world goods")
  if snapshot_change.is_empty():snapshot_change=mismatch(final_inventory,expected.get("inventory",{}),"paused world inventory")
  if not snapshot_change.is_empty():qa_abort("s14_snapshot_mutation",snapshot_change);return
  await click(find_button(w.pause_ui,"Save & Main Menu"));menu=await wait_scene(MENU)
  if not is_instance_valid(menu):return
  var final_save:Dictionary=GameState.read_json(SAVE)
  var compared:=compare_final_save_s19(final_goods,final_inventory,final_save)
  if not compared.ok:qa_abort("s14_final_save",str(compared.reason));return
  receipts["final_save_comparison"]=compared
  receipts.merge({"actual_route":route_s14,"actual_full_estate_physical_inputs":true,"staged_cross_estate_approaches":true,"mid_cook_actual_save_continue":true,"exact_crop_recipe_sale_receipts":true,"year1_locked":true,"tool_return_post_continue":true,"full_meal_animation_claimed":false,"native_visual_claimed":false,"physical_android_claimed":false})
  var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a124-s14-maize-route");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify(receipts,"\t"));f.close()
  print("A124_S14_ACTUAL_FARM_KITCHEN_MENU_NEW_CONTINUE_SALE_PASS");get_tree().quit(0)
