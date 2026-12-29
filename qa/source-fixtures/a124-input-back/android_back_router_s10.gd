extends Node
class_name AndroidBackRouterS10
## One OS Back notification -> at most one existing UI owner operation.
## Never synthesizes Escape, directly cancels a needs/job, changes clock,
## dismounts vehicles, quits the application or re-enables player control.
var world:Node
var app_focused:=true
var app_paused:=false
var pending:=false
var active_runtime:=false
var queued:Dictionary={}
var dispatched:int=0
var duplicates:int=0
var blocked:int=0
var last_route:String=""
signal routed(kind:String)
static func member(owner:Object,key:String)->Variant:
 return owner.get(key) if is_instance_valid(owner) and key in owner else null
static func flag(owner:Object,key:String)->bool:
 return member(owner,key)==true
static func shown(owner:Object,key:String)->bool:
 var n:Variant=member(owner,key)
 return is_instance_valid(n) and (n is CanvasItem or n is CanvasLayer) and n.visible
func install(estate:Node)->bool:
 if not is_instance_valid(estate) or get_parent()!=estate or not is_inside_tree() or not get_tree().get_nodes_in_group("ely_android_back_router_s10").is_empty():return false
 if not estate.has_method("toggle_pause") or not estate.has_method("toggle_map"):return false
 world=estate;process_mode=Node.PROCESS_MODE_ALWAYS;add_to_group("ely_android_back_router_s10");return true
func activate()->bool:
 if not is_instance_valid(world) or not is_instance_valid(member(world,"player")) or not is_instance_valid(member(world,"pause_ui")) or not is_instance_valid(member(world,"map_ui")) or not is_instance_valid(member(world,"shortcuts89")):return false
 active_runtime=true;return true
func input_awake()->bool:
 if not app_focused or app_paused:return false
 var actor:Variant=member(world,"player")
 return not is_instance_valid(actor) or not actor.has_method("application_input_available") or bool(actor.call("application_input_available"))
func route(kind:String,owner:Object=null)->Dictionary:return {"kind":kind,"owner":owner}
func choose()->Dictionary:
 if not active_runtime or not is_instance_valid(world) or not input_awake():return route("unavailable")
 var actor:Variant=member(world,"player")
 if not is_instance_valid(actor) or (member(world,"simulation_fault") is String and not str(member(world,"simulation_fault")).is_empty()):return route("unavailable")
 # The optional future tool-store is a higher CanvasLayer than other modals.
 var store:Variant=member(world,"store_ui8")
 if shown(store,"root"):return route("tool-store",store)
 var needs:Variant=member(world,"needs_ui")
 var station:Variant=member(needs,"active_station")
 if station is String and not station.is_empty():
  if not needs.has_method("action_active") or bool(needs.call("action_active")):return route("needs-active",needs)
  var motion:Variant=member(needs,"motion")
  if flag(needs,"pull_active") or (is_instance_valid(motion) and motion.has_method("busy") and bool(motion.call("busy")) and (not motion.has_method("seated") or not bool(motion.call("seated")))):return route("needs-motion",needs)
  # R5 seated close requests the actual physical stand/reverse, not a hide.
  return route("needs-close",needs)
 var kitchen:Variant=member(world,"kitchen_ui")
 if is_instance_valid(kitchen) and kitchen.has_method("modal_active") and bool(kitchen.call("modal_active")):
  if kitchen.has_method("popup_active") and bool(kitchen.call("popup_active")):
   for key in ["source_option","item_option","destination_option"]:
    var opt:Variant=member(kitchen,key)
    if opt is OptionButton and opt.get_popup().visible:return route("kitchen-popup",opt.get_popup())
   return route("kitchen-popup-blocked",kitchen)
  return route("kitchen",kitchen)
 var shop:Variant=member(world,"farm_shop")
 if shown(shop,"modal"):
  if flag(shop,"busy"):return route("shop-busy",shop)
  return route("shop",shop)
 var life:Variant=member(world,"life_hud")
 if shown(life,"modal"):return route("life",life)
 var calendar:Variant=member(world,"calendar_hud")
 if shown(calendar,"modal"):return route("calendar",calendar)
 var shortcuts:Variant=member(world,"shortcuts89")
 if shown(shortcuts,"menu_panel"):
  var capture:Variant=member(shortcuts,"capture_action")
  if capture is String and not capture.is_empty():return route("key-capture",shortcuts)
  return route("bag-controls",shortcuts)
 if shown(world,"map_ui"):return route("map",world)
 if shown(world,"pause_ui"):return route("pause-resume",world)
 var immersive:Variant=member(world,"immersive_r2")
 if is_instance_valid(immersive) and flag(immersive,"expanded"):return route("tools",immersive)
 # Unexpected disabled non-mounted actor may be owned by a transition, do
 # not toggle pause then resume into an orphaned/incorrect control state.
 var tractor:Variant=member(world,"tractor")
 var mounted:bool=(is_instance_valid(tractor) and tractor.has_method("has_driver") and bool(tractor.call("has_driver"))) or (world.has_method("active_car") and world.call("active_car")!=null) or (world.has_method("active_bike") and world.call("active_bike")!=null)
 if not flag(actor,"control_enabled") and not mounted:return route("unavailable")
 return route("pause-open",world)
