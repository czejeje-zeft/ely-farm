extends Node
## Opt-in full-world native headless structural/gameplay gate. No visual proof.
func _ready()->void:
 var runner:=Runner.new();runner.name="LivestockS24CombinedProductQARunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 const MENU="res://menu_integrated_a130_fish_s18_candidate.tscn"
 const WORLD="res://estate_integrated_a130_fish_s18_candidate.tscn"
 const SAVE="user://elyfarm-a130-fish-s18-review-save.json"
 const Schema=preload("res://sim_livestock_schema_s5.gd")
 const Anchors=preload("res://poultry_nest_anchors_s23.gd")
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
  print("S24_COMBINED_PRODUCT_QA_REJECTED ",JSON.stringify(row))
  push_error("S24 full estate QA "+stage+": "+detail);get_tree().quit(1);return false
 func check(ok:bool,stage:String,detail:String)->bool:
  return true if ok else reject(stage,detail)
 func checkpoint(tag:String)->void:
  var row:Dictionary={"tag":tag,"elapsed_ms":Time.get_ticks_msec()-begin_ms}
  events.append(row);print("S24_COMBINED_PRODUCT_CHECKPOINT ",JSON.stringify(row))
 func frames(n:int=4)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int=4)->void:
  for i in range(n):await get_tree().physics_frame
 func eq(a:Variant,b:Variant)->bool:
  return JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))
 func world_ready(w:Node)->bool:
  var fish:Variant=w.get("fish_feed_s18")
  return w.get("source_ready8")==true and w.get("source_ready12")==true and w.get("needs_ready")==true and is_instance_valid(w.get("farm_services")) and fish!=null and fish.authority!=null and fish.save_safe()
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
 func contracts(w:Node)->Dictionary:
  if not check(world_ready(w) and str(w.simulation_fault).is_empty(),"contracts","world binding fault"):return {}
  var rt=w.shared_runtime
  var g:SimGoodsLedgerS4=rt.director.goods
  var b:LivestockWorldBindingsS5=w.farm_services.herd_bindings
  var fish:Variant=w.get("fish_feed_s18")
  if not check(fish.authority.ledger==g and fish.authority.clock==w.simulation_climate.clock,"contracts","combined fish authority not shared canonical ledger/clock"):return {}
  var p:Dictionary=w.farm_services.proof()
  if not check(rt.ready and not rt.livestock_arrived and rt.livestock.animals.size()==206 and p.same_ledger and p.same_clock and p.year1_animals_inactive and p.exact_source_identities==206 and p.near_cow_collectors==0 and not w.geometry.animals.visible and not w.geometry.animals.active,"contracts","prearrival presence/authority"):return {}
  if not check(rt.state().version==5 and rt.livestock.completed_days==0 and rt.livestock.processed_hours==0 and not rt.arrival_readiness().ready and rt.arrival_readiness().requires_complete_species_diets,"contracts","Year1 readiness/production closed"):return {}
  if not check(w.lights_a55.fixture_count==45 and w.home.house.facade_a55_proof().all_wall_surfaces_exact_material and not w.use_a56_facade(),"contracts","A55 facade regression"):return {}
  for a in rt.livestock.animals.values():
   if not check(a.egg_pending==0 and a.milk_pending_ml==0,"contracts","phantom pending product"):return {}
  for item in ["egg","duck-egg","goose-egg","turkey-egg","milk-raw"]:
   if not check(g.catalog.has(item) and g.stock(Schema.OUTPUT_ZONE,item)==0 and g.stock("house-carried",item)==0,"contracts","phantom carried/holding product "+item):return {}
   if item!="egg":
    if not check(g.stock("shop",item)==0,"contracts","phantom merchant stock "+item):return {}
  var anchor_rows:Dictionary={}
  var geo:EstateGeometryA46=w.geometry
  for sp in Anchors.SHELTERS:
   var spec:Array=Anchors.SHELTERS[sp]
   var pen:PenA46Builder=geo.pens[spec[4]]
   if not check(is_instance_valid(pen),"anchor","actual A46 pen unavailable "+sp):return {}
   var center:Vector3=pen.to_local(geo.v(float(spec[0])+float(spec[2])*.5,float(spec[1])+float(spec[3])*.5,.04))
   var q:Dictionary=Anchors.verified(pen,sp,center)
   var port:LivestockWorldPortS5=b.ports["nest" if sp=="hen" else "nest-"+sp]
   if not check(not q.is_empty() and q.source_box_count==3 and not q.rendered_multimesh_verified and port.species==sp and port.role=="nest" and port.global_position.distance_to(pen.to_global(q.target_local))<.0001 and not port.collection_allowed() and port.prompt()=="Livestock collection unavailable","anchor","wrong source/guard "+sp):return {}
   if not check(port.body.get_parent()==port and port.body.collision_layer==1 and port.body.is_in_group("estate_interactable") and port.body.get_child_count()==1,"anchor","wrong collision body "+sp):return {}
   var shape:CollisionShape3D=port.body.get_child(0)
   if not check(shape.shape is BoxShape3D and shape.shape.size.distance_to(q.target_size)<.0001 and not shape.disabled,"anchor","wrong source dimensions "+sp):return {}
   anchor_rows[sp]={"source_box_count":q.source_box_count,"source_nest_index":q.source_nest_index,"target":str(port.global_position),"shape":str(shape.shape.size),"guard_closed":true}
  var holding:LivestockWorldPortS5=b.ports.holding
  if not check(is_instance_valid(holding) and holding.crate_bounds.size.length()>0.15 and not holding.collection_allowed(),"contracts","actual holding crate or guard missing"):return {}
  var shop=w.farm_shop
  if not check(shop.goods==g and Schema.OUTPUT_ZONE in shop.public_zones and Schema.OUTPUT_ZONE in shop.sale_sources and not Schema.OUTPUT_ZONE in shop.delivery_destinations and not shop.allow_storage_transfer,"shop","holding dispatch/storage contract"):return {}
  return {"anchors":anchor_rows,"roster":p.exact_source_identities,"holding_bounds":str(holding.crate_bounds),"year1_inactive":true,"facade_a55_preserved":true}
 func denied_ports(w:Node)->bool:
  var b:LivestockWorldBindingsS5=w.farm_services.herd_bindings
  var g:SimGoodsLedgerS4=w.shared_runtime.director.goods
  var prior:Dictionary=g.state()
  for sp in Anchors.SHELTERS:
   var p:LivestockWorldPortS5=b.ports["nest" if sp=="hen" else "nest-"+sp]
   w.player.global_position=p.global_position+Vector3(0,-.61,1.35);w.player.velocity=Vector3.ZERO
   await w.aim_a30(p.global_position);await ticks(8)
   if not check(w.player.hit_interactable()==p and w.player.focused_interactable==p,"nest-ray","actual E target "+sp):return false
   var n:int=p.interaction_calls
   await key(KEY_E)
   if not check(p.interaction_calls==n+1 and not p.last_result.ok and str(p.last_result.reason).contains("arrival") and eq(prior,g.state()),"nest-E","guard/ledger "+sp):return false
  return true
 func empty_shop(w:Node)->bool:
  var s=w.farm_shop
  var g:SimGoodsLedgerS4=w.shared_runtime.director.goods
  var prior:Dictionary=g.state()
  await key(KEY_F4)
  if not check(s.modal.visible,"shop","F4 failed"):return false
  for mode in ["sell","storage"]:
   if s.mode!=mode:
    if not await click(s.buttons[mode]):return false
   for i in range(s.public_zones.size()):
    if s.from_zone()==Schema.OUTPUT_ZONE:break
    if not await click(s.source_btn):return false
   if not check(s.from_zone()==Schema.OUTPUT_ZONE and s.item_buttons.is_empty() and s.buttons.commit.disabled,"shop","phantom holding product "+mode):return false
   for item in ["egg","duck-egg","goose-egg","turkey-egg","milk-raw"]:
    if not check(s.available(item)==0 and not s.quote(item,1).ok,"shop","empty holding quote "+item):return false
  if not await click(s.buttons.buy):return false
  for item in ["duck-egg","goose-egg","turkey-egg","milk-raw"]:
   if not check(not s.item_buttons.has(item) and not s.quote(item,1).ok,"shop","phantom merchant quote "+item):return false
  if not await click(s.buttons.close):return false
  return check(not s.modal.visible and w.player.input_available() and eq(prior,g.state()),"shop","ledger mutation or close")
 func run()->void:
  out=OS.get_environment("ELY_S24_COMBINED_OUT")
  if not check(DisplayServer.get_name()=="headless" and "--a130-livestock-s24-combined-product-headless" in OS.get_cmdline_user_args() and not out.is_empty(),"startup","explicit headless/output required"):return
  if not check(DirAccess.make_dir_recursive_absolute(out)==OK and not FileAccess.file_exists(SAVE) and ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a130_fish_s18_candidate.tscn","startup","fresh save/default menu"):return
  GameState.render_quality=0;GameState.adaptive_resolution=false;GameState.resume_requested=false
  checkpoint("menu-start");get_tree().change_scene_to_file(MENU)
  var m:=await wait_scene(MENU)
  if not is_instance_valid(m):return
  if not check(m.continue_game.disabled,"menu","new expected"):return
  if not await click(m.new_game):return
  checkpoint("world-new-start")
  var w:=await wait_scene(WORLD)
  if not is_instance_valid(w):return
  var before:Dictionary=contracts(w)
  if before.is_empty():return
  var goods:Dictionary=w.shared_runtime.director.goods.state()
  checkpoint("world-new-ready")
  if not await denied_ports(w):return
  checkpoint("four-native-nest-E-denials")
  if not await empty_shop(w):return
  if not check(eq(goods,w.shared_runtime.director.goods.state()),"new","ledger transition"):return
  checkpoint("actual-shop-zero-products")
  var pos:Vector3=w.player.global_position
  await key(KEY_ESCAPE)
  if not check(w.pause_ui.visible,"save","actual pause"):return
  if not await click(find_button(w.pause_ui,"Save & Main Menu")):return
  m=await wait_scene(MENU)
  if not is_instance_valid(m):return
  var saved:Dictionary=GameState.read_json(SAVE)
  if not check(not m.continue_game.disabled and int(saved.get("version",0))==2 and int(saved.get("farm_runtime_s4",{}).get("version",0))==5 and int(saved.get("inventory",{}).get("version",0))==2 and eq(saved.farm_runtime_s4.director.goods,goods),"save","schema/ledger mutated"):return
  checkpoint("actual-save-menu")
  if not await click(m.continue_game):return
  checkpoint("world-continue-start")
  w=await wait_scene(WORLD)
  if not is_instance_valid(w):return
  var after:Dictionary=contracts(w)
  if after.is_empty():return
  if not check(GameState.resume_requested and w.player.global_position.distance_to(pos)<.25 and eq(before,after) and eq(goods,w.shared_runtime.director.goods.state()),"continue","exact anchor/ledger/position mismatch"):return
  if not await denied_ports(w):return
  if not await empty_shop(w):return
  if not check(eq(goods,w.shared_runtime.director.goods.state()),"continue","ledger changed"):return
  checkpoint("world-continue-ready")
  var r:Dictionary={"actual_full_estate":true,"actual_combined_fish_product":true,"fish_shared_ledger_clock_ready":true,"headless":true,"actual_menu_new_save_continue":true,"native_nest_E_denials":8,"prearrival_no_output":true,"zero_ledger_transitions":true,"actual_shop_empty_holding":true,"save_schema5":true,"year2_arrival_released":false,"native_visual_claimed":false,"physical_android_claimed":false,"source_before":before,"source_after":after,"checkpoints":events}
  var f:=FileAccess.open(out+"/proof.json",FileAccess.WRITE)
  if not check(f!=null,"output","no proof file"):return
  f.store_string(JSON.stringify(r,"  ")+"\n");f.close()
  print("S24_ACTUAL_COMBINED_PRODUCT_PREARRIVAL_NEW_SAVE_CONTINUE_PASS")
  get_tree().quit(0)
