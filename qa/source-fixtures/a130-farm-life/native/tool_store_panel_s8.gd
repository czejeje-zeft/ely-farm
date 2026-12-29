extends Node
class_name ToolStorePanelS8
## Compact actual store modal; no generic world stock transfer. Uses physical
## port ray per click and exact custody request. Root may supply modal guards.
const StorePort=preload("res://tool_store_port_s8.gd")
var port:StorePort
var root:CanvasLayer
var panel:PanelContainer
var rows:VBoxContainer
var center:CenterContainer
var scroll:ScrollContainer
var close_button:Button
var safe_provider:Callable
var mobile_ui:=false
var claims:Dictionary={}
var application_focused:=true
var application_paused:=false
var modal_epoch:int=0
var touch_actions:int=0
var cancelled_touches:int=0
var feedback:Label
var issue_buttons:Dictionary={}
var return_buttons:Dictionary={}
var on_open:Callable
var on_close:Callable
var prior_control:bool=true
var prior_mouse:int=0
var last_result:Dictionary={}
func install(p:StorePort,showing:Callable=Callable(),closing:Callable=Callable(),safe_edges:Callable=Callable(),force_mobile:bool=false)->bool:
 if not is_instance_valid(p):return false
 port=p;on_open=showing;on_close=closing;safe_provider=safe_edges;mobile_ui=OS.has_feature("android") or force_mobile;root=CanvasLayer.new();root.layer=66;add_child(root)
 var shield:=ColorRect.new();shield.color=Color(.025,.055,.04,.76);root.add_child(shield);shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shield.mouse_filter=Control.MOUSE_FILTER_STOP
 center=CenterContainer.new();root.add_child(center);center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);center.mouse_filter=Control.MOUSE_FILTER_IGNORE
 panel=PanelContainer.new();center.add_child(panel);var style:=StyleBoxFlat.new();style.bg_color=Color(.055,.095,.08,.96);style.border_color=Color(.32,.44,.38);style.set_border_width_all(1);style.set_corner_radius_all(8);style.content_margin_left=12;style.content_margin_right=12;style.content_margin_top=12;style.content_margin_bottom=12;panel.add_theme_stylebox_override("panel",style)
 var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",8);panel.add_child(stack);var title:=Label.new();title.text="Tool storage";title.add_theme_font_size_override("font_size",22);stack.add_child(title)
 var note:=Label.new();note.text="Individual purchased tools • 8 carry slots";stack.add_child(note)
 scroll=ScrollContainer.new();scroll.custom_minimum_size.y=80.;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;stack.add_child(scroll);rows=VBoxContainer.new();rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(rows)
 feedback=Label.new();feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(feedback);close_button=Button.new();close_button.text="Close";close_button.custom_minimum_size.y=48;style_button(close_button);close_button.pressed.connect(close);stack.add_child(close_button)
 get_viewport().size_changed.connect(layout);layout();root.hide();port.opened.connect(func(_p):open());return true
func layout()->void:
 claims.clear()
 var size:=get_viewport().get_visible_rect().size;var edges:Dictionary=safe_provider.call() if safe_provider.is_valid() else {"left":12.,"right":12.,"top":12.,"bottom":12.}
 center.offset_left=float(edges.left);center.offset_right=-float(edges.right);center.offset_top=float(edges.top);center.offset_bottom=-float(edges.bottom)
 panel.custom_minimum_size=Vector2(minf(480.,size.x-float(edges.left)-float(edges.right)-12.),minf(420.,size.y-float(edges.top)-float(edges.bottom)-12.))
func style_button(b:Button)->void:
 b.focus_mode=Control.FOCUS_NONE
 if mobile_ui:b.mouse_filter=Control.MOUSE_FILTER_IGNORE
func input_awake()->bool:
 return application_focused and not application_paused and is_instance_valid(port.actor) and (not port.actor.has_method("application_input_available") or bool(port.actor.call("application_input_available")))
func actor_epoch()->int:return int(port.actor.get("input_epoch")) if is_instance_valid(port.actor) and "input_epoch" in port.actor else 0
func _notification(what:int)->void:
 match what:
  NOTIFICATION_APPLICATION_FOCUS_OUT:application_focused=false
  NOTIFICATION_APPLICATION_FOCUS_IN:application_focused=true
  NOTIFICATION_APPLICATION_PAUSED:application_paused=true
  NOTIFICATION_APPLICATION_RESUMED:application_paused=false
  _:return
 claims.clear();modal_epoch+=1
