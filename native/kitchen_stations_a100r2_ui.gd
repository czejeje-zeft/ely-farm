extends "res://kitchen_stations_a100.gd"
class_name KitchenStationsA100R2UI
## R2 part of the same physical kitchen, with responsive native modal and
## coherent serving plates at the single actual kitchen-output anchor.
## No new world state, ledger, clock, source furniture or collider changes.
const MOBILE_HIT:=60.
const DESKTOP_HIT:=48.
var mobile_ui:bool=false
var safe_provider:Callable
var center_ui:CenterContainer
var scroll_ui:ScrollContainer
var close_ui:Button
var touch_claims:Dictionary={}
var last_layout:String=""
var ui_forced:bool=false
var option_next:Dictionary={}
var qty_max:Button
var qty_minus:Button
var qty_plus:Button
var serving_proof:Dictionary={}
var actual_touch_actions:int=0
var canceled_touch_actions:int=0
func configure_ui(force_mobile:bool,safe:Callable=Callable())->void:
 mobile_ui=force_mobile;ui_forced=true;safe_provider=safe
func install(h:HouseA15Builder,p:EstatePlayer,processor:SimKitchenJobsS4,local_job_scheduler:bool=true)->Dictionary:
 if not ui_forced:
  var estate:Node=p.get_parent();mobile_ui=bool(estate.call("use_mobile_hud")) if estate.has_method("use_mobile_hud") else OS.has_feature("android")
  if estate.has_method("use_mobile_hud"):
   safe_provider=func():
    var layout_node:Variant=estate.get("mobile84")
    return layout_node.safe_edges if is_instance_valid(layout_node) else {"left":16.,"right":16.,"top":16.,"bottom":16.}
 var proof:Dictionary=super.install(h,p,processor,local_job_scheduler)
 # The source counter AABB was independently ray/capsule verified. Both dishes
 # must fit the same serving end, not one visible plate at a different station.
 var a:Dictionary=h.call("anchor_a100","kitchen-counter");var b:AABB=a.aabb;var c:=b.get_center();var radius_rice:=.125;var radius_egg:=.145;var margin:=.015
 var x_rice:float=b.position.x+radius_rice+margin;var x_egg:float=b.end.x-radius_egg-margin;var z:float=c.z+.88;var y:float=b.end.y+.006
 assert(x_egg-x_rice>radius_rice+radius_egg+.02 and z-radius_egg>b.position.z and z+radius_egg<b.end.z,"serving plates must fit actual source top")
 visuals.rice_bowl.position=Vector3(x_rice,y,z);visuals.omelette.position=Vector3(x_egg,y,z)
 serving_proof={"source_id":"kitchen-counter","source_top_aabb":str(b),"single_output_target":"kitchen-output","rice_bowl":str(visuals.rice_bowl.position),"omelette":str(visuals.omelette.position),"edge_margin_m":margin,"plate_gap_m":x_egg-x_rice-radius_rice-radius_egg,"actual_source_geometry_unchanged":true}
 proof.visuals.food_anchor_positions.rice_bowl=serving_proof.rice_bowl;proof.visuals.food_anchor_positions.omelette=serving_proof.omelette;proof.visuals["serving_top"]=serving_proof.duplicate(true)
 return proof
func build_modal()->void:
 super.build_modal()
 center_ui=modal.get_parent() as CenterContainer;scroll_ui=body.get_parent() as ScrollContainer
 close_ui=modal.find_child("CloseStation",true,false) as Button
 close_ui.custom_minimum_size=Vector2(100.,MOBILE_HIT if mobile_ui else DESKTOP_HIT)
 if mobile_ui:close_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 title_label.add_theme_font_size_override("font_size",22);status_label.add_theme_font_size_override("font_size",16)
 scroll_ui.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 get_viewport().size_changed.connect(layout_ui);layout_ui()
func safe_edges()->Dictionary:return safe_provider.call() if safe_provider.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.}
func layout_ui()->void:
 if not is_instance_valid(center_ui):return
 var e:=safe_edges();var v:=get_viewport().get_visible_rect();var safe:=Rect2(v.position+Vector2(e.left,e.top),v.size-Vector2(e.left+e.right,e.top+e.bottom))
 center_ui.offset_left=e.left;center_ui.offset_right=-e.right;center_ui.offset_top=e.top;center_ui.offset_bottom=-e.bottom
 modal.custom_minimum_size=Vector2(minf(760.,safe.size.x-14.),minf(600.,safe.size.y-14.))
 scroll_ui.custom_minimum_size=Vector2(minf(500.,safe.size.x-70.),minf(260.,maxf(105.,safe.size.y-290.)))
 last_layout=str(v)+str(e)
func station_reachable(id:String)->bool:
 if not stations.has(id) or not is_instance_valid(actor):return false
 var target:EstateInteractable=stations[id]
 if actor.global_position.distance_to(target.global_position)>3.8:return false
 return actor.hit_interactable()==target
func open_station(id:String)->void:
 if not actor.control_enabled or not station_reachable(id):return
 super.open_station(id);layout_ui()
func close_station()->void:
 touch_claims.clear();super.close_station()
