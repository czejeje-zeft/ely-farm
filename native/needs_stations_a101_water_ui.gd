extends "res://needs_stations_a101_water.gd"
class_name NeedsStationsA101WaterUI
## Responsive, read-only quantity presentation atop exact A101 physical station
## and finite tank/ledger backend. No additional tank, clock or goods owner.
const MOBILE_HIT:=60.
const DESKTOP_HIT:=48.
const ACTION_KEYS:Array[String]=["forward","back","left","right","run","jump","interact","equip_toggle","equip_next","drop_equipped","vehicle_view","estate_map_a89","vehicle_engine"]
var mobile_ui:bool=false
var forced_ui:bool=false
var safe_provider:Callable
var center_ui:CenterContainer
var scroll_ui:ScrollContainer
var refill_button:Button
var tank_label:Label
var tank_gauge:ProgressBar
var activity_label:Label
var quantity_max:Dictionary={}
var quantity_add:Dictionary={}
var quantity_sub:Dictionary={}
var claims:Dictionary={}
var last_layout:String=""
var touches:int=0
var cancels:int=0
func configure_ui(force_mobile:bool,safe:Callable=Callable())->void:
 mobile_ui=force_mobile;forced_ui=true;safe_provider=safe
func install(h:HouseA15Builder,p:EstatePlayer,b:RefCounted)->Dictionary:
 if not forced_ui:
  var estate:Node=p.get_parent();mobile_ui=bool(estate.call("use_mobile_hud")) if estate.has_method("use_mobile_hud") else OS.has_feature("android")
  if estate.has_method("use_mobile_hud"):
   safe_provider=func():
    var layout_node:Variant=estate.get("mobile84")
    return layout_node.safe_edges if is_instance_valid(layout_node) else {"left":16.,"right":16.,"top":16.,"bottom":16.}
 return super.install(h,p,b)
func build_panel()->void:
 super.build_panel();center_ui=panel.get_parent() as CenterContainer
 var shade:=ColorRect.new();shade.name="NeedsModalInputShield";shade.color=Color(.025,.055,.04,.72);layer.add_child(shade);layer.move_child(shade,0);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_STOP
 var style:=StyleBoxFlat.new();style.bg_color=Color("#1b3026");style.border_color=Color("#799488");style.set_border_width_all(1);style.set_corner_radius_all(12);style.content_margin_left=18;style.content_margin_right=18;style.content_margin_top=14;style.content_margin_bottom=14;panel.add_theme_stylebox_override("panel",style)
 content.add_theme_constant_override("separation",8);title.add_theme_font_size_override("font_size",22);feedback.add_theme_font_size_override("font_size",17)
 scroll_ui=ScrollContainer.new();scroll_ui.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll_ui.size_flags_vertical=Control.SIZE_EXPAND_FILL;content.add_child(scroll_ui);content.move_child(scroll_ui,1);actions.reparent(scroll_ui);actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL;actions.add_theme_constant_override("separation",8)
 style_button(close_button);get_viewport().size_changed.connect(layout_ui);layout_ui()
func safe_edges()->Dictionary:return safe_provider.call() if safe_provider.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.}
func layout_ui()->void:
 if not is_instance_valid(center_ui):return
 var e:=safe_edges();var v:=get_viewport().get_visible_rect();var safe:=Rect2(v.position+Vector2(e.left,e.top),v.size-Vector2(e.left+e.right,e.top+e.bottom))
 center_ui.offset_left=e.left;center_ui.offset_right=-e.right;center_ui.offset_top=e.top;center_ui.offset_bottom=-e.bottom
 # Fixed safe max avoids long meal rows clipping Close. Short shower and bed
 # remain compact; dynamic content scrolls inside, not over the world HUD.
 var target_height:float=420. if active_station=="main_table" else 350.
 if action_active():target_height=360.
 panel.custom_minimum_size=Vector2(minf(650.,safe.size.x-14.),minf(target_height,safe.size.y-14.))
 scroll_ui.custom_minimum_size=Vector2(minf(480.,safe.size.x-70.),minf(145.,maxf(75.,safe.size.y-230.)))
 last_layout=str(v)+str(e)
func style_button(b:Button)->void:
 b.custom_minimum_size.y=MOBILE_HIT if mobile_ui else DESKTOP_HIT;b.add_theme_font_size_override("font_size",18)
 if mobile_ui:b.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.focus_mode=Control.FOCUS_NONE
func label_line(text:String)->Label:
 var l:=Label.new();l.text=text;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",17);l.add_theme_color_override("font_color",Color(.93,.97,.94));l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func liters(ml:int)->String:return "%.3f L"%(float(ml)/1000.)
