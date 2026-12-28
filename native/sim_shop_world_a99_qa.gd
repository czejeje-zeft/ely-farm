extends Node
func _ready()->void:
 var r:=Runner.new();r.name="A99ShopWorldRunner";get_tree().root.add_child.call_deferred(r)
class Runner extends Node:
 const MENU="res://menu_simulation_director_a99.tscn"
 const WORLD="res://estate_simulation_director_a99.tscn"
 func _ready()->void:call_deferred("run")
 func frames(n:int)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int)->void:
  for i in range(n):await get_tree().physics_frame
 func wait_scene(path:String,ready_world:bool=false)->Node:
  for i in range(12000):
   var current:=get_tree().current_scene
   if is_instance_valid(current) and current.scene_file_path==path:
    if not ready_world or (is_instance_valid(current.get("farm_shop")) and is_instance_valid(current.farm_shop.modal)):await frames(8);return current
   await get_tree().process_frame
  assert(false,"A99 candidate scene not ready");return null
 func click(b:Button)->void:
  assert(b and b.is_visible_in_tree() and not b.disabled,"Expected visible active actual button")
  var p:=b.get_global_rect().get_center();var vp:=get_viewport();var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;vp.push_input(m,true)
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;vp.push_input(e,true);await frames(2)
  e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;vp.push_input(e,true);await frames(4)
 func key(k:int)->void:
  var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;Input.parse_input_event(e);await ticks(4)
  e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;Input.parse_input_event(e);await ticks(4);await frames(2)
 func find_button(node:Node,txt:String)->Button:
  for b in node.find_children("*","Button",true,false):
   if b.text==txt and b.is_visible_in_tree():return b
  return null
 func snap(tag:String)->void:
  if DisplayServer.get_name()=="headless":return
  for i in range(4):await RenderingServer.frame_post_draw
  var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/shop-s4/actual-a99");DirAccess.make_dir_recursive_absolute(out);assert(get_viewport().get_texture().get_image().save_png(out.path_join(tag+".png"))==OK)
 func run()->void:
  assert("--a99-simulation-qa" in OS.get_cmdline_user_args())
  GameState.resume_requested=false;GameState.write_json("user://elyfarm-a99-qa-save.json",{});GameState.write_json("user://elyfarm-a99-qa-controls.json",{});GameState.write_json("user://elyfarm-a99-qa-settings.json",{})
  get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU);await click(menu.new_game)
  var w=await wait_scene(WORLD,true);var shop=w.farm_shop;var g=w.shared_runtime.director.goods;var c=w.simulation_climate
  assert(w.simulation_fault.is_empty() and shop.goods==g and w.shared_runtime.kitchen.ledger==g and w.shared_runtime.kitchen.clock==c.clock)
  var initial:int=g.cash_idr;var eggs:int=g.stock("shop","egg")
  await key(KEY_F4);assert(shop.modal.visible and not w.player.control_enabled and not w.calendar_hud.modal.visible)
  assert(shop.mode=="buy")
  for i in range(6):
   if shop.to_zone()=="kitchen-dry":break
   await click(shop.dest_btn)
  assert(shop.to_zone()=="kitchen-dry" and shop.item_buttons.has("egg"))
  shop.scroll.ensure_control_visible(shop.item_buttons.egg);await frames(4);await click(shop.item_buttons.egg)
  assert(shop.selected=="egg")
  assert(shop.qty==1 and shop.quote("egg",1).ok)
  await click(shop.buttons.plus);assert(shop.qty==2);await click(shop.buttons.minus);assert(shop.qty==1)
  await snap("01-shop-buy-egg")
  await click(shop.buttons.commit);assert(g.cash_idr==initial-2500 and g.stock("shop","egg")==eggs-1 and g.stock("kitchen-dry","egg")==1)
  await click(shop.buttons.sell);assert(shop.mode=="sell" and shop.from_zone()=="farm" and shop.item_buttons.is_empty())
  await click(shop.buttons.storage);assert(shop.mode=="storage" and not shop.allow_storage_transfer and not shop.action_group.visible)
  await snap("02-shop-storage")
  await key(KEY_F3);assert(shop.modal.visible and not w.calendar_hud.modal.visible)
  await key(KEY_ESCAPE);assert(not shop.modal.visible and w.player.control_enabled and not w.pause_ui.visible)
  await key(KEY_F3);assert(w.calendar_hud.modal.visible);await key(KEY_F4);assert(not shop.modal.visible and w.calendar_hud.modal.visible);await key(KEY_ESCAPE)
  await key(KEY_ESCAPE);assert(w.pause_ui.visible)
  await click(shop.pause_entry);assert(shop.modal.visible and shop.mode=="storage" and not w.pause_ui.visible)
  await click(shop.buttons.close);assert(w.pause_ui.visible and not shop.modal.visible)
  var frozen:int=c.clock.game_ms;await frames(30);assert(c.clock.game_ms==frozen)
  assert(w.simulation_fault.is_empty() and w.shared_runtime.director.last_game_ms==frozen)
  var save:=find_button(w.pause_ui,"Save & Main Menu");assert(save);await click(save)
  menu=await wait_scene(MENU);assert(not menu.continue_game.disabled)
  var saved:Dictionary=GameState.read_json("user://elyfarm-a99-qa-save.json");assert(saved.farm_runtime_s4.shared_game_ms==frozen)
  await click(menu.continue_game);w=await wait_scene(WORLD,true);g=w.shared_runtime.director.goods;shop=w.farm_shop
  assert(w.simulation_fault.is_empty() and g.cash_idr==initial-2500 and g.stock("kitchen-dry","egg")==1 and g.stock("shop","egg")==eggs-1 and shop.goods==g)
  await key(KEY_F4);assert(shop.modal.visible);await snap("03-continued-shop");await key(KEY_ESCAPE)
  print("A99_ACTUAL_SHOP_WORLD_PASS ",{"actual_input":true,"finite_stock":true,"cash_idr":g.cash_idr,"remote_storage_read_only":true,"calendar_arbitration":true,"pause_entry_return":true,"save_continue":true,"same_clock_goods":true})
  get_tree().quit()
