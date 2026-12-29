extends Node
## Real production-candidate menu, button events, save, and Continue.
## Headless structural/continuity QA only, never a native visual proof.
func _ready()->void:
 var runner:=Runner.new();runner.name="A122InputBackMenuQARunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 const MENU:="res://menu_integrated_a115_life_s7d_review.tscn"
 const WORLD:="res://estate_integrated_a115_life_s7d_review.tscn"
 const SAVE:="user://elyfarm-a115-life-s7d-review-save.json"
 const Gate=preload("res://estate_resource_gate_a113.gd")
 var receipts:Dictionary={}
 func _ready()->void:call_deferred("run")
 func frames(n:int=4)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int=4)->void:
  for i in range(n):await get_tree().physics_frame
 func wait_scene(path:String)->Node:
  for i in range(12000):
   var s:=get_tree().current_scene
   if is_instance_valid(s) and s.scene_file_path==path:
    if path==MENU:await frames(8);return s
    if is_instance_valid(s.get("preservation_bindings")) and bool(s.get("needs_ready")) and not s.get("garden_proof113r2").is_empty():await frames(4);return s
   await get_tree().process_frame
  assert(false,"scene did not load "+path);return null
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
  assert(r.version==4 and r.shared_game_ms==w.simulation_climate.clock.game_ms and not r.livestock_arrived and r.arrival_event.is_empty())
  var seed:int=w.shared_runtime.director.goods.stock("seedbank","maize_grain_seed");assert(seed==200)
  assert(w.a33_path()==SAVE and not w.use_a56_facade())
  assert(w.tree_light_a122==null and w.tree_light_proof_a122.headless_visual_skip and not w.tree_light_proof_a122.applied and w.tree_light_proof_a122.actual_material_slots==0)
  var facade:Dictionary=w.home.house.facade_a55_proof()
  assert(facade.solid_wall_meshes==108 and facade.white_gable_panels==4 and facade.all_wall_surfaces_exact_material and facade.original_wood_trim_door_roof_retained)
  assert(str(facade.plaster_texture).ends_with("/white_plaster_02/clean-plaster.jpg"))
  var storage:Dictionary=source_controls(w)
  var life:Dictionary=life_sources(w)
  return {"resource_gate":gate,"apiary_headless_skip":h,"garden_headless_skip":g,"r61_furniture":51,"r61_spines":206,"r61_soft_goods":9,"r61_contact_count":3,"runtime_schema":r.version,"clock_ms":r.shared_game_ms,"opening_maize_seed":seed,"shared_kitchen_and_clock":true,"a55_facade_retained":true,"a55_facade_material_roles":facade,"storage_source_controls":storage,"life_source_controls":life}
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
 func os_back(w:Node,expected:String)->void:
  get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
  await frames(4);assert(w.android_back_s10.last_route==expected,"Expected Back "+expected)
 func back_check(w:Node)->Dictionary:
  assert(ProjectSettings.get_setting("application/config/quit_on_go_back")==false and w.android_back_s10.active_runtime)
  assert(get_tree().get_nodes_in_group("ely_android_back_router_s10").size()==1 and w.player.input_available())
  var pre:Dictionary=w.shared_runtime.director.goods.state()
  var epoch:int=w.player.input_epoch;w.player.queue_inventory_action("equip_toggle");w.player.queue_touch_jump()
  await os_back(w,"pause-open");assert(w.pause_ui.visible and not w.player.control_enabled and w.player.input_epoch>epoch and w.player.pending_inventory_action=="" and not w.player.touch_jump_requested)
  await os_back(w,"pause-resume");assert(not w.pause_ui.visible and w.player.input_available())
  await key(KEY_F4);assert(w.farm_shop.modal.visible and not w.immersive_r2.root.visible)
  w.immersive_r2.source_action("map");assert(not w.map_ui.visible)
  await os_back(w,"shop");assert(not w.farm_shop.modal.visible and w.player.input_available() and w.immersive_r2.root.visible)
  await key(KEY_F3);assert(w.calendar_hud.modal.visible and not w.immersive_r2.root.visible)
  await os_back(w,"calendar");assert(not w.calendar_hud.modal.visible and w.player.input_available())
  await key(KEY_F5);assert(w.life_hud.modal.visible and not w.immersive_r2.root.visible)
  await os_back(w,"life");assert(not w.life_hud.modal.visible and w.player.input_available())
  await key(KEY_TAB);assert(w.shortcuts89.menu_panel.visible and w.pause_ui.visible)
  await os_back(w,"bag-controls");assert(not w.shortcuts89.menu_panel.visible and not w.pause_ui.visible and w.player.input_available())
  assert(mismatch(pre,w.shared_runtime.director.goods.state(),"Back goods").is_empty())
  return {"actual_pause_resume":true,"actual_shop_calendar_life_bag":true,"pending_input_cleared":true,"same_goods":true,"one_owner_router":true,"synthetic_os_notification":true}
 func run()->void:
  assert(DisplayServer.get_name()=="headless" and "--a122-input-back-menu-qa" in OS.get_cmdline_user_args())
  assert(not FileAccess.file_exists(SAVE),"Existing review save present; refuse destructive New smoke")
  GameState.resume_requested=false
  var configured:=str(ProjectSettings.get_setting("application/run/main_scene"))
  var historical:bool="--a136-historical-a115" in OS.get_cmdline_user_args()
  assert(configured==("res://menu_integrated_a124_farm_life_review.tscn" if historical else MENU),"Unexpected configured main scene: "+configured)
  get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU);assert(menu.continue_game.disabled)
  receipts["configured_main_scene"]=configured;receipts["actual_historical_menu"]=MENU;receipts["historical_explicit"]=historical
  await click(menu.new_game);var world:=await wait_scene(WORLD);assert(not GameState.resume_requested)
  receipts["new"]=world_check(world);receipts["back_new"]=await back_check(world);print("A122_INPUT_BACK_REAL_NEW_VERIFIED")
  var pos:Vector3=world.player.global_position
  await key(KEY_ESCAPE);assert(world.pause_ui.visible);var save:=find_button(world.pause_ui,"Save & Main Menu");assert(save);await click(save)
  menu=await wait_scene(MENU);assert(not menu.continue_game.disabled and get_tree().get_nodes_in_group("ely_android_back_router_s10").is_empty())
  var saved:Dictionary=GameState.read_json(SAVE);assert(saved.version==2 and saved.farm_runtime_s4.version==4 and saved.has("crop_work_s4") and saved.has("player_needs_shared"))
  assert(not saved.has("garden113r2") and not saved.has("apiary114"));var saved_ms:int=saved.farm_runtime_s4.shared_game_ms
  print("A115_LIFE_S7D_REAL_SAVE_MENU_VERIFIED clock=",saved_ms)
  await click(menu.continue_game);world=await wait_scene(WORLD);assert(GameState.resume_requested)
  receipts["continue"]=world_check(world);assert(world.android_back_s10.active_runtime and get_tree().get_nodes_in_group("ely_android_back_router_s10").size()==1)
  assert(world.player.global_position.distance_to(pos)<.25)
  var restored:Dictionary=world.shared_runtime.state()
  assert(restored.shared_game_ms>=saved_ms and restored.shared_game_ms-saved_ms<60000)
  var why:=mismatch(restored.director.goods,saved.farm_runtime_s4.director.goods,"goods");assert(why.is_empty(),why)
  var needs_saved:Dictionary=saved.player_needs_shared;assert(int(needs_saved.version)==1 and needs_saved.has("utility") and needs_saved.has("meal") and needs_saved.has("player_needs"))
  assert(mismatch(world.needs_utility,needs_saved.utility,"needs utility").is_empty())
  assert(world.meal_bridge.is_synced() and world.needs_model.action.is_empty() and not world.needs_ui.seating_blocks_save())
  receipts["actual_new_button"]=true;receipts["actual_save_main_menu_button"]=true;receipts["actual_continue_button"]=true;receipts["saved_schema"]=saved.version;receipts["saved_runtime_schema"]=saved.farm_runtime_s4.version;receipts["saved_ms"]=saved_ms;receipts["restored_ms"]=restored.shared_game_ms;receipts["position_error_m"]=world.player.global_position.distance_to(pos);receipts["canonical_goods_state_equal"]=true;receipts["native_visual_claimed"]=false
  var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a122-input-back-review/headless-menu");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify(receipts,"\t"));f.close()
  print("A122_INPUT_BACK_ACTUAL_MENU_NEW_CONTINUE_PASS");get_tree().quit(0)