func update_meal_button()->void:
 if not is_instance_valid(start_button) or active_station!="main_table" or action_active():return
 var count:int=0
 for q in quantities.values():count+=int(q.value)
 start_button.disabled=count<=0
func refresh_actions()->void:
 claims.clear();refill_button=null;tank_label=null;tank_gauge=null;activity_label=null;quantity_max.clear();quantity_add.clear();quantity_sub.clear();super.refresh_actions()
 if active_station=="house_shower" and not action_active():
  var tank:int=int(bridge.utility_ledger.water_ml.get("house_tank",0));var carried:int=bridge.goods.stock("house-carried","water-potable");var fill:int=mini(carried, maxi(0,HOUSE_TANK_CAPACITY_ML-tank));var flow:int=int(bridge.utility_ledger.stations.house_shower.flow_ml_per_min);var required:int=flow*6
  tank_label=label_line("House tank: %s / %s\nCarried potable water: %s · shower needs %s"%[liters(tank),liters(HOUSE_TANK_CAPACITY_ML),liters(carried),liters(required)])
  actions.add_child(tank_label);actions.move_child(tank_label,0)
  tank_gauge=ProgressBar.new();tank_gauge.min_value=0.;tank_gauge.max_value=float(HOUSE_TANK_CAPACITY_ML);tank_gauge.step=0.;tank_gauge.value=float(tank);tank_gauge.show_percentage=false;tank_gauge.custom_minimum_size.y=14.;tank_gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE;actions.add_child(tank_gauge);actions.move_child(tank_gauge,1)
  refill_button=actions.find_child("RefillActualTank",true,false) as Button
  if is_instance_valid(refill_button):
   refill_button.text="Refill %s from carried water"%liters(fill) if fill>0 else "Tank full" if tank>=HOUSE_TANK_CAPACITY_ML else "No carried potable water"
   refill_button.disabled=fill<=0;actions.move_child(refill_button,2)
  if is_instance_valid(start_button):
   start_button.text="Shower 6 min · uses %s"%liters(required);start_button.disabled=tank<required
   if tank<required:var note:=label_line("Not enough water. Refill from actual carried supplies.");actions.add_child(note)
 elif active_station=="main_table" and not action_active():
  for item in quantities:
   var q:SpinBox=quantities[item];var row:HBoxContainer=q.get_parent();var name:Label=row.get_child(0);name.text="%s · %d %s available"%[str(item).replace("-"," ").capitalize(),bridge.goods.stock("house-carried",item),bridge.goods.catalog[item].unit];name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   q.custom_minimum_size=Vector2(100.,MOBILE_HIT if mobile_ui else DESKTOP_HIT)
   for btn_key in ["minus","plus","max"]:
    var b:=Button.new();b.name="MealQty_"+btn_key+"_"+str(item);b.text="−" if btn_key=="minus" else "+" if btn_key=="plus" else "Max";b.custom_minimum_size.x=58. if mobile_ui else 48.;row.add_child(b);style_button(b)
    if btn_key=="minus":quantity_sub[item]=b;b.pressed.connect(func():q.value=maxf(q.min_value,q.value-1.))
    elif btn_key=="plus":quantity_add[item]=b;b.pressed.connect(func():q.value=minf(q.max_value,q.value+1.))
    else:quantity_max[item]=b;b.pressed.connect(func():q.value=q.max_value)
   q.value_changed.connect(func(_v):update_meal_button())
  update_meal_button()
 elif action_active():
  activity_label=label_line("");actions.add_child(activity_label);actions.move_child(activity_label,0);update_activity_label()
 for b in actions.find_children("*","Button",true,false):
  var internal:bool=false
  for q in quantities.values():
   if q.is_ancestor_of(b):internal=true;break
  if not internal and not b is OptionButton:style_button(b)
 layout_ui()
