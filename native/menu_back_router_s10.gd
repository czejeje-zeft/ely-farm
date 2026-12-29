extends Node
class_name MenuBackRouterS10
## Actual main menu owner, mutually exclusive with the estate Back router.
## One Back closes one visible panel or opens an explicit Quit confirmation.
var menu
var confirmation:CanvasLayer
var center:CenterContainer
var panel:PanelContainer
var cancel_button:Button
var quit_button:Button
var pending:=false
var queued:Dictionary={}
var focused:=true
var app_paused:=false
var epoch:int=0
var claims:Dictionary={}
var force_mobile_fixture:=false
var exit_callback:Callable
var dispatches:int=0
var coalesced:int=0
var exits:int=0
var last_route:String=""
func install(owner:Control)->bool:
 if not is_instance_valid(owner) or get_parent()!=owner or not is_inside_tree():return false
 if not get_tree().get_nodes_in_group("ely_menu_back_router_s10").is_empty() or not get_tree().get_nodes_in_group("ely_android_back_router_s10").is_empty():return false
 if "settings" not in owner or "actions" not in owner or "credits_panel" not in owner or not owner.has_method("close_settings") or not owner.has_method("close_credits"):return false
 menu=owner;process_mode=Node.PROCESS_MODE_ALWAYS;add_to_group("ely_menu_back_router_s10");get_viewport().size_changed.connect(layout);return true
func awake()->bool:return focused and not app_paused and is_instance_valid(menu) and menu.is_inside_tree()
func mobile_ui()->bool:return OS.has_feature("android") or force_mobile_fixture
func confirmation_open()->bool:return is_instance_valid(confirmation) and confirmation.visible
func route(kind:String,owner:Object=null)->Dictionary:return {"kind":kind,"owner":owner}
func choose()->Dictionary:
 if not awake():return route("unavailable")
 if confirmation_open():return route("quit-cancel",confirmation)
 if menu.settings.visible:
  for opt in menu.settings.find_children("*","OptionButton",true,false):
   if opt.get_popup().visible:return route("settings-popup",opt.get_popup())
  return route("settings",menu.settings)
 if is_instance_valid(menu.credits_panel) and menu.credits_panel.visible:return route("credits",menu.credits_panel)
 if menu.actions.visible:return route("quit-confirm",menu.actions)
 return route("unavailable")
func queue_back()->void:
 if not awake():return
 if pending:coalesced+=1;return
 pending=true;queued=choose();call_deferred("dispatch_back")
func _notification(what:int)->void:
 match what:
  NOTIFICATION_APPLICATION_FOCUS_OUT:focused=false;claims.clear();epoch+=1
  NOTIFICATION_APPLICATION_FOCUS_IN:focused=true;claims.clear();epoch+=1
  NOTIFICATION_APPLICATION_PAUSED:app_paused=true;claims.clear();epoch+=1
  NOTIFICATION_APPLICATION_RESUMED:app_paused=false;claims.clear();epoch+=1
  NOTIFICATION_WM_GO_BACK_REQUEST:queue_back()
func dispatch_back()->void:
 var target:=queued;queued={};pending=false
 if not awake() or target.is_empty():return
 var current:=choose()
 if current.kind!=target.kind or current.owner!=target.owner:last_route="changed-before-dispatch";return
 claims.clear();epoch+=1;last_route=target.kind
 match last_route:
  "quit-cancel":cancel_confirmation()
  "settings-popup":target.owner.hide()
  "settings":menu.close_settings()
  "credits":menu.close_credits()
  "quit-confirm":open_confirmation()
  _:return
 dispatches+=1
