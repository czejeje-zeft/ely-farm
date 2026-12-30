extends Node
## Opt-in full-world native headless structural/gameplay gate. No visual proof.
func _ready()->void:
 var runner:=Runner.new();runner.name="FishS19FullEstateQARunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 const MENU="res://menu_integrated_a130_fish_s18_candidate.tscn"
 const WORLD="res://estate_integrated_a130_fish_s18_candidate.tscn"
 const SAVE="user://elyfarm-a130-fish-s18-review-save.json"
 const Model=preload("res://fish_growth_water_s19.gd")
 var failed:bool=false
 var begin_ms:int=0
 var events:Array=[]
 var out:String=""
 func _ready()->void:
  begin_ms=Time.get_ticks_msec();call_deferred("run")
 func reject(stage:String,detail:String)->bool:
  if failed:return false
  failed=true
  var row:Dictionary={"stage":stage,"detail":detail,"success_marker_emitted":false}
  print("S19_FULL_ESTATE_QA_REJECTED ",JSON.stringify(row))
  push_error("S19 full estate QA "+stage+": "+detail);get_tree().quit(1);return false
 func check(ok:bool,stage:String,detail:String)->bool:
  return true if ok else reject(stage,detail)
 func checkpoint(tag:String)->void:
  var row:Dictionary={"tag":tag,"elapsed_ms":Time.get_ticks_msec()-begin_ms}
  events.append(row);print("S19_FULL_ESTATE_CHECKPOINT ",JSON.stringify(row))
 func frames(n:int=4)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int=4)->void:
  for i in range(n):await get_tree().physics_frame
 func eq(a:Variant,b:Variant)->bool:
  return JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))
 func world_ready(w:Node)->bool:
  var binding:Variant=w.get("fish_feed_s18")
  return w.get("source_ready8")==true and w.get("source_ready12")==true and w.get("needs_ready")==true and binding!=null and binding.authority!=null
 func wait_scene(path:String)->Node:
  var deadline:int=Time.get_ticks_msec()+180000
  for i in range(12000):
   if failed:return null
   var w:=get_tree().current_scene
   if is_instance_valid(w) and w.scene_file_path==path:
    if path==MENU:
     await frames(8)
     if is_instance_valid(w) and get_tree().current_scene==w:return w
    elif not str(w.get("simulation_fault")).is_empty():
     reject("world-ready",str(w.get("simulation_fault")));return null
    elif world_ready(w):
     await frames(4)
     if is_instance_valid(w) and get_tree().current_scene==w and world_ready(w) and str(w.get("simulation_fault")).is_empty():return w
   if Time.get_ticks_msec()>deadline:break
   await get_tree().process_frame
  reject("scene-timeout",path);return null
 func click(b:Button)->bool:
  if not check(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled,"button","missing/disabled button"):return false
  var p:=b.get_global_rect().get_center();var vp:=get_viewport()
  var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;vp.push_input(m,true)
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;vp.push_input(e,true);await frames(2)
  e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;vp.push_input(e,true);await frames(4)
  return true
 func key(k:int)->void:
  var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;Input.parse_input_event(e);await ticks(4)
  e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;Input.parse_input_event(e);await ticks(4);await frames(2)
 func find_button(n:Node,t:String)->Button:
  for b in n.find_children("*","Button",true,false):
   if b.text==t and b.is_visible_in_tree():return b
  return null
 func legacy_fish_pristine(w:Node)->bool:
  if not is_instance_valid(w.fish_school) or not w.fish_school.valid() or w.fish_school.fish.size()!=60 or w.fish_school.feed_stock_g!=20000 or w.fish_school.consumed_g!=0:return false
  for id in FishFeedAuthorityS18.PROFILES:
   if not w.fish_school.cells.has(id) or int(w.fish_school.cells[id].count)!=12 or int(w.fish_school.cells[id].feed_delivered_g)!=0:return false
  return true
 func contracts(w:Node)->bool:
  if not check(world_ready(w) and str(w.simulation_fault).is_empty() and w.fish_feed_s18.save_safe(),"contracts","world/binding fault"):return false
  var a:FishFeedAuthorityS18=w.fish_feed_s18.authority
  var g:SimGoodsLedgerS4=w.shared_runtime.director.goods
  if not check(a.ledger==g and a.clock==w.simulation_climate.clock and w.shared_runtime.state().version==5 and w.a33_path()==SAVE and w.fish_feeders.size()==5 and legacy_fish_pristine(w),"contracts","shared clock/ledger/fish/schema mismatch"):return false
  if not check(w.lights_a55.fixture_count==45 and w.home.house.facade_a55_proof().all_wall_surfaces_exact_material and not w.use_a56_facade(),"contracts","A55 original source guard"):return false
  for id in FishFeedAuthorityS18.PROFILES:
   var f:FishFeedA52=w.fish_feeders.get(id)
   if not check(is_instance_valid(f) and f.school==w.fish_school and f.canonical_s18==a and f.species==id,"contracts","source feeder "+id):return false
   var count:int=0
   for n in f.get_children():
    if n is StaticBody3D and n.is_in_group("estate_interactable") and n.collision_layer==1:count+=1
   if not check(count==1,"contracts","source physical body "+id):return false
  return true
 func buy(w:Node,id:String)->Dictionary:
  var g:SimGoodsLedgerS4=w.shared_runtime.director.goods;var shop:Node=w.farm_shop
  await key(KEY_F4)
  if not check(shop.modal.visible,"shop","actual F4 did not open"):return {}
  if shop.mode!="buy":
   if not await click(shop.buttons.buy):return {}
  for i in range(shop.delivery_destinations.size()):
   if shop.to_zone()=="feedbank":break
   if not await click(shop.dest_btn):return {}
  if not check(shop.to_zone()=="feedbank" and shop.item_buttons.has(id),"shop","actual item/destination "+id):return {}
  shop.scroll.ensure_control_visible(shop.item_buttons[id]);await frames(4)
  if not await click(shop.item_buttons[id]):return {}
  var qty:int=int(g.catalog[id].price_basis)
  var quote:Dictionary=shop.quote(id,qty)
  if not check(qty==1000 and shop.qty==qty and quote.ok,"shop","actual default dose/quote "+id):return {}
  var cash:int=g.cash_idr;var local:int=g.stock("feedbank",id);var merchant:int=g.stock("shop",id)
  if not await click(shop.buttons.commit):return {}
  if not check(shop.result.ok and g.cash_idr==cash-int(quote.total_idr) and g.stock("feedbank",id)==local+qty and g.stock("shop",id)==merchant-qty,"shop","canonical transaction "+id):return {}
  var receipt:Dictionary=shop.result.duplicate(true)
  if not await click(shop.buttons.close):return {}
  if not check(not shop.modal.visible and w.player.input_available(),"shop","close input"):return {}
  return receipt
 func actual_feed(w:Node,id:String,expected:bool)->bool:
  var f:FishFeedA52=w.fish_feeders[id]
  var dir:Vector3=Vector3.RIGHT if w.fish_school.cells[id].edge=="west" else Vector3.BACK
  w.player.global_position=f.global_position+dir*1.2;w.player.position.y=.08;w.player.velocity=Vector3.ZERO
  await w.aim_a30(f.global_position+Vector3.UP*.32);await ticks(8)
  if not check(w.player.hit_interactable()==f and w.player.focused_interactable==f,"feed-ray","actual E source "+id):return false
  var a:FishFeedAuthorityS18=w.fish_feed_s18.authority;var g:SimGoodsLedgerS4=a.ledger
  var p:Dictionary=FishFeedAuthorityS18.PROFILES[id];var count:int=g.transactions.size();var stock:int=g.stock("feedbank",p.item);var cash:int=g.cash_idr
  var day:int=a.day();var prior:bool=g.transactions.has(a.tx_id(id,day))
  if not check(prior!=expected,"feed","unexpected current-day prior receipt "+id):return false
  await key(KEY_E)
  if not check(g.transactions.has(a.tx_id(id,day)) and g.transactions.size()==count+(1 if expected else 0) and g.stock("feedbank",p.item)==stock-(int(p.g) if expected else 0) and g.cash_idr==cash and a.day()==day,"feed","actual E debit count/amount/cash "+id):return false
  if not check(legacy_fish_pristine(w),"feed","legacy source private counter mutated"):return false
  return true
 func next_calendar_day(w:Node)->bool:
  var climate:SimWorldClimateAdapterS1=w.simulation_climate;var clock:SimWorldClockS0=climate.clock
  var d:int=w.fish_feed_s18.authority.day();var now_ms:int=clock.game_ms
  var target_ms:int=((d+1)*86400-clock.start_local_unix)*1000+300000
  if not check(target_ms>now_ms and not clock.paused,"clock","cannot close calendar day"):return false
  # Exact accepted S14 QA explicit-time receipt path, not a second fish clock.
  # This jump is explicitly not a sleep interaction or continuous playthrough.
  w.explicit_crop_sleep=true;climate.advance_minutes(float(target_ms-now_ms)/60000.)
  var r:Dictionary=climate.last_receipt
  var x:Dictionary=w.shared_runtime.consume_receipt(r)
  if not check(x.ok,"clock","shared elapsed receipt rejected"):return false
  var jobs:Array[Dictionary]=[];jobs.assign(x.get("kitchen_receipts",[]));w.kitchen_ui.apply_job_receipts(jobs)
  w.farm_bindings.consume_receipt(r,true)
  if not check(w.feed_needs_receipt101(r),"clock","needs receipt rejected"):return false
  w.farm_services.sync_after_shared_receipt()
  w.moisture.advance(float(r.elapsed_game_ms)/60000.,float(climate.sample().rain));w.climate_director.apply_sample();w.apply_a55_sample(climate.sample())
  w.explicit_crop_sleep=false
  return check(w.shared_runtime.director.last_game_ms==clock.game_ms and w.meal_bridge.clock==clock and w.fish_feed_s18.authority.day()==d+1,"clock","canonical consumer/day mismatch")
 func conserved(report:Dictionary)->bool:
  if report.is_empty() or report.cells.size()!=5 or not report.model_only or report.harvest_enabled:return false
  for id in report.cells:
   if not Model.new().conserved(report.cells[id]):return false
  return true
 func run()->void:
  out=OS.get_environment("ELY_S19_FULL_OUT")
  if not check(DisplayServer.get_name()=="headless" and "--a130-fish-s19-full-headless" in OS.get_cmdline_user_args() and not out.is_empty(),"startup","requires explicit headless and output"):return
  if not check(DirAccess.make_dir_recursive_absolute(out)==OK and not FileAccess.file_exists(SAVE) and ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a124_farm_life_review.tscn","startup","fresh save and exact default menu required"):return
  GameState.render_quality=0;GameState.adaptive_resolution=false;GameState.resume_requested=false
  checkpoint("menu-start")
  get_tree().change_scene_to_file(MENU)
  var menu:=await wait_scene(MENU)
  if not is_instance_valid(menu):return
  if not check(menu.continue_game.disabled,"menu","new save expected"):return
  if not await click(menu.new_game):return
  checkpoint("world-new-start")
  var w:=await wait_scene(WORLD)
  if not is_instance_valid(w) or not contracts(w):return
  checkpoint("world-new-ready")
  var a:FishFeedAuthorityS18=w.fish_feed_s18.authority
  var before:Dictionary=a.growth_report()
  var bought:Array=[]
  for item in ["fish-feed-omnivore","fish-feed-carnivore"]:
   var receipt:Dictionary=await buy(w,item)
   if receipt.is_empty():return
   bought.append(receipt);checkpoint("shop-"+item)
  for id in FishFeedAuthorityS18.PROFILES:
   if not await actual_feed(w,id,true):return
   if not await actual_feed(w,id,false):return
   checkpoint("actual-feed-"+id)
  var pending:Dictionary=a.growth_report()
  if not check(conserved(pending) and pending.closed_calendar_days==before.closed_calendar_days,"pending","daily feed stage"):return
  for id in pending.cells:
   if not check(pending.cells[id].growth_mg==before.cells[id].growth_mg and pending.cells[id].pending_today_offered_mg==int(FishFeedAuthorityS18.PROFILES[id].g)*1000,"pending","growth before closure "+id):return
  var goods_before:Dictionary=a.ledger.state()
  if not next_calendar_day(w):return
  var closed:Dictionary=a.growth_report()
  if not check(conserved(closed) and closed.closed_calendar_days==pending.closed_calendar_days+1 and eq(goods_before,a.ledger.state()),"closed-day","canonical same goods/closed model"):return
  for id in closed.cells:
   if not check(closed.cells[id].growth_mg>pending.cells[id].growth_mg and closed.cells[id].pending_today_offered_mg==0,"closed-day","model intake/growth "+id):return
  checkpoint("closed-day-model-verified")
  var pos:Vector3=w.player.global_position
  await key(KEY_ESCAPE)
  if not check(w.pause_ui.visible,"save","actual pause"):return
  if not await click(find_button(w.pause_ui,"Save & Main Menu")):return
  menu=await wait_scene(MENU)
  if not is_instance_valid(menu):return
  var saved:Dictionary=GameState.read_json(SAVE)
  if not check(not menu.continue_game.disabled and int(saved.get("version",0))==2 and int(saved.get("farm_runtime_s4",{}).get("version",0))==5 and int(saved.get("inventory",{}).get("version",0))==2 and eq(saved.farm_runtime_s4.director.goods,goods_before),"save","real save schema and canonical goods"):return
  checkpoint("actual-save-menu")
  if not await click(menu.continue_game):return
  checkpoint("world-continue-start")
  w=await wait_scene(WORLD)
  if not is_instance_valid(w) or not contracts(w):return
  a=w.fish_feed_s18.authority
  if not check(GameState.resume_requested and w.player.global_position.distance_to(pos)<.25 and eq(saved.farm_runtime_s4.director.goods,a.ledger.state()) and eq(a.growth_report(),closed),"continue","actual ledger/model projection and placement"):return
  checkpoint("world-continue-ready")
  if not await actual_feed(w,"sepat",true):return
  if not await actual_feed(w,"sepat",false):return
  var continued:Dictionary=a.growth_report()
  if not check(conserved(continued) and continued.cells.sepat.pending_today_offered_mg==24000 and continued.cells.sepat.growth_mg==closed.cells.sepat.growth_mg,"continue","next-day feed pending and no new growth"):return
  var proof:Dictionary={"actual_full_estate":true,"headless":true,"native_visual_claimed":false,"physical_android_claimed":false,"actual_menu_new_save_continue":true,"actual_source_station_rays":12,"source_fish":60,"actual_shop_receipts":bought,"source_facade45_preserved":true,"pending":pending,"closed":closed,"continued":continued,"same_canonical_ledger_clock":true,"save_schema5":true,"model_reconstructed":true,"fish_harvest_enabled":false,"biological_accuracy_claimed":false,"staged_cross_estate_approaches":true,"explicit_time_jump_not_sleep_interaction":true,"events":events}
  var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE)
  if not check(f!=null,"proof","write failed"):return
  f.store_string(JSON.stringify(proof,"\t"));f.close()
  print("S19_ACTUAL_FULL_ESTATE_FISH_NEW_SAVE_CONTINUE_PASS");get_tree().quit(0)