func update_activity_label()->void:
 if not is_instance_valid(activity_label) or not action_active():return
 var status:Dictionary=bridge.status();var a:Dictionary=status.get("active_action",{})
 if a.is_empty():return
 var remaining_s:float=0.;var progress:float=0.
 if a.has("finish_ms") and a.has("start_ms"):
  remaining_s=maxf(0.,float(int(a.finish_ms)-bridge.clock.game_ms)/1000.);progress=clampf(float(a.get("progress",0.)),0.,1.)
 else:
  remaining_s=maxf(0.,(float(a.end)-float(status.absolute_game_minute))*60.);var duration:float=maxf(1.,(float(a.end)-float(a.start))*60.);progress=clampf(1.-remaining_s/duration,0.,1.)
 var text:String="%s · %.0f%% complete · %d game seconds left"%[str(a.get("kind","action")).capitalize(),progress*100.,ceili(remaining_s)]
 if active_station=="house_shower":
  var res:Dictionary=bridge.utility_ledger.action_reservations.get(str(a.get("id","")),{});text+="\nWater used %s / reserved %s · tank %s"%[liters(int(a.get("water_used_ml",0))),liters(int(res.get("water_ml",0))),liters(int(bridge.utility_ledger.water_ml.get("house_tank",0)))];text+="\nUnused reserved water returns on cancel."
 if activity_label.text!=text:activity_label.text=text
func release_world_actions()->void:
 for name in ACTION_KEYS:
  if InputMap.has_action(name):Input.action_release(name)
func offer_station(id:String)->bool:
 var opened:bool=super.offer_station(id)
 if opened:release_world_actions();layout_ui()
 return opened
func close_station()->void:
 if active_station.is_empty() or action_active():return
 claims.clear();release_world_actions();super.close_station();release_world_actions()
func numeric_focused()->bool:
 for q in quantities.values():
  if is_instance_valid(q) and q.get_line_edit().has_focus():return true
 return false
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:claims.clear()
func touch_target(p:Vector2)->Button:
 for node in panel.find_children("*","Button",true,false):
  var b:=node as Button;var internal:bool=false
  for q in quantities.values():
   if q.is_ancestor_of(b):internal=true;break
  if internal or b is OptionButton or b.disabled or not b.is_visible_in_tree() or not b.get_global_rect().has_point(p):continue
  if actions.is_ancestor_of(b) and not scroll_ui.get_global_rect().has_point(p):continue
  return b
 return null
func _input(event:InputEvent)->void:
 if active_station.is_empty():return
 if event is InputEventKey:
  var k:=event as InputEventKey;var physical:int=k.physical_keycode if k.physical_keycode!=KEY_NONE else k.keycode
  for name in ACTION_KEYS:
   if InputMap.has_action(name) and k.is_action(name):Input.action_release(name)
  if physical==KEY_ESCAPE:
   if k.pressed and not k.echo and not action_active():close_station()
   get_viewport().set_input_as_handled();return
  if numeric_focused():
   var numeric:bool=(k.unicode>=48 and k.unicode<=57) or physical in [KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_KP_0,KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_7,KEY_KP_8,KEY_KP_9,KEY_BACKSPACE,KEY_DELETE,KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END,KEY_ENTER,KEY_KP_ENTER]
   var clipboard:bool=(k.ctrl_pressed or k.meta_pressed) and physical in [KEY_A,KEY_C,KEY_V,KEY_X]
   if numeric or clipboard:return
  get_viewport().set_input_as_handled();return
 if not mobile_ui:return
 if event is InputEventScreenTouch:
  if event.pressed:
   var b:=touch_target(event.position);if not b:return
   var valid:bool=true
   for c in claims.values():
    if c.button==b and c.valid:valid=false
   claims[event.index]={"button":b,"valid":valid,"origin":event.position,"scroll":actions.is_ancestor_of(b)};get_viewport().set_input_as_handled()
  elif claims.has(event.index):
   var c:Dictionary=claims[event.index];claims.erase(event.index);var b:Button=c.button
   if is_instance_valid(b) and c.valid and not event.canceled and not b.disabled and b.is_visible_in_tree() and b.get_global_rect().has_point(event.position):touches+=1;b.pressed.emit()
   else:cancels+=1
   get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag and claims.has(event.index):
  var c:Dictionary=claims[event.index]
  if event.position.distance_to(c.origin)>10.:c.valid=false
  if c.scroll and not c.valid:scroll_ui.scroll_vertical=maxi(0,scroll_ui.scroll_vertical-roundi(event.relative.y))
  get_viewport().set_input_as_handled()
func _process(_dt:float)->void:
 if is_instance_valid(panel) and str(get_viewport().get_visible_rect())+str(safe_edges())!=last_layout:layout_ui()
 if not active_station.is_empty():update_activity_label()
func ui_receipt()->Dictionary:
 return {"mobile_synthetic":mobile_ui,"modal_rect":str(panel.get_global_rect()),"scroll_rect":str(scroll_ui.get_global_rect()),"close_hit":str(close_button.size),"actual_touch_actions":touches,"canceled_touches":cancels,"active_claims":claims.size(),"physical_android":OS.has_feature("android")}
