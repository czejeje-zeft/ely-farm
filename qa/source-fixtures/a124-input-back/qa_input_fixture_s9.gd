extends Node3D
## Real source player, routers, HUD and shortcut code, synthetic app lifecycle
## and touch events. Minimal modal-owner stubs are not actual estate panels.
const Back=preload("res://android_back_router_s10.gd")
const Actor=preload("res://estate_player_a77.gd")
const Hud=preload("res://immersive_hud_a95r2.gd")
const Router=preload("res://mobile_touch_router_a89.gd")
const RouterBase=preload("res://mobile_touch_router_a84.gd")
const Shortcuts=preload("res://estate_shortcuts_a89.gd")
class ModalOwner extends Node:
 var modal:Control
 var active_station:String=""
 var root:CanvasLayer
 var kitchen_open:bool=false
 var actor:EstatePlayer
 var closes:=0
 func close_panel()->void:modal.hide();actor.set_control(true);closes+=1
 func modal_active()->bool:return kitchen_open
class MobileOwner extends Node:
 var safe_edges:Dictionary={"left":16.,"right":24.,"top":12.,"bottom":16.}
 var new_joystick:Control
class MountedOwner extends Node:
 var mounted:bool=false
 func has_driver()->bool:return mounted
var player:Actor
var overlay_root:Control
var pause_ui:Control
var map_ui:Control
var inventory_label:Label
var pov_button:Button
var interaction_button:Button
var run_button:Button
var candidate_inventory:EstateInventory
var mobile84:MobileOwner
var router84:Router
var shortcuts89:Shortcuts
var farm_shop:ModalOwner
var kitchen_ui:ModalOwner
var needs_ui:ModalOwner
var calendar_hud:ModalOwner
var life_hud:ModalOwner
var store_ui8:ModalOwner
var tractor:MountedOwner
var hud:Hud
var back:Back
var simulation_fault:String=""
var pause_count:=0
var map_count:=0
var source_calls:Dictionary={}
var world_buttons:Array[Button]=[]
func toggle_pause()->void:
 pause_count+=1;map_ui.hide();pause_ui.visible=not pause_ui.visible;player.set_control(not pause_ui.visible and not tractor.mounted)
func toggle_map()->void:
 map_count+=1;pause_ui.hide();map_ui.visible=not map_ui.visible;player.set_control(not map_ui.visible and not tractor.mounted)