func _notification(what:int)->void:
 match what:
  NOTIFICATION_APPLICATION_FOCUS_OUT:app_focused=false
  NOTIFICATION_APPLICATION_FOCUS_IN:app_focused=true
  NOTIFICATION_APPLICATION_PAUSED:app_paused=true
  NOTIFICATION_APPLICATION_RESUMED:app_paused=false
  NOTIFICATION_WM_GO_BACK_REQUEST:
   if pending:duplicates+=1;return
   if not input_awake():blocked+=1;return
   pending=true;queued=choose();call_deferred("dispatch_queued")
func clear_transient()->void:
 var actor:Variant=member(world,"player")
 var shortcuts:Variant=member(world,"shortcuts89")
 if is_instance_valid(shortcuts) and shortcuts.has_method("release_actions"):shortcuts.call("release_actions")
 if is_instance_valid(actor):
  # If S9 is staged, use its input epoch and raw-edge gate. Standalone
  # A115 fallback resets only source-known transient values, never control.
  if actor.has_method("clear_transient_input"):actor.call("clear_transient_input",true)
  else:
   for pair in [["touch_move_id",-1],["touch_look_id",-1],["touch_origin",Vector2.ZERO],["touch_move",Vector2.ZERO],["pending_interact",false],["pending_inventory_action",""],["touch_jump_requested",false]]:
    if pair[0] in actor:actor.set(pair[0],pair[1])
 var router:Variant=member(world,"router84")
 if is_instance_valid(router) and router.has_method("clear_claims"):router.call("clear_claims")
 # Actual current owner close paths also clear their own claims. Do this
 # before a blocked active needs/popup as well to discard an old release.
 for desc in [["farm_shop","claims"],["needs_ui","claims"],["kitchen_ui","touch_claims"],["calendar_hud","claims"],["life_hud","claims"]]:
  var owner:Variant=member(world,desc[0]);var claims:Variant=member(owner,desc[1])
  if claims is Dictionary:claims.clear()
func invoke(owner:Object,method:String)->bool:
 if not is_instance_valid(owner) or not owner.has_method(method):return false
 owner.call(method);return true
func dispatch_queued()->void:
 var target:=queued;queued={};pending=false
 if not is_instance_valid(world) or not input_awake():blocked+=1;return
 var current:=choose()
 # If OS closed a popup, a transition completed, or another owner changed
 # meanwhile, consume original Back without falling through to next layer.
 if target.is_empty() or current.is_empty() or current.kind!=target.kind or current.owner!=target.owner:blocked+=1;last_route="changed-before-dispatch";routed.emit(last_route);return
 if target.kind=="unavailable":blocked+=1;last_route="unavailable";routed.emit(last_route);return
 clear_transient()
 var kind:String=target.kind;var owner:Object=target.owner;var ok:=false
 match kind:
  "tool-store":ok=invoke(owner,"close")
  "needs-close":ok=invoke(owner,"close_station")
  "needs-active":
   var feedback:Variant=member(owner,"feedback")
   if feedback is Label:feedback.text="Finish or use Cancel action before leaving."
  "needs-motion","shop-busy","kitchen-popup-blocked","unavailable":pass
  "kitchen-popup":ok=invoke(owner,"hide")
  "kitchen":ok=invoke(owner,"close_station")
  "shop","life":ok=invoke(owner,"close_panel")
  "calendar":ok=invoke(owner,"close_calendar")
  "key-capture":
   # Same UI-only cancellation as EstateShortcutsA89's Escape branch.
   owner.set("capture_action","");var feedback:Variant=member(owner,"feedback")
   if feedback is Label:feedback.text="Key change cancelled."
   ok=true
  "bag-controls":ok=invoke(owner,"close_modal")
  "map":ok=invoke(owner,"toggle_map")
  "pause-resume","pause-open":ok=invoke(owner,"toggle_pause")
  "tools":ok=invoke(owner,"close_tools")
 if ok:dispatched+=1
 else:blocked+=1
 last_route=kind;routed.emit(kind)