func add_option(name:String)->OptionButton:
 var row:=HBoxContainer.new();row.add_theme_constant_override("separation",6);body.add_child(row)
 var o:=OptionButton.new();o.name=name;o.custom_minimum_size=Vector2(0,MOBILE_HIT if mobile_ui else DESKTOP_HIT);o.size_flags_horizontal=Control.SIZE_EXPAND_FILL;o.add_theme_font_size_override("font_size",17);row.add_child(o)
 # Native dropdown remains available via touch-emulated mouse/desktop; an
 # explicit large Next button provides deterministic tap selection even when
 # an Android system popup or synthetic touch cannot own the dropdown window.
 var next:=Button.new();next.name="Next_"+name;next.text="Next ›";next.tooltip_text="Cycle "+name;next.custom_minimum_size=Vector2(100,MOBILE_HIT if mobile_ui else DESKTOP_HIT);next.focus_mode=Control.FOCUS_NONE;row.add_child(next);option_next[name]=next
 if mobile_ui:next.mouse_filter=Control.MOUSE_FILTER_IGNORE
 next.pressed.connect(func():
  if o.item_count>0:
   var i:int=(o.selected+1)%o.item_count;o.select(i);o.item_selected.emit(i))
 return o
func rebuild_modal()->void:
 touch_claims.clear();option_next.clear();qty_max=null;qty_minus=null;qty_plus=null;super.rebuild_modal()
 for l in body.find_children("*","Label",true,false):l.add_theme_font_size_override("font_size",17)
 if is_instance_valid(quantity):
  var hh:float=MOBILE_HIT if mobile_ui else DESKTOP_HIT;quantity.custom_minimum_size=Vector2(180,hh)
  qty_minus=Button.new();qty_minus.text="−";qty_minus.name="QtyMinus";qty_minus.custom_minimum_size=Vector2(hh,hh);action_bar.add_child(qty_minus);action_bar.move_child(qty_minus,0);qty_minus.pressed.connect(func():quantity.value=maxf(quantity.min_value,quantity.value-1.))
  qty_plus=Button.new();qty_plus.text="+";qty_plus.name="QtyPlus";qty_plus.custom_minimum_size=Vector2(hh,hh);action_bar.add_child(qty_plus);action_bar.move_child(qty_plus,2);qty_plus.pressed.connect(func():quantity.value=minf(quantity.max_value,quantity.value+1.))
  qty_max=Button.new();qty_max.text="Max";qty_max.name="QtyMax";qty_max.custom_minimum_size=Vector2(78,hh);action_bar.add_child(qty_max);action_bar.move_child(qty_max,3);qty_max.pressed.connect(func():quantity.value=quantity.max_value)
 for b in modal.find_children("*","Button",true,false):
  if b is OptionButton or (is_instance_valid(quantity) and quantity.is_ancestor_of(b)):continue
  b.custom_minimum_size.y=MOBILE_HIT if mobile_ui else DESKTOP_HIT;b.add_theme_font_size_override("font_size",18)
  if mobile_ui:b.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.focus_mode=Control.FOCUS_NONE
 layout_ui()
func do_transfer()->void:
 if not station_reachable(active_station):message_text="Move back to the physical station.";update_status();return
 super.do_transfer()
func start_recipe(id:String)->void:
 if not station_reachable(active_station):message_text="Move back to the physical station.";update_status();return
 super.start_recipe(id)
func resolve_job(retry:bool)->void:
 if not station_reachable(active_station):message_text="Move back to the physical station.";update_status();return
 super.resolve_job(retry)
func popup_active()->bool:
 for o in [source_option,item_option,destination_option]:
  if is_instance_valid(o) and o.get_popup().visible:return true
 return false
func touch_target(p:Vector2)->Button:
 for node in modal.find_children("*","Button",true,false):
  var b:=node as Button;if b is OptionButton or (is_instance_valid(quantity) and quantity.is_ancestor_of(b)):continue
  if not b.is_visible_in_tree() or b.disabled or not b.get_global_rect().has_point(p):continue
  if body.is_ancestor_of(b) and not scroll_ui.get_global_rect().has_point(p):continue
  return b
 return null
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:touch_claims.clear()
func _input(event:InputEvent)->void:
 if event is InputEventKey:super._input(event);return
 if not mobile_ui or active_station.is_empty() or popup_active():return
 if event is InputEventScreenTouch:
  if event.pressed:
   var b:=touch_target(event.position)
   # Non-button native input (dropdown/SpinBox/scroll) remains with GUI. The
   # actual actor has already been disabled, so no gesture leaks into world.
   if not b:return
   var valid:bool=true
   for c in touch_claims.values():
    if c.button==b and c.valid:valid=false
   touch_claims[event.index]={"button":b,"valid":valid,"origin":event.position,"scroll":body.is_ancestor_of(b)};get_viewport().set_input_as_handled()
  elif touch_claims.has(event.index):
   var c:Dictionary=touch_claims[event.index];touch_claims.erase(event.index);var b:Button=c.button
   if is_instance_valid(b) and c.valid and not event.canceled and not b.disabled and b.is_visible_in_tree() and b.get_global_rect().has_point(event.position):actual_touch_actions+=1;b.pressed.emit()
   else:canceled_touch_actions+=1
   get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag and touch_claims.has(event.index):
  var c:Dictionary=touch_claims[event.index]
  if event.position.distance_to(c.origin)>10.:c.valid=false
  if c.scroll and not c.valid:scroll_ui.scroll_vertical=maxi(0,scroll_ui.scroll_vertical-roundi(event.relative.y))
  get_viewport().set_input_as_handled()
func _process(dt:float)->void:
 super._process(dt)
 if not is_instance_valid(modal):return
 if str(get_viewport().get_visible_rect())+str(safe_edges())!=last_layout:layout_ui()
func ui_receipt()->Dictionary:
 return {"mobile_synthetic":mobile_ui,"modal_rect":str(modal.get_global_rect()),"scroll_rect":str(scroll_ui.get_global_rect()),"close_hit":str(close_ui.size),"actual_touch_actions":actual_touch_actions,"cancelled_touch_actions":canceled_touch_actions,"active_claims":touch_claims.size(),"physical_android":OS.has_feature("android")}