func use_mobile_hud()->bool:return true
func active_car()->Node:return null
func active_bike()->Node:return null
func ticks(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func frames(n:int)->void:
 for i in range(n):await get_tree().process_frame
func make_button(parent:Node,label:String)->Button:
 var b:=Button.new();b.text=label;b.name=label;parent.add_child(b);world_buttons.append(b);source_calls[label]=0
 b.pressed.connect(func():source_calls[label]+=1)
 return b
func make_control(parent:Node)->Control:
 var c:=Control.new();c.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(c);c.hide();return c
func owner()->ModalOwner:
 var m:=ModalOwner.new();m.actor=player;add_child(m);m.modal=make_control(overlay_root);return m
func setup()->void:
 player=Actor.new();player.position=Vector3(0.,.04,0.);add_child(player)
 var floor_body:=StaticBody3D.new();floor_body.collision_layer=1;floor_body.position=Vector3(0,-.1,0);add_child(floor_body)
 var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(20,.2,20);shape.shape=box;floor_body.add_child(shape)
 candidate_inventory=EstateInventory.new();assert(candidate_inventory.register_item("static-test-spade","rusted_spade_01",Vector3.ZERO));assert(candidate_inventory.pickup("static-test-spade",Vector3.ZERO));player.inventory=candidate_inventory
 if not InputMap.has_action("equip_toggle"):InputMap.add_action("equip_toggle")
 if not InputMap.has_action("equip_next"):InputMap.add_action("equip_next")
 if not InputMap.has_action("drop_equipped"):InputMap.add_action("drop_equipped")
 overlay_root=Control.new();overlay_root.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(overlay_root);overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var margin:=MarginContainer.new();overlay_root.add_child(margin);var row:=VBoxContainer.new();margin.add_child(row)
 inventory_label=Label.new();row.add_child(inventory_label)
 make_button(row,"Map");pov_button=make_button(row,"View");make_button(row,"Pause");interaction_button=make_button(row,"Interact");make_button(row,"Equip");make_button(row,"Next");make_button(row,"Drop");make_button(row,"Jump");run_button=make_button(row,"Run");var bag:=make_button(row,"Bag")
 pause_ui=make_control(overlay_root);map_ui=make_control(overlay_root)
 mobile84=MobileOwner.new();add_child(mobile84);mobile84.new_joystick=make_control(overlay_root)
 shortcuts89=Shortcuts.new();add_child(shortcuts89);shortcuts89.estate=self;shortcuts89.actor=player;shortcuts89.inventory=candidate_inventory;shortcuts89.bag_button=bag;shortcuts89.menu_panel=make_control(overlay_root)
 # Only the actual shortcut _input modal block is exercised, not vehicle UI.
 shortcuts89.set_process(false)
 for action in shortcuts89.profile.keys:
  if not InputMap.has_action(action):InputMap.add_action(action)
 farm_shop=owner();kitchen_ui=owner();needs_ui=owner();calendar_hud=owner();life_hud=owner();store_ui8=owner();store_ui8.root=CanvasLayer.new();add_child(store_ui8.root);store_ui8.root.hide()
 tractor=MountedOwner.new();add_child(tractor)
 router84=Router.new();add_child(router84);router84.configure(player,world_buttons,true);router84.set_world(self)
 hud=Hud.new();add_child(hud);hud.install(self)
 back=Back.new();add_child(back);assert(back.install(self) and back.activate())
func touch(index:int,pos:Vector2,pressed:bool)->InputEventScreenTouch:
 var e:=InputEventScreenTouch.new();e.index=index;e.position=pos;e.pressed=pressed;return e
func press_router(index:int,key:String)->void:
 var pos:Vector2=hud.icons[key].get_global_rect().get_center()
 get_viewport().push_input(touch(index,pos,true),true)
func release_router(index:int,key:String)->void:
 var pos:Vector2=hud.icons[key].get_global_rect().get_center()
 get_viewport().push_input(touch(index,pos,false),true)
func app_event(what:int)->void:
 player.notification(what);router84.notification(what);back.notification(what)
func set_modal(id:String,shown:bool)->void:
 match id:
  "shop":farm_shop.modal.visible=shown
  "kitchen":kitchen_ui.kitchen_open=shown
  "needs":needs_ui.active_station="shower" if shown else ""
  "calendar":calendar_hud.modal.visible=shown
  "life":life_hud.modal.visible=shown
  "bag":shortcuts89.menu_panel.visible=shown
  "map":map_ui.visible=shown
  "pause":pause_ui.visible=shown
  "store":store_ui8.root.visible=shown
func _ready()->void:call_deferred("run")
func run()->void:
 get_window().size=Vector2i(1280,576);setup();await ticks(10);await frames(3);assert(get_viewport().get_visible_rect().size==Vector2(1280,576))
 assert(player.is_on_floor() and player.input_available() and hud.root.visible)
 # Real actor input handlers receive touch IDs and movement drag.
 player._unhandled_input(touch(1,Vector2(60,480),true));player._unhandled_input(touch(2,Vector2(1100,420),true))
 var drag:=InputEventScreenDrag.new();drag.index=1;drag.position=Vector2(115,420);drag.relative=Vector2(55,-60);player._unhandled_input(drag)
 assert(player.touch_move_id==1 and player.touch_look_id==2 and player.touch_move.length()>.1)
 player.queue_interact();player.queue_inventory_action("equip_toggle");player.queue_touch_jump()
 assert(player.pending_interact and player.pending_inventory_action=="equip_toggle" and player.touch_jump_requested)
 # Same-frame modal close/reopen must not replay previously queued actions.
 player.set_control(false);player.set_control(true);assert(player.touch_move_id==-1 and player.touch_look_id==-1 and player.touch_move==Vector2.ZERO and not player.pending_interact and player.pending_inventory_action=="" and not player.touch_jump_requested)
 var pos:=player.global_position;await ticks(4);assert(candidate_inventory.equipped=="" and player.global_position.distance_to(pos)<.02)
 # Synthetic key edge held during same-frame transition must not equip after close.
 Input.action_press("equip_toggle");player.set_control(false);player.set_control(true);await ticks(3);assert(candidate_inventory.equipped=="")
 # A89 actual claimed touch invalidated by same-frame input epoch change.
 press_router(11,"map");assert(router84.claims.has(11));player.set_control(false);player.set_control(true);release_router(11,"map");await frames(2);assert(source_calls.Map==0 and router84.claims.is_empty())
 press_router(12,"map");assert(router84.claims.has(12));release_router(12,"map");await frames(2);assert(source_calls.Map==1)
 # A84 base router separately exercises same actual claim epoch without A89.
 router84.router_enabled=false
 var base_router:=RouterBase.new();add_child(base_router);var only:Array[Button]=[hud.icons.map];base_router.configure(player,only,true)
 press_router(31,"map");assert(base_router.claims.has(31));player.set_control(false);player.set_control(true);release_router(31,"map");await frames(2);assert(source_calls.Map==1 and base_router.claims.is_empty())
 press_router(32,"map");assert(base_router.claims.has(32));player.notification(NOTIFICATION_APPLICATION_FOCUS_OUT);base_router.notification(NOTIFICATION_APPLICATION_FOCUS_OUT);player.notification(NOTIFICATION_APPLICATION_FOCUS_IN);release_router(32,"map");await frames(2);assert(source_calls.Map==1 and base_router.claims.is_empty())
 remove_child(base_router);base_router.free();router84.router_enabled=true
 # Focus-out then OS paused, then focus-in before resumed. Neither alone enables.
 player._unhandled_input(touch(1,Vector2(60,480),true));player.queue_inventory_action("equip_toggle");player.queue_touch_jump();press_router(13,"map");assert(router84.claims.has(13));app_event(NOTIFICATION_APPLICATION_FOCUS_OUT);app_event(NOTIFICATION_APPLICATION_PAUSED)
 assert(player.control_enabled and not player.application_input_available() and not player.input_available() and player.touch_move_id==-1 and player.pending_inventory_action=="" and not player.touch_jump_requested and router84.claims.is_empty())
 app_event(NOTIFICATION_APPLICATION_FOCUS_IN);assert(not player.application_input_available());player.queue_inventory_action("equip_toggle");player.queue_touch_jump();press_router(14,"map");assert(player.pending_inventory_action=="" and not player.touch_jump_requested and router84.claims.is_empty())
 app_event(NOTIFICATION_APPLICATION_RESUMED);assert(player.application_input_available() and player.control_enabled)
 release_router(13,"map");release_router(14,"map");await ticks(3);assert(source_calls.Map==1 and candidate_inventory.equipped=="")
 # Reverse order: resumed without focus must remain suspended, preserving mount.
 player.set_control(false);tractor.mounted=true;await frames(3);assert(router84.playable() and hud.root.visible)
 app_event(NOTIFICATION_APPLICATION_PAUSED);app_event(NOTIFICATION_APPLICATION_FOCUS_OUT);app_event(NOTIFICATION_APPLICATION_RESUMED)
 assert(not router84.playable() and not player.application_input_available() and not player.control_enabled and tractor.mounted)
 app_event(NOTIFICATION_APPLICATION_FOCUS_IN);await frames(3);assert(router84.playable() and not player.control_enabled and tractor.mounted and hud.root.visible)
 tractor.mounted=false;player.set_control(true);await frames(3)
 # Nine actual owner paths block late HUD reshow and direct source callbacks.
 var modals:Array=[]
 for id in ["shop","kitchen","needs","calendar","life","bag","map","pause","store"]:
  set_modal(id,true);await frames(3);assert(not hud.root.visible and not router84.playable())
  var old:int=source_calls.Map;hud.source_action("map");hud.icons.map.pressed.emit();assert(source_calls.Map==old)
  hud.toggle_tools();assert(not hud.expanded)
  if id in ["shop","kitchen","needs","calendar","life","store"]:
   var event:=InputEventKey.new();event.physical_keycode=KEY_TAB;event.pressed=true;shortcuts89._input(event);assert(shortcuts89.routed.bag==0)
  set_modal(id,false);await frames(3);assert(hud.root.visible)
  modals.append(id)
 # Context label text is never truncated; hitbox/paint constrained in safe area.
 hud.current_prompt="Tool store: issue or return purchased equipment and inspect available storage"
 await frames(3);assert(hud.context_prompt.visible and hud.context_prompt.text==hud.current_prompt and not hud.context_prompt.clip_text)
 var sizes:Array=[]
 for sz in [Vector2i(1280,576),Vector2i(960,540),Vector2i(720,360)]:
  get_window().size=sz;await frames(5);hud.layout();await frames(3)
  var ctx:Rect2=hud.context_prompt.get_global_rect();var safe:=Rect2(Vector2(mobile84.safe_edges.left,mobile84.safe_edges.top),get_viewport().get_visible_rect().size-Vector2(mobile84.safe_edges.left+mobile84.safe_edges.right,mobile84.safe_edges.top+mobile84.safe_edges.bottom))
  assert(safe.encloses(ctx) and hud.context_prompt.get_visible_line_count()==hud.context_prompt.get_line_count() and hud.context_prompt.text==hud.current_prompt)
  var painted:float=0.
  for r in hud.painted_regions():painted+=r.get_area();assert(safe.encloses(r))
  var fraction:=painted/safe.get_area()
  assert(hud.icons.map.size==Vector2(64,64) and hud.ICON==40 and fraction<(.10 if sz.x==1280 else .18))
  hud.toggle_tools();await frames(3);assert(hud.expanded and not hud.context_prompt.visible and safe.encloses(hud.tool_panel.get_global_rect()))
  for key in ["map","view","pause","tools","jump","run"]:
   assert(not hud.tool_panel.get_global_rect().intersects(hud.icons[key].get_global_rect()),"Tool panel overlap "+key+" "+str(sz))
  hud.close_tools();await frames(3)
  sizes.append({"viewport":[sz.x,sz.y],"fraction":fraction,"context_visible_lines":hud.context_prompt.get_visible_line_count(),"context_total_lines":hud.context_prompt.get_line_count(),"all_safe":true,"expanded_no_action_overlap":true})
 get_window().size=Vector2i(1280,576);await frames(4)
 # Combined real S9/S10 seam: a held touch and queued inventory action
 # cannot survive actual OS Back close/reopen. Root notification reaches
 # the central owner; no synthetic Escape or duplicate owner transition.
 var old_map_calls:int=source_calls.Map;var prior_epoch:int=player.input_epoch
 press_router(51,"map");assert(router84.claims.has(51));player.queue_inventory_action("equip_toggle");player.queue_touch_jump()
 get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(3)
 assert(back.last_route=="pause-open" and pause_ui.visible and not hud.root.visible and not player.control_enabled and player.input_epoch>prior_epoch and router84.claims.is_empty() and player.pending_inventory_action=="" and not player.touch_jump_requested)
 get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(3)
 assert(back.last_route=="pause-resume" and not pause_ui.visible and hud.root.visible and player.input_available())
 release_router(51,"map");await ticks(3);assert(source_calls.Map==old_map_calls and candidate_inventory.equipped=="")
 # Actual immersive HUD remains hidden until the single modal owner closes.
 farm_shop.modal.show();player.set_control(false);await frames(3);assert(not hud.root.visible)
 get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(3)
 assert(back.last_route=="shop" and farm_shop.closes==1 and not farm_shop.modal.visible and hud.root.visible and player.input_available())
 # Back queued just before focus loss is consumed, not replayed on resume.
 var before_pause:int=pause_count;get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);app_event(NOTIFICATION_APPLICATION_FOCUS_OUT);app_event(NOTIFICATION_APPLICATION_PAUSED);await frames(3)
 app_event(NOTIFICATION_APPLICATION_FOCUS_IN);assert(not player.input_available());get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(3);assert(pause_count==before_pause and not pause_ui.visible)
 app_event(NOTIFICATION_APPLICATION_RESUMED);await frames(3);assert(player.input_available() and hud.root.visible and pause_count==before_pause)
 get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(3);assert(pause_ui.visible and back.last_route=="pause-open")
 get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST);await frames(3);assert(not pause_ui.visible and player.input_available())
 # Fresh intentional action works after all modal/background handling.
 player.set_control(false);player.set_control(true);player.queue_inventory_action("equip_toggle");await ticks(2);assert(candidate_inventory.equipped=="static-test-spade")
 player.set_control(false);player.set_control(true);player.queue_touch_jump();await ticks(4);assert(not player.is_on_floor() and player.velocity.y>0.)
 var proof={"scope":"actual Godot player/A77, A89 router, HUD and shortcut sources in tiny fixture, synthetic touch/lifecycle, modal owner stubs, no estate or Android proof","both_focus_pause_orderings":true,"mounted_control_preserved":true,"stale_inventory_interaction_jump_cleared":true,"same_frame_raw_keyboard_edge_cleared":true,"fresh_ui_equip_and_deferred_jump_after_transition":true,"same_frame_epoch_cancels_actual_touch_claim":true,"fresh_touch_and_keyboard_equivalent_action":true,"blocked_modal_owner_paths":modals,"full_context":hud.context_prompt.text,"context_visible_lines":hud.context_prompt.get_visible_line_count(),"context_total_lines":hud.context_prompt.get_line_count(),"aspect_receipts":sizes,"a84_and_a89_actual_router_claim_tests":true,"combined_back_epoch_and_queue_cleared":true,"combined_shop_close_resumes_hud":true,"combined_back_focus_deferred_no_replay":true,"hitbox_px":64,"paint_icon_px":40,"physical_android":false,"world_clock_or_vehicle_pause_claimed":false}
 remove_child(back);back.free();assert(get_tree().get_nodes_in_group("ely_android_back_router_s10").is_empty());proof["no_back_router_orphans"]=true
 var f:=FileAccess.open("res://combined-input-proof.json",FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();print("A122_S9_S10_ACTUAL_COMBINED_INPUT_BACK_PASS");get_tree().quit(0)
