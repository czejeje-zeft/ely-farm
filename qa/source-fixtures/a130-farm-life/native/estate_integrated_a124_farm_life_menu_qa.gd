extends Node
## Real production-candidate menu, button events, save, and Continue.
## Headless structural/continuity QA only, never a native visual proof.
func _ready()->void:
 var runner:=Runner.new();runner.name="A115LifeS8ToolMenuQARunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 const MENU:="res://menu_integrated_a124_farm_life_review.tscn"
 const WORLD:="res://estate_integrated_a124_farm_life_review.tscn"
 const SAVE:="user://elyfarm-a124-farm-life-review-save.json"
 const Gate=preload("res://estate_resource_gate_a113.gd")
 var receipts:Dictionary={}
 var qa_failed:bool=false
 func _ready()->void:call_deferred("run")
 func frames(n:int=4)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int=4)->void:
  for i in range(n):await get_tree().physics_frame
 func qa_abort(stage:String,reason:String,path:String="")->void:
  # Godot assert() inside awaited function aborts that function, not the
  # caller coroutine. Always request a nonzero process exit BEFORE returning.
  if qa_failed:return
  qa_failed=true
  var current:=get_tree().current_scene
  var actual:String=current.scene_file_path if is_instance_valid(current) else ""
  print("A130_JOINT_QA_FAIL ",JSON.stringify({"stage":stage,"reason":reason,"expected_scene":path,"actual_scene":actual,"success_marker_emitted":false}))
  push_error("A130 joint QA stopped: "+stage+": "+reason)
  get_tree().quit(1)
 func scene_wait_frame_budget()->int:return 12000
 func stage_result_ok(stage:String,value:Dictionary)->bool:
  if not value.is_empty():return true
  qa_abort(stage,"QA helper returned an empty receipt; inspect preceding source assertion")
  return false
 func world_ready_for_qa(s:Node)->bool:
  var garden:Variant=s.get("garden_proof113r2")
  return is_instance_valid(s.get("preservation_bindings")) and s.get("needs_ready")==true and garden is Dictionary and not garden.is_empty() and s.get("source_ready8")==true and s.get("source_ready12")==true
 func reject_if_world_fault(s:Node,path:String)->bool:
  var fault:Variant=s.get("simulation_fault")
  if fault!=null and not str(fault).is_empty():
   qa_abort("world_rejected",str(fault),path);return true
  return false
 func wait_scene(path:String)->Node:
  for i in range(scene_wait_frame_budget()):
   if qa_failed:return null
   var s:=get_tree().current_scene
   if is_instance_valid(s) and s.scene_file_path==path:
    if path==MENU:
     await frames(8)
     if is_instance_valid(s) and get_tree().current_scene==s:return s
    else:
     if reject_if_world_fault(s,path):return null
     if world_ready_for_qa(s):
      await frames(4)
      if is_instance_valid(s) and get_tree().current_scene==s:
       # A late asynchronous source fault during settling is still a failure.
       if reject_if_world_fault(s,path):return null
       if world_ready_for_qa(s):return s
   await get_tree().process_frame
  qa_abort("scene_timeout","Scene did not reach the existing readiness gate before the frame budget",path);return null
 func click(b:Button)->void:
  assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled)
  var p:=b.get_global_rect().get_center();var vp:=get_viewport();var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;vp.push_input(m,true)
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;vp.push_input(e,true);await frames(2)
  e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;vp.push_input(e,true);await frames(4)
 func key(k:int)->void:
  var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;Input.parse_input_event(e);await ticks(4)
  e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;Input.parse_input_event(e);await ticks(4);await frames(2)
 func find_button(n:Node,t:String)->Button:
  for b in n.find_children("*","Button",true,false):
   if b.text==t and b.is_visible_in_tree():return b
  return null
 func world_check(w:Node)->Dictionary:
  assert(w.simulation_fault.is_empty() and w.needs_ready)
  var gate:Dictionary=Gate.validate(w)
  var g:Dictionary=w.get("garden_proof113r2");var h:Dictionary=w.geometry.get("apiary_proof114")
  assert(w.garden113r2==null and g.headless_visual_skip and not g.applied and not g.native_proof and g.native_selected_count==0)
  assert(w.geometry.apiary114==null and h.headless_visual_skip and not h.applied and h.actual_source_replaced==0)
  assert(w.home.house.furniture_count==51 and w.home.house.get("r6_spine_count")==206 and w.home.house.get("r6_soft_goods").size()==9 and w.home.house.get("r6_source_contacts").size()==3)
  assert(w.kitchen_ui.model==w.shared_runtime.kitchen and w.shared_runtime.livestock.clock==w.simulation_climate.clock and w.climate_director.climate==w.simulation_climate and w.lights_a55.clock==w.simulation_climate)
  var r:Dictionary=w.shared_runtime.state()
  assert(r.version==5 and r.shared_game_ms==w.simulation_climate.clock.game_ms and not r.livestock_arrived and r.arrival_event.is_empty())
  var seed:int=w.shared_runtime.director.goods.stock("seedbank","maize_grain_seed");assert(seed in [180,200])
  assert(w.a33_path()==SAVE and not w.use_a56_facade() and not is_instance_valid(w.finish57) and w.lights_a55.fixture_count==45)
  var facade:Dictionary=w.home.house.facade_a55_proof();assert(facade.all_wall_surfaces_exact_material)
  assert(w.tree_light_proof_a122.headless_visual_skip and not w.tree_light_proof_a122.applied and w.tree_light_proof_a122.actual_material_slots==0)
  assert(w.lawn_pbr_proof_a125r2.headless_visual_skip and not w.lawn_pbr_proof_a125r2.applied)
  assert(w.road60.segments==30 and w.road60.triangles==119616 and w.road60.used_prebuilt_a128)
  var mask:Dictionary=w.grass.call("obsolete_visual_receipt");assert(mask.legacy_multimeshes==0 and mask.legacy_materials==0 and mask.legacy_capacity_skipped==4600)
  assert(w.android_back_s10.active_runtime and get_tree().get_nodes_in_group("ely_android_back_router_s10").size()==1)
  var rice:Dictionary=w.rice_field_s12.receipt
  assert(rice.ok and rice.maize_source_sites==2 and rice.rice_source_sites==6 and rice.reserved_headland_sites==84 and rice.outside_edge_sites==31 and rice.remaining_original_sites==9257 and rice.actual_swept_crop_obstacles==96 and rice.min_clearance_m>=.1)
  assert(w.rice_field_s12.validate_physical_start() and w.farm_bindings.registry_s8==w.shared_runtime.registry and w.shared_runtime.director.physical_registry==w.shared_runtime.registry)
  assert(rice.grounded_floor_verified and rice.actual_floor_rays==9 and rice.actual_whole_sweep_clear and absf(float(rice.field_ground_y)-.04)<.00001 and absf(float(rice.hull_bottom_clearance_m)-.002)<.00001 and absf(float(rice.parked_world_y)-.091265862)<.00001)
  assert(w.rice_bank_s13.receipt.ok and w.rice_bank_s13.receipt.original_body_identity_and_transform_preserved and not w.rice_bank_s13.receipt.private_tank_unload_enabled and not is_instance_valid(w.rice_handoff_s12))
  var storage:Dictionary=source_controls(w)
  var life:Dictionary=life_sources(w)
  return {"rice_source":rice,"rice_bank":w.rice_bank_s13.receipt,"resource_gate":gate,"apiary_headless_skip":h,"garden_headless_skip":g,"r61_furniture":51,"r61_spines":206,"r61_soft_goods":9,"r61_contact_count":3,"runtime_schema":r.version,"same_physical_registry":w.shared_runtime.registry==w.shared_runtime.director.physical_registry,"clock_ms":r.shared_game_ms,"opening_maize_seed":seed,"shared_kitchen_and_clock":true,"a55_facade_retained":true,"facade_proof":facade,"a124_mask":mask,"a122_headless_skip":true,"s9_s10_owner_ready":true,"storage_source_controls":storage,"life_source_controls":life}
 func source_controls(w:Node)->Dictionary:
  var bindings:Node=w.preservation_bindings;var p:Dictionary=bindings.proof()
  assert(p.physical_source_controls.size()==27 and p.grain_physical_source_controls.size()==2 and p.total_reused_source_controls==29 and p.other_storage_ports_pending==5 and p.additional_physical_hay_controls==1)
  assert(bindings.ports.size()==27 and bindings.grain_ports.size()==2 and bindings.labels.size()==16 and p.actual_bunker_sources.size()==9)
  var by_origin:Dictionary={};var seen:Dictionary={}
  for e in w.farm_bindings.retired:by_origin[str(e.old_path)]=e
  for e in p.physical_source_controls+p.grain_physical_source_controls:
   var id:int=e.body_id;assert(not seen.has(id));seen[id]=true
   assert(by_origin.has(str(e.source_path)),"actual original source not retired: "+str(e.source_path))
   var orig:Dictionary=by_origin[str(e.source_path)];assert(int(orig.body_id)==id and str(orig.transform)==str(e.source_transform))
  for n in range(1,10):
   var destination:String="silage-"+str(n);assert(p.actual_bunker_sources.has(destination))
   for role in ["in","seal","out"]:
    var key:String=role if n==1 else destination+":"+role;var t:Node=bindings.ports[key]
    assert(t.destination==destination and t.role==role and t.body.get_parent()==t and t.body.collision_layer==1 and t.body.is_in_group("estate_interactable"))
  for role in ["in","out"]:
   var t:Node=bindings.grain_ports[role];assert(t.role==role and t.source.bin_id=="maize-1" and t.body.get_parent()==t and t.body.collision_layer==1 and t.body.is_in_group("estate_interactable"))
  var hay:Dictionary=p.source_hay_bank;var hay_node:Node=bindings.hay_port
  assert(hay.new_physical_control and hay.source_anchor_unchanged and not seen.has(int(hay.body_id)) and hay_node.body.get_parent()==hay_node and hay_node.body.collision_layer==1 and hay_node.body.is_in_group("estate_interactable"))
  assert(bindings.sim.goods==w.shared_runtime.director.goods and bindings.sim.clock==w.simulation_climate.clock)
  return {"exact_original_bodies":seen.size(),"new_hay_control":true,"actual_hay_anchor_unchanged":true,"pending_storage_controls":5,"source_transforms_match_retired":true,"canonical_readouts":16,"same_goods_and_clock":true}
 func life_sources(w:Node)->Dictionary:
  var needs_ui:Node=w.needs_ui;var seat:Dictionary=w.home.house.get("seat_source_proof");assert(seat.ok and seat.same_original_shape_and_visual and seat.shape_global_unchanged and seat.visual_global_unchanged)
  var chair:AnimatableBody3D=needs_ui.get("chair");assert(is_instance_valid(chair) and needs_ui.get("motion").get("chair")==chair and chair.get_meta("actual_chair_collision_shape").get_parent()==chair and chair.get_meta("actual_chair_source_wrapper").get_parent()==chair)
  var bed:Node=needs_ui.get("sleep_berth");var wash:Node=needs_ui.get("shower_fixture");assert(is_instance_valid(bed) and is_instance_valid(wash))
  var bp:Dictionary=bed.proof();var wp:Dictionary=wash.proof()
  assert(bp.exact_source_coarse_bed_shape_preserved and not bp.currently_claimed and wp.source_glass_unchanged and wp.tray_collider_source_bounds_exact and not wp.active)
  assert(needs_ui.bridge==w.meal_bridge and w.meal_bridge.goods==w.shared_runtime.director.goods and w.meal_bridge.clock==w.simulation_climate.clock and not needs_ui.seating_blocks_save())
  assert(is_instance_valid(w.kitchen_ui) and w.kitchen_ui.model==w.shared_runtime.kitchen and w.shared_runtime.kitchen.clock==w.simulation_climate.clock)
  var cache:Dictionary=w.home.house.call("metrics");assert(cache.enabled and cache.hits>0)
  return {"exact_source_chair":true,"exact_mattress_source":bp,"exact_shower_source":wp,"same_clock_ledger":true,"cache_hits":cache.hits,"no_active_occupancy":true}
 func mismatch(a:Variant,b:Variant,path:String)->String:
  var ta:int=typeof(a);var tb:int=typeof(b)
  if ta in [TYPE_INT,TYPE_FLOAT] and tb in [TYPE_INT,TYPE_FLOAT]:
   return "" if float(a)==float(b) else path+": numeric values "+str(a)+" != "+str(b)
  if ta!=tb:return path+": type differs "+str(ta)+" != "+str(tb)
  if ta==TYPE_DICTIONARY:
   if a.size()!=b.size():return path+": dictionary size differs "+str(a.size())+" != "+str(b.size())
   for k in a:
    if not b.has(k):return path+"/"+str(k)+": absent"
    var why:=mismatch(a[k],b[k],path+"/"+str(k));if not why.is_empty():return why
   return ""
  if ta==TYPE_ARRAY:
   if a.size()!=b.size():return path+": list size differs"
   for i in range(a.size()):
    var why:=mismatch(a[i],b[i],path+"/"+str(i));if not why.is_empty():return why
   return ""
  return "" if a==b else path+": values "+str(a)+" != "+str(b)
 func place(w:Node,at:Vector3)->void:
  # Explicit staged cross-estate approach, never a continuous travel proof.
  w.player.global_position=at;w.player.velocity=Vector3.ZERO;await ticks(8)
 func actual_e(w:Node,target:Node,aim:Vector3)->void:
  await w.aim_a30(aim);await ticks(4)
  assert(w.player.hit_interactable()==target and w.player.focused_interactable==target,"Actual E ray mismatch: "+str(target.name))
  await key(KEY_E)
 func approach_store(w:Node)->void:
  var shelf:Node=w.store_port8;var workshop:Node=w.geometry.workshop
  await place(w,workshop.to_global(Vector3(2.9,.17,1.10)))
  assert(w.player.is_on_floor() and shelf.actual_reach(),"Actual workshop source reach/floor")
  await actual_e(w,shelf,shelf.source_shape.global_position)
  assert(w.store_ui8.root.visible and not w.player.control_enabled)
 func buy_and_issue(w:Node)->Dictionary:
  var g=w.shared_runtime.director.goods;var c=w.shared_runtime.tool_custody;var shop:Node=w.farm_shop
  assert(c.goods==g and c.clock==w.simulation_climate.clock and c.inventory==w.player.inventory and c.records.is_empty())
  assert(w.player.inventory.items.size()==3 and w.player.inventory.slots().is_empty())
  var cash:int=g.cash_idr;var merc:int=g.stock("shop","spade")
  await key(KEY_F4);assert(shop.modal.visible)
  for i in range(shop.delivery_destinations.size()):
   if shop.to_zone()=="tool-store":break
   await click(shop.dest_btn)
  assert(shop.to_zone()=="tool-store" and shop.item_buttons.has("spade"))
  shop.scroll.ensure_control_visible(shop.item_buttons["spade"]);await frames(4);await click(shop.item_buttons["spade"])
  assert(shop.qty==1);await click(shop.buttons.plus);assert(shop.qty==2);await click(shop.buttons.commit)
  var buy:Dictionary=shop.last_tool_purchase;assert(buy.ok and buy.uids.size()==2 and buy.uids[0]!=buy.uids[1] and shop.actual_actions==1)
  assert(g.cash_idr==cash-70000 and g.stock("shop","spade")==merc-2 and g.stock("tool-store","spade")==2 and g.stock("tool-issued","spade")==0)
  assert(w.player.inventory.items.size()==3);await click(shop.buttons.close);assert(not shop.modal.visible and w.player.control_enabled)
  await approach_store(w)
  var first:String=buy.uids[0];var second:String=buy.uids[1]
  await click(w.store_ui8.issue_buttons[first]);assert(w.store_ui8.last_result.ok)
  get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(4);assert(w.android_back_s10.last_route=="tool-store" and not w.store_ui8.root.visible and w.player.input_available())
  assert(w.tool_world8.pickups.has(first) and not w.tool_world8.pickups.has(second))
  await key(KEY_Q);assert(w.player.inventory.equipped==first and w.player.inventory.items[first].kind=="rusted_spade_01" and is_instance_valid(w.player.equipped_model))
  assert(g.stock("tool-store","spade")==1 and g.stock("tool-issued","spade")==1 and c.records[second].location=="storage")
  return {"first":first,"second":second,"cash":cash,"merchant":merc,"buy_receipt":buy.canonical_receipt,"shelf":w.store_port8.proof}
 func actual_sow_and_drop_pick(w:Node,first:String)->Dictionary:
  var g=w.shared_runtime.director.goods;var c:Node=w.farm_bindings.cell;var station:Node=w.farm_bindings.stations.seedbank
  assert(c.phase_name=="empty" and g.stock("seedbank","maize_grain_seed")==200)
  # Repeat accepted A100 source shutter/aisle and seed-control route.
  await place(w,w.grain.to_global(Vector3(0,.04,11.05)))
  if not w.grain.shutter.opened:
   await w.actual_bank_interact(w.grain.shutter,0.,-.04,330);assert(w.grain.shutter.opened)
  await w.bank_go(0.,8.6,"S8 actual grain entry")
  await w.bank_go(0.,3.03,"S8 actual grain central aisle")
  await w.bank_go(.9,-2.03,"S8 actual seed source")
  await actual_e(w,station,station.global_position)
  assert(g.stock("house-carried","maize_grain_seed")==20 and g.stock("seedbank","maize_grain_seed")==180)
  # Actual field cell ray + E uses purchased UID with exact spade kind.
  var at:Vector3=w.geometry.v(158.9025,119.97,.12);await place(w,at)
  assert(w.player.inventory.equipped==first and c.sow_tool_equipped())
  await actual_e(w,c,c.global_position+Vector3.UP*.30)
  assert(c.phase_name=="sown" and g.stock("house-carried","maize_grain_seed")==0)
  var registry=w.shared_runtime.registry;assert(registry==w.shared_runtime.director.physical_registry and c.registry==registry)
  var uid:String=registry.active(registry.MAIZE);assert(not uid.is_empty() and registry.active_record(registry.MAIZE).crop=="maize_lamuru")
  var sow:Dictionary={}
  for event in w.shared_runtime.director.events.values():
   if event.kind=="physical_sow" and event.details.cycle_uid==uid:sow=event
  assert(not sow.is_empty())
  # Drop on open field approach, facing away from cell. No ledger mutation.
  var away:Vector3=(w.player.global_position-c.global_position).normalized();away.y=0.;await w.aim_a30(w.player.head.global_position+away*2.)
  var pre:Dictionary=g.state();await key(KEY_G);assert(w.player.inventory.equipped=="" and w.player.inventory.items[first].location=="world")
  await ticks(4);var pickup:Node=w.tool_world8.pickups[first]
  assert(pickup.mesh_model.visible and not pickup.collider_shape.disabled)
  await actual_e(w,pickup,pickup.collider_shape.global_position);assert(w.player.inventory.items[first].location=="inventory")
  await key(KEY_Q);assert(w.player.inventory.equipped==first and mismatch(pre,g.state(),"drop-pick goods").is_empty())
  return {"actual_seed_source_e":true,"actual_sow_e":true,"sow_receipt":sow,"actual_drop_g_pickup_e_equip_q":true,"same_ledger_after_drop_pick":true}
 func actual_rice_seed_and_sow(w:Node,first:String)->Dictionary:
  var g=w.shared_runtime.director.goods;var shop:Node=w.farm_shop;var registry=w.shared_runtime.registry
  assert(registry.active(registry.RICE).is_empty() and g.stock("seedbank","rice_grain_seed")==0 and g.stock("house-carried","rice_grain_seed")==0)
  await key(KEY_F4);assert(shop.modal.visible)
  for i in range(shop.delivery_destinations.size()):
   if shop.to_zone()=="seedbank":break
   await click(shop.dest_btn)
  assert(shop.to_zone()=="seedbank" and shop.item_buttons.has("rice_grain_seed"))
  shop.scroll.ensure_control_visible(shop.item_buttons["rice_grain_seed"]);await frames(4);await click(shop.item_buttons["rice_grain_seed"])
  assert(shop.qty==1000)
  var quoted:Dictionary=shop.quote("rice_grain_seed",1000);var before_cash:int=g.cash_idr;var merchant:int=g.stock("shop","rice_grain_seed");assert(quoted.ok)
  await click(shop.buttons.commit)
  assert(g.stock("seedbank","rice_grain_seed")==1000 and g.stock("shop","rice_grain_seed")==merchant-1000 and g.cash_idr==before_cash-int(quoted.total_idr) and shop.result.ok)
  await click(shop.buttons.close);assert(not shop.modal.visible and w.player.control_enabled)
  # Exact original rice-2-out physical panel on opposite bank side. Approach
  # from original face (staged cross-estate, not continuous player travel).
  var port:Node=w.rice_bank_s13.rice_seed
  await place(w,port.global_position+port.global_basis.z*1.40-Vector3.UP*1.05)
  await actual_e(w,port,port.global_position)
  assert(g.stock("seedbank","rice_grain_seed")==940 and g.stock("house-carried","rice_grain_seed")==60)
  var cell:Node=w.rice_plot_s12;await place(w,cell.global_position+Vector3(0,0,2.0))
  assert(w.player.inventory.equipped==first)
  await actual_e(w,cell,cell.global_position+Vector3.UP*.425)
  var uid:String=registry.active(registry.RICE)
  assert(not uid.is_empty() and registry.active_record(registry.RICE).crop=="rice_inpari32" and g.stock("house-carried","rice_grain_seed")==0)
  return {"actual_shop_seedbank_delivery":true,"actual_original_rice_panel_e":true,"actual_rice_cell_e":true,"physical_same_spade_uid":first,"seed_left_g":940,"cycle_uid":uid,"same_registry":registry==w.shared_runtime.director.physical_registry}
 func run()->void:
  assert(DisplayServer.get_name()=="headless" and "--a124-farm-life-menu-qa" in OS.get_cmdline_user_args())
  assert(ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a115_life_s7d_review.tscn")
  assert(not FileAccess.file_exists(SAVE),"Isolated save exists; refuse overwrite")
  GameState.resume_requested=false
  get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU)
  if not is_instance_valid(menu):return
  assert(menu.continue_game.disabled)
  await click(menu.new_game);var w:=await wait_scene(WORLD)
  if not is_instance_valid(w):return
  assert(not GameState.resume_requested)
  receipts["new"]=world_check(w)
  if not stage_result_ok("new_world_check",receipts["new"]):return
  var purchase:=await buy_and_issue(w);receipts["purchase"]=purchase
  if not stage_result_ok("tool_purchase_issue",purchase):return
  var first:String=purchase.first;var second:String=purchase.second
  receipts["tool_usage"]=await actual_sow_and_drop_pick(w,first)
  if not stage_result_ok("maize_sow",receipts["tool_usage"]):return
  receipts["rice_usage"]=await actual_rice_seed_and_sow(w,first)
  if not stage_result_ok("rice_sow",receipts["rice_usage"]):return
  assert(w.shared_runtime.tool_custody.valid() and w.player.inventory.equipped==first)
  var pos:Vector3=w.player.global_position
  await key(KEY_ESCAPE);assert(w.pause_ui.visible);await click(find_button(w.pause_ui,"Save & Main Menu"));menu=await wait_scene(MENU)
  if not is_instance_valid(menu):return
  assert(not menu.continue_game.disabled and get_tree().get_nodes_in_group("ely_android_back_router_s10").is_empty());var saved:Dictionary=GameState.read_json(SAVE)
  assert(saved.version==2 and saved.inventory.version==2 and saved.farm_runtime_s4.version==5 and saved.inventory.equipped==first and saved.inventory.purchased[first].location=="issued" and saved.inventory.purchased[second].location=="storage")
  await click(menu.continue_game);w=await wait_scene(WORLD)
  if not is_instance_valid(w):return
  assert(GameState.resume_requested)
  receipts["continue"]=world_check(w)
  if not stage_result_ok("continue_world_check",receipts["continue"]):return
  assert(receipts["new"].facade_proof==receipts["continue"].facade_proof)
  var runtime=w.shared_runtime;var g=runtime.director.goods;var c=runtime.tool_custody
  assert(w.player.global_position.distance_to(pos)<.25 and w.player.inventory.equipped==first and c.records[second].location=="storage")
  assert(mismatch(saved.farm_runtime_s4.director.goods,g.state(),"restored goods").is_empty())
  assert(mismatch(saved.inventory,c.state(),"restored tool inventory").is_empty())
  assert(runtime.registry.active(runtime.registry.RICE)==receipts["rice_usage"].cycle_uid and runtime.registry.active_record(runtime.registry.RICE).crop=="rice_inpari32" and g.stock("seedbank","rice_grain_seed")==940)
  assert(w.farm_bindings.cell.phase_name=="sown" and runtime.state().shared_game_ms>=int(saved.farm_runtime_s4.shared_game_ms) and runtime.state().shared_game_ms-int(saved.farm_runtime_s4.shared_game_ms)<60000)
  assert(w.tool_world8.pickups.has(first) and not w.tool_world8.pickups.has(second))
  var before_cash:int=g.cash_idr;await approach_store(w);await click(w.store_ui8.return_buttons[first]);assert(w.store_ui8.last_result.ok)
  get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(4);assert(w.android_back_s10.last_route=="tool-store" and not w.store_ui8.root.visible and w.player.input_available());await ticks(4)
  assert(c.valid() and c.records[first].location=="storage" and c.records[second].location=="storage" and not w.player.inventory.items.has(first) and w.player.inventory.equipped=="" and not w.tool_world8.pickups.has(first))
  assert(g.stock("tool-store","spade")==2 and g.stock("tool-issued","spade")==0 and g.stock("shop","spade")==purchase.merchant-2 and g.cash_idr==before_cash and w.player.inventory.items.size()==3)
  receipts.merge({"real_new_save_continue":true,"exact_goods_inventory_restored":true,"actual_return_post_continue":true,"actual_s10_back_store_close":true,"a124_mask_and_a122_headless_skip":true,"outer_save_schema":2,"runtime_schema":5,"inventory_schema":2,"actual_source_controls_preserved":29,"hay_control_preserved":true,"source_facade_preserved":true,"default_scene_unchanged":true,"staged_cross_farm_approaches":true,"native_visual_claimed":false,"physical_android_claimed":false})
  var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a124-farm-life-review");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify(receipts,"\t"));f.close()
  print("A124_FARM_LIFE_ACTUAL_MENU_NEW_CONTINUE_PASS");get_tree().quit(0)
