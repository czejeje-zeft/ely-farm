extends Node3D
const Back=preload("res://android_back_router_s10.gd")
const Actor=preload("res://estate_player_a77.gd")
const Shop=preload("res://sim_goods_shop_hud_s4r2.gd")
const Calendar=preload("res://sim_calendar_hud_s0.gd")
const Life=preload("res://sim_life_status_hud_s5.gd")
const Needs=preload("res://player_needs_state.gd")
const Clock=preload("res://sim_world_clock_s0.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Shortcuts=preload("res://estate_shortcuts_a89.gd")
const TouchRouter=preload("res://mobile_touch_router_a84.gd")
class ClimateFixture extends RefCounted:
 var clock:=Clock.new()
 func sample()->Dictionary:return {}
class MotionFixture extends RefCounted:
 var moving:=false
 var seated_value:=false
 func busy()->bool:return moving or seated_value
 func seated()->bool:return seated_value
class NeedsOwnerFixture extends Node:
 # API-compatible occupancy owner double, not actual R5 physical motion.
 var active_station:="";var pull_active:=false;var action_running:=false
 var motion:=MotionFixture.new();var feedback:=Label.new();var claims:Dictionary={}
 var closes:int=0;var stand_requests:int=0;var actor:EstatePlayer
 func action_active()->bool:return action_running
 func close_station()->void:
  if action_active():return
  if motion.busy():
   if motion.seated():stand_requests+=1;motion.seated_value=false;motion.moving=true
   return
  closes+=1;active_station="";actor.set_control(true)
 func finish_stand()->void:motion.moving=false;active_station="";actor.set_control(true)
class KitchenOwnerFixture extends Node:
 # Real native OptionButton/PopupMenu, synthetic station/job owner.
 var active_station:="";var source_option:OptionButton;var item_option:OptionButton;var destination_option:OptionButton
 var touch_claims:Dictionary={};var closes:int=0;var jobs:=1;var actor:EstatePlayer
 func modal_active()->bool:return not active_station.is_empty()
 func popup_active()->bool:return source_option.get_popup().visible
 func close_station()->void:closes+=1;active_station="";actor.set_control(true)
class ToolsFixture extends Node:
 var expanded:=false;var closes:=0
 func close_tools()->void:expanded=false;closes+=1
class TractorFixture extends Node:
 var mounted:=false
 func has_driver()->bool:return mounted
class StoreFixture extends Node:
 var root:CanvasLayer
 var actor:EstatePlayer
 var closes:=0
 func close()->void:closes+=1;root.hide();actor.set_control(true)
var player:Actor
var overlay_root:Control
var pause_ui:Control
var map_ui:Control
var shortcuts89:Shortcuts
var farm_shop:Shop
var calendar_hud:Calendar
var life_hud:Life
var needs_ui:NeedsOwnerFixture
var kitchen_ui:KitchenOwnerFixture
var immersive_r2:ToolsFixture
var store_ui8:StoreFixture
var router84:TouchRouter
var tractor:TractorFixture
var mobile84:Node
var simulation_fault:String=""
var back:Back
var pause_toggles:int=0
var map_toggles:int=0
var merchant_button:Button
var bag_button:Button
var needs_model:=Needs.new()
var goods:=Ledger.new()
var climate:=ClimateFixture.new()
func use_mobile_hud()->bool:return false
func active_car()->Node:return null
func active_bike()->Node:return null
func toggle_pause()->void:
 pause_toggles+=1;map_ui.hide();pause_ui.visible=not pause_ui.visible;player.set_control(not pause_ui.visible and not tractor.mounted)
func toggle_map()->void:
 map_toggles+=1;pause_ui.hide();map_ui.visible=not map_ui.visible;player.set_control(not map_ui.visible and not tractor.mounted)
func frames(n:int=4)->void:
 for i in range(n):await get_tree().process_frame
func setup()->void:
 get_window().size=Vector2i(1280,576)
 player=Actor.new();add_child(player);player.set_physics_process(false)
 player.inventory=EstateInventory.new();assert(player.inventory.register_item("static","rusted_spade_01",Vector3.ZERO) and player.inventory.pickup("static",Vector3.ZERO))
 overlay_root=Control.new();overlay_root.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(overlay_root);overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 pause_ui=Control.new();overlay_root.add_child(pause_ui);pause_ui.hide();map_ui=Control.new();overlay_root.add_child(map_ui);map_ui.hide()
 tractor=TractorFixture.new();add_child(tractor)
 router84=TouchRouter.new();add_child(router84);router84.configure(player,[],true)
 shortcuts89=Shortcuts.new();add_child(shortcuts89);shortcuts89.estate=self;shortcuts89.actor=player;shortcuts89.inventory=player.inventory;shortcuts89.make_modal();shortcuts89.set_process(false)
 for action in shortcuts89.profile.keys:
  if not InputMap.has_action(action):InputMap.add_action(action)
 bag_button=Button.new();bag_button.text="Bag";overlay_root.add_child(bag_button);bag_button.pressed.connect(shortcuts89.open_inventory)
 var safe:=func():return {"left":12.,"right":12.,"top":12.,"bottom":12.}
 var can_open:=func():return player.control_enabled
 var open_modal:=func():player.set_control(false)
 var close_modal:=func():player.set_control(true)
 assert(goods.setup(Catalog.catalog(),Catalog.zones(),Catalog.INITIAL_CASH) and Catalog.bootstrap_new_game(goods,0))
 farm_shop=Shop.new();add_child(farm_shop)
 var zones:Array[String]=["tool-store"];assert(farm_shop.install(overlay_root,goods,"shop",zones,false,safe,can_open,open_modal,close_modal))
 merchant_button=Button.new();merchant_button.text="Shop";overlay_root.add_child(merchant_button);merchant_button.pressed.connect(func():farm_shop.open_panel())
 calendar_hud=Calendar.new();add_child(calendar_hud);calendar_hud.install(overlay_root,climate,false,safe,can_open,open_modal,close_modal,func():return false)
 life_hud=Life.new();add_child(life_hud);assert(needs_model.reset_at(0.) and life_hud.install(overlay_root,needs_model,false,safe,can_open,open_modal,close_modal,func():return false))
 needs_ui=NeedsOwnerFixture.new();needs_ui.actor=player;add_child(needs_ui);needs_ui.add_child(needs_ui.feedback)
 kitchen_ui=KitchenOwnerFixture.new();kitchen_ui.actor=player;add_child(kitchen_ui);kitchen_ui.source_option=OptionButton.new();kitchen_ui.source_option.add_item("Actual popup choice");overlay_root.add_child(kitchen_ui.source_option);kitchen_ui.source_option.hide()
 immersive_r2=ToolsFixture.new();add_child(immersive_r2)
 store_ui8=StoreFixture.new();store_ui8.actor=player;add_child(store_ui8);store_ui8.root=CanvasLayer.new();add_child(store_ui8.root);store_ui8.root.hide()
 back=Back.new();add_child(back);assert(back.install(self))
func notify_back()->void:
 get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
func go(expected:String)->void:
 notify_back();await frames(3);assert(back.last_route==expected,"Back expected "+expected+" got "+back.last_route)
func _ready()->void:call_deferred("run")
func run()->void:
 assert(ProjectSettings.get_setting("application/config/quit_on_go_back")==false)
 setup();await frames(5);await go("unavailable");assert(pause_toggles==0 and player.control_enabled);assert(back.activate())
 # Duplicate install refused, unique live router.
 var duplicate_router:=Back.new();add_child(duplicate_router);assert(not duplicate_router.install(self));remove_child(duplicate_router);duplicate_router.free()
 assert(get_tree().get_nodes_in_group("ely_android_back_router_s10").size()==1)
 var initial_goods:=goods.state();var initial_needs:=needs_model.snapshot();var initial_clock:=climate.clock.state()
 player.pending_inventory_action="equip_toggle";player.pending_interact=true;player.touch_move_id=4;player.touch_move=Vector2.ONE;player.touch_jump_requested=true
 notify_back();notify_back();await frames(3);assert(back.last_route=="pause-open" and pause_ui.visible and pause_toggles==1 and back.duplicates==1 and not player.control_enabled)
 assert(player.pending_inventory_action=="" and not player.pending_interact and player.touch_move_id==-1 and player.touch_move==Vector2.ZERO and not player.touch_jump_requested)
 await go("pause-resume");assert(not pause_ui.visible and player.control_enabled and pause_toggles==2)
 toggle_map();assert(map_ui.visible);await go("map");assert(not map_ui.visible and map_toggles==2 and player.control_enabled)
 # Actual original native shop/calendar/life button and close paths.
 merchant_button.pressed.emit();assert(farm_shop.modal.visible and not player.control_enabled);await go("shop");assert(not farm_shop.modal.visible and player.control_enabled)
 calendar_hud.clock_button.pressed.emit();assert(calendar_hud.modal.visible and not player.control_enabled);await go("calendar");assert(not calendar_hud.modal.visible and calendar_hud.close_count==1 and player.control_enabled)
 life_hud.cluster.pressed.emit();assert(life_hud.modal.visible and not player.control_enabled);await go("life");assert(not life_hud.modal.visible and life_hud.close_count==1 and player.control_enabled)
 # Actual shortcut menu auto-paused uses its real close_modal ownership.
 bag_button.pressed.emit();assert(shortcuts89.menu_panel.visible and pause_ui.visible and shortcuts89.auto_paused);var before:int=pause_toggles
 await go("bag-controls");assert(not shortcuts89.menu_panel.visible and not pause_ui.visible and pause_toggles==before+1 and player.control_enabled)
 toggle_pause();shortcuts89.open_controls();assert(shortcuts89.menu_panel.visible and not shortcuts89.auto_paused)
 shortcuts89.begin_capture("forward");await go("key-capture");assert(shortcuts89.capture_action=="" and shortcuts89.menu_panel.visible and pause_ui.visible)
 await go("bag-controls");assert(not shortcuts89.menu_panel.visible and pause_ui.visible and not player.control_enabled)
 await go("pause-resume");assert(player.control_enabled)
 # Active meal/sleep/shower never canceled or closed. Synthetic owners
 # mirror exact method contracts; no full R5 route asserted here.
 for station in ["main_table","main_bed","house_shower"]:
  needs_ui.active_station=station;needs_ui.action_running=true;player.set_control(false)
  var count:int=needs_ui.closes;await go("needs-active");assert(needs_ui.active_station==station and needs_ui.action_running and needs_ui.closes==count and not pause_ui.visible and not player.control_enabled)
  needs_ui.action_running=false
  await go("needs-close");assert(needs_ui.active_station=="" and needs_ui.closes==count+1 and player.control_enabled)
 needs_ui.active_station="main_table";needs_ui.pull_active=true;player.set_control(false);await go("needs-motion");assert(needs_ui.active_station=="main_table" and not player.control_enabled and not pause_ui.visible)
 needs_ui.pull_active=false;needs_ui.motion.seated_value=true
 await go("needs-close");assert(needs_ui.stand_requests==1 and needs_ui.motion.moving and needs_ui.active_station=="main_table" and not player.control_enabled)
 await go("needs-motion");assert(needs_ui.stand_requests==1 and not pause_ui.visible)
 needs_ui.finish_stand();assert(player.control_enabled and needs_ui.active_station=="")
 # Real popup hide must not close its owning kitchen in same notification.
 kitchen_ui.active_station="stove";player.set_control(false);kitchen_ui.source_option.show();kitchen_ui.source_option.get_popup().popup();await frames(2);assert(kitchen_ui.popup_active())
 await go("kitchen-popup");assert(not kitchen_ui.popup_active() and kitchen_ui.active_station=="stove" and kitchen_ui.closes==0 and kitchen_ui.jobs==1)
 kitchen_ui.source_option.get_popup().popup();await frames(2);assert(kitchen_ui.popup_active());notify_back();kitchen_ui.source_option.get_popup().hide();await frames(3)
 assert(back.last_route=="changed-before-dispatch" and kitchen_ui.active_station=="stove" and kitchen_ui.closes==0)
 await go("kitchen");assert(kitchen_ui.closes==1 and kitchen_ui.jobs==1 and player.control_enabled);kitchen_ui.source_option.hide()
 store_ui8.root.show();player.set_control(false);await go("tool-store");assert(not store_ui8.root.visible and player.control_enabled and store_ui8.closes==1)
 immersive_r2.expanded=true;await go("tools");assert(not immersive_r2.expanded and immersive_r2.closes==1 and not pause_ui.visible)
 # Mounted pause/resume delegated to normal owning world path.
 tractor.mounted=true;player.set_control(false);await go("pause-open");await go("pause-resume");assert(tractor.mounted and not player.control_enabled)
 tractor.mounted=false;player.set_control(true)
 # App pause/focus ordering refuses Back, then releases normally.
 back.notification(NOTIFICATION_APPLICATION_FOCUS_OUT);back.notification(NOTIFICATION_APPLICATION_PAUSED);back.notification(NOTIFICATION_APPLICATION_FOCUS_IN);before=pause_toggles;notify_back();await frames(3);assert(pause_toggles==before)
 back.notification(NOTIFICATION_APPLICATION_RESUMED);await go("pause-open");await go("pause-resume")
 assert(goods.state()==initial_goods and needs_model.snapshot()==initial_needs and climate.clock.state()==initial_clock)
 var proof={"scope":"Actual Godot OS notification propagation, real original Shop/Calendar/Life/shortcuts controls, actual native PopupMenu, baseline player transients; needs/kitchen job and mounted ownership fixture doubles; no physical Android/full estate","quit_on_go_back_false":true,"before_runtime_ready_no_action":true,"duplicate_notification_one_dispatch":true,"actual_shop_calendar_life_close":true,"actual_shortcut_auto_pause_and_capture":true,"active_needs_and_seating_transition_no_fallthrough":true,"popup_closed_without_station_or_job_change":true,"changed_popup_guard":true,"actual_baseline_pending_input_cleared":true,"mounted_control_preserved_in_fixture":true,"one_normal_pause_resume":true,"same_ledger_needs_clock":true,"dispatches":back.dispatched,"blocked":back.blocked,"duplicate_notifications":back.duplicates,"physical_android":false}
 remove_child(back);back.free();assert(get_tree().get_nodes_in_group("ely_android_back_router_s10").is_empty());notify_back();await frames(3);proof["no_back_router_orphans"]=true;proof["no_accidental_app_exit"]=true
 var f:=FileAccess.open("res://combined-back-owner-proof.json",FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();print("A122_S9_S10_ACTUAL_OWNER_BACK_PASS");get_tree().quit(0)