func open()->void:
 if root.visible or not input_awake() or not port.actual_reach():return
 modal_epoch+=1;claims.clear()
 prior_mouse=Input.mouse_mode
 if port.actor.has_method("set_control"):
  prior_control=bool(port.actor.get("control_enabled"));port.actor.call("set_control",false)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;root.show();feedback.text="";refresh()
 if on_open.is_valid():on_open.call()
func close()->void:
 if not root.visible:return
 modal_epoch+=1;claims.clear();root.hide();Input.mouse_mode=prior_mouse
 if port.actor.has_method("set_control"):port.actor.call("set_control",prior_control)
 if on_close.is_valid():on_close.call()
func refresh()->void:
 claims.clear();issue_buttons.clear();return_buttons.clear()
 for child in rows.get_children():rows.remove_child(child);child.queue_free()
 for r in port.rows():
  var uid:String=r.uid;var rec:Dictionary=port.custody.records[uid];var h:=HBoxContainer.new();h.add_theme_constant_override("separation",8);rows.add_child(h)
  var l:=Label.new();l.text=str(r.item).capitalize()+" #"+str(int(rec.ordinal)+1)+" ["+uid.sha256_text().substr(0,6)+"] • "+str(r.location);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;h.add_child(l)
  var give:=Button.new();give.text="Issue";give.custom_minimum_size=Vector2(84.,48.);give.disabled=not r.can_issue;style_button(give);give.pressed.connect(func():perform(uid,"issue"));h.add_child(give);issue_buttons[uid]=give
  var back:=Button.new();back.text="Return";back.custom_minimum_size=Vector2(84.,48.);back.disabled=not r.can_return;style_button(back);back.pressed.connect(func():perform(uid,"return"));h.add_child(back);return_buttons[uid]=back
 if issue_buttons.is_empty():var label:=Label.new();label.text="No purchased tools. Use Shop first.";rows.add_child(label)
func perform(uid:String,op:String)->void:
 if not root.visible or not input_awake():return
 var request:="tool-store-ui:"+str(port.custody.goods.transactions.size())+":"+uid+":"+op
 last_result=port.issue_selected(uid,request) if op=="issue" else port.return_selected(uid,request)
 feedback.text=("Tool issued" if op=="issue" else "Tool returned") if last_result.ok else str(last_result.get("reason","Unavailable"));refresh()
func touch_target(pos:Vector2)->Button:
 if close_button.is_visible_in_tree() and not close_button.disabled and close_button.get_global_rect().has_point(pos):return close_button
 if not scroll.get_global_rect().has_point(pos):return null
 for b in issue_buttons.values()+return_buttons.values():
  if is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(pos):return b
 return null
func _input(event:InputEvent)->void:
 if not is_instance_valid(root) or not root.visible or not mobile_ui:return
 if event is InputEventScreenTouch:
  if event.pressed and input_awake():
   var b:=touch_target(event.position);var valid:=b!=null
   for rec in claims.values():
    if rec.button==b and rec.valid:valid=false
   claims[event.index]={"button":b,"valid":valid,"origin":event.position,"in_scroll":scroll.get_global_rect().has_point(event.position),"actor_epoch":actor_epoch(),"modal_epoch":modal_epoch}
  elif not event.pressed and claims.has(event.index):
   var c:Dictionary=claims[event.index];claims.erase(event.index);var b:Button=c.button
   if c.valid and input_awake() and not event.canceled and int(c.actor_epoch)==actor_epoch() and int(c.modal_epoch)==modal_epoch and is_instance_valid(b) and touch_target(event.position)==b:
    touch_actions+=1;b.pressed.emit()
   else:cancelled_touches+=1
  get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag and claims.has(event.index):
  var c:Dictionary=claims[event.index]
  if event.position.distance_to(c.origin)>12.:c.valid=false
  if c.in_scroll and not c.valid:scroll.scroll_vertical=clampi(scroll.scroll_vertical-roundi(event.relative.y),0,int(scroll.get_v_scroll_bar().max_value))
  claims[event.index]=c;get_viewport().set_input_as_handled()
func _unhandled_input(event:InputEvent)->void:
 if is_instance_valid(root) and root.visible and input_awake() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:close();get_viewport().set_input_as_handled()