func build_confirmation()->void:
 confirmation=CanvasLayer.new();confirmation.layer=80;add_child(confirmation)
 var shade:=ColorRect.new();shade.color=Color(.025,.055,.04,.87);shade.mouse_filter=Control.MOUSE_FILTER_STOP;confirmation.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 center=CenterContainer.new();center.mouse_filter=Control.MOUSE_FILTER_IGNORE;confirmation.add_child(center);center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel=PanelContainer.new();center.add_child(panel);var style:=StyleBoxFlat.new();style.bg_color=Color("#23362b");style.border_color=Color("#759278");style.set_border_width_all(1);style.set_corner_radius_all(12);style.content_margin_left=20;style.content_margin_right=20;style.content_margin_top=18;style.content_margin_bottom=18;panel.add_theme_stylebox_override("panel",style)
 var box:=VBoxContainer.new();box.add_theme_constant_override("separation",12);panel.add_child(box);var title:=Label.new();title.text="Quit Ely Farm?";title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.add_theme_font_size_override("font_size",24);box.add_child(title)
 var note:=Label.new();note.text="Leave the game, or return to the main menu.";note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;box.add_child(note)
 var row:=HBoxContainer.new();row.add_theme_constant_override("separation",10);box.add_child(row)
 cancel_button=Button.new();cancel_button.text="Cancel";quit_button=Button.new();quit_button.text="Quit"
 for b in [cancel_button,quit_button]:
  b.custom_minimum_size=Vector2(92.,54.);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.focus_mode=Control.FOCUS_NONE;b.add_theme_font_size_override("font_size",18)
  if mobile_ui():b.mouse_filter=Control.MOUSE_FILTER_IGNORE
  row.add_child(b)
 cancel_button.pressed.connect(cancel_confirmation);quit_button.pressed.connect(confirm_exit);confirmation.hide();layout()
func layout()->void:
 if not is_instance_valid(center):return
 var e:Dictionary={"left":16.,"right":16.,"top":16.,"bottom":16.}
 if "safe84" in menu and is_instance_valid(menu.safe84):e=menu.safe84.safe_edges
 center.offset_left=float(e.left);center.offset_right=-float(e.right);center.offset_top=float(e.top);center.offset_bottom=-float(e.bottom)
 panel.custom_minimum_size.x=minf(380.,get_viewport().get_visible_rect().size.x-float(e.left)-float(e.right)-16.)
 claims.clear();epoch+=1
func open_confirmation()->void:
 if not awake() or confirmation_open() or not menu.actions.visible:return
 if not is_instance_valid(confirmation):build_confirmation()
 layout();menu.actions.hide();confirmation.show();claims.clear();epoch+=1
func cancel_confirmation()->void:
 if not confirmation_open():return
 claims.clear();epoch+=1;confirmation.hide();menu.actions.show()
func confirm_exit()->void:
 if not awake() or not confirmation_open():return
 # A deliberate confirm button is the sole exit path; OS Back never calls it.
 cancel_confirmation();exits+=1
 if exit_callback.is_valid():exit_callback.call()
 else:get_tree().quit()
func button_at(pos:Vector2)->Button:
 for b in [cancel_button,quit_button]:
  if is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(pos):return b
 return null
func _input(event:InputEvent)->void:
 # Desktop Escape follows same owner path; Android does not synthesize it.
 if not OS.has_feature("android") and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
  queue_back();get_viewport().set_input_as_handled();return
 if not confirmation_open() or not mobile_ui():return
 if event is InputEventScreenTouch:
  if event.pressed and awake():
   var b:=button_at(event.position);var valid:=b!=null
   for c in claims.values():
    if c.button==b and c.valid:valid=false
   claims[event.index]={"button":b,"valid":valid,"epoch":epoch}
  elif not event.pressed and claims.has(event.index):
   var c:Dictionary=claims[event.index];claims.erase(event.index)
   if c.valid and awake() and int(c.epoch)==epoch and not event.canceled and is_instance_valid(c.button) and button_at(event.position)==c.button:c.button.pressed.emit()
  get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag and claims.has(event.index):
  var c:Dictionary=claims[event.index]
  if button_at(event.position)!=c.button:c.valid=false
  claims[event.index]=c;get_viewport().set_input_as_handled()
