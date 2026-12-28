extends Node
class_name SimLifeStatusHudS5
## Read-only view of one PlayerNeedsState.stats(). No time, decay, nutrition,
## stamina or action simulation is owned by this UI.
const Needs=preload("res://player_needs_state.gd")
const WIDTH:=126.
const ICON_SIZE:=30.
const HIT:=76.
const FIELDS:Array[String]=["hunger","fatigue","hygiene","stamina"]
const TITLES:Dictionary={"hunger":"Hunger","fatigue":"Fatigue","hygiene":"Hygiene","stamina":"Short-term stamina"}
var model:Needs
var parent_ui:Control
var world:Node
var mobile:bool=false
var cluster:Button
var glyphs:GlyphCluster
var modal:Control
var panel:PanelContainer
var close_button:Button
var value_labels:Dictionary={}
var gauges:Dictionary={}
var stamina_note:Label
var action_note:Label
var stats_snapshot:Dictionary={}
var safe_get:Callable
var can_open:Callable
var opening:Callable
var closing:Callable
var other_modal:Callable
var clock_rect_get:Callable
var claims:Dictionary={}
var last_layout:String=""
var last_signature:String=""
var redraw_timer:float=0.
var prior_control:bool=false
var show_cluster:bool=true
var warnings_only:bool=false
var open_count:int=0
var close_count:int=0
var cancel_count:int=0
var updated_count:int=0
class GlyphCluster extends Control:
 var values:Dictionary={}
 var warning_only:bool=false
 func _ready()->void:mouse_filter=MOUSE_FILTER_IGNORE
 func warning_color(wellbeing:float)->Color:
  return Color(.98,.46,.36,.93) if wellbeing<25. else Color(.95,.75,.40,.85) if wellbeing<50. else Color(.86,.95,.88,.70)
 func _draw()->void:
  if values.is_empty():return
  var keys:Array[String]=["hunger","fatigue","hygiene"]
  for i in range(3):
   var id:String=keys[i];var value:float=float(values[id]);var wellbeing:float=100.-value if id in ["hunger","fatigue"] else value
   if warning_only and wellbeing>=50.:continue
   var p:=Vector2(size.x*.5+float(i-1)*36.,size.y*.5)
   var col:=warning_color(wellbeing)
   draw_circle(p,15.,Color(.04,.09,.055,.20));draw_arc(p,14.,0.,TAU,32,col if wellbeing<25. else Color(.82,.92,.86,.25),1.8 if wellbeing<25. else 1.4,true)
   if wellbeing>.1:draw_arc(p,14.,-PI*.5,-PI*.5+TAU*clampf(wellbeing/100.,0.,1.),32,col,1.7,true)
   var ink:=col if wellbeing<25. else Color(.96,.98,.96,.88)
   if id=="hunger":
    draw_arc(p+Vector2(0,-1),7.,0.,PI,16,ink,1.6,true);draw_line(p+Vector2(-7,-1),p+Vector2(7,-1),ink,1.5,true);draw_line(p+Vector2(-4,6),p+Vector2(4,6),ink,1.2,true)
   elif id=="fatigue":
    draw_polyline(PackedVector2Array([p+Vector2(-1,-8),p+Vector2(-6,-5),p+Vector2(-7,1),p+Vector2(-4,6),p+Vector2(2,8),p+Vector2(7,5),p+Vector2(1,4),p+Vector2(-2,0),p+Vector2(-1,-8)]),ink,1.5,true)
   else:
    draw_polyline(PackedVector2Array([p+Vector2(0,-8),p+Vector2(-5,-1),p+Vector2(-6,3),p+Vector2(-3,7),p+Vector2(0,8),p+Vector2(3,7),p+Vector2(6,3),p+Vector2(5,-1),p+Vector2(0,-8)]),ink,1.5,true)
func install(parent:Control,needs:Needs,is_mobile:bool,safe_provider:Callable,allowed:Callable,on_open:Callable,on_close:Callable,other:Callable,clock_area:Callable=Callable())->bool:
 if needs==null:return false
 model=needs;parent_ui=parent;mobile=is_mobile;safe_get=safe_provider;can_open=allowed;opening=on_open;closing=on_close;other_modal=other;clock_rect_get=clock_area;process_priority=600
 cluster=Button.new();cluster.name="S5LifeStatusCluster";cluster.custom_minimum_size=Vector2(WIDTH,HIT);cluster.focus_mode=Control.FOCUS_NONE;cluster.tooltip_text="Player needs (F5)";cluster.pressed.connect(open_panel)
 for key in ["normal","hover","pressed","focus","disabled"]:cluster.add_theme_stylebox_override(key,StyleBoxEmpty.new())
 if mobile:cluster.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent_ui.add_child(cluster);glyphs=GlyphCluster.new();cluster.add_child(glyphs);glyphs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 modal=Control.new();modal.name="S5LifeStatusModal";parent_ui.add_child(modal);modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);modal.mouse_filter=Control.MOUSE_FILTER_STOP
 var shade:=ColorRect.new();shade.color=Color(.025,.055,.04,.84);modal.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_STOP
 panel=PanelContainer.new();modal.add_child(panel)
 var sty:=StyleBoxFlat.new();sty.bg_color=Color("#1b3026");sty.border_color=Color("#799488");sty.set_border_width_all(1);sty.set_corner_radius_all(12);sty.content_margin_left=18;sty.content_margin_right=18;sty.content_margin_top=14;sty.content_margin_bottom=14;panel.add_theme_stylebox_override("panel",sty)
 var box:=VBoxContainer.new();box.add_theme_constant_override("separation",8);panel.add_child(box)
 var header:=HBoxContainer.new();box.add_child(header);var title:=label("PLAYER STATUS",23);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
 close_button=Button.new();close_button.text="Close";close_button.custom_minimum_size=Vector2(100,60. if mobile else 48.);close_button.add_theme_font_size_override("font_size",18);close_button.focus_mode=Control.FOCUS_NONE;close_button.pressed.connect(close_panel);if mobile:close_button.mouse_filter=Control.MOUSE_FILTER_IGNORE
 header.add_child(close_button)
 for id in FIELDS:
  var row:=HBoxContainer.new();row.add_theme_constant_override("separation",9);box.add_child(row);var name_label:=label(TITLES[id],18);name_label.custom_minimum_size.x=184.;row.add_child(name_label)
  var meter:=ProgressBar.new();meter.min_value=0.;meter.max_value=100.;meter.step=0.;meter.show_percentage=false;meter.custom_minimum_size.y=20.;meter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;meter.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(meter);gauges[id]=meter
  var val:=label("",18);val.custom_minimum_size.x=90.;val.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;row.add_child(val);value_labels[id]=val
 stamina_note=label("",16);stamina_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(stamina_note)
 action_note=label("",16);action_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(action_note);action_note.hide()
 box.add_child(label("Hunger / fatigue: lower is better. Hygiene / stamina: higher is better.",15))
 modal.hide();layout();refresh(true);get_viewport().size_changed.connect(layout);return true
func label(text:String,sz:int)->Label:
 var l:=Label.new();l.text=text;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color(.92,.96,.93));l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func layout()->void:
 if not is_instance_valid(modal):return
 var v:=get_viewport().get_visible_rect();var e:Dictionary=safe_get.call() if safe_get.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.};var safe:=Rect2(v.position+Vector2(e.left,e.top),v.size-Vector2(e.left+e.right,e.top+e.bottom))
 var clock:Rect2=clock_rect_get.call() if clock_rect_get.is_valid() else Rect2(safe.position,Vector2(186.,HIT))
 var x:float=maxf(safe.position.x,clock.end.x+6.)
 # Reserve the existing Map/POV/Pause top-right mobile group. On constrained
 # widths use one small second-line cluster rather than overlap hit regions.
 var right_limit:float=safe.end.x-(3.*HIT if mobile else 0.)
 var y:float=safe.position.y
 if x+WIDTH>right_limit:x=safe.position.x;y+=HIT
 cluster.position=Vector2(x,y);cluster.size=Vector2(WIDTH,HIT)
 var w:=minf(620.,safe.size.x-12.);var h:=minf(380.,safe.size.y-12.);panel.position=safe.get_center()-Vector2(w,h)*.5;panel.size=Vector2(w,h)
 last_layout=str(v)+str(e)+str(clock)
func signature(s:Dictionary)->String:
 return "%.1f|%.1f|%.1f|%.1f|%.1f|%.1f|%s"%[s.hunger,s.fatigue,s.hygiene,s.stamina,s.stamina_capacity,s.raw_stamina_charge,str(s.active_action.get("id",""))]
func refresh(force:bool=false)->void:
 var current:Dictionary=model.stats() # exactly authoritative computed snapshot
 for id in FIELDS:assert(current.has(id) and is_finite(float(current[id])))
 stats_snapshot=current
 var sig:=signature(current)
 if not force and sig==last_signature:return
 last_signature=sig;updated_count+=1;glyphs.values=current;glyphs.warning_only=warnings_only;glyphs.queue_redraw()
 cluster.tooltip_text="Hunger %.1f%% · Fatigue %.1f%% · Hygiene %.1f%% (F5)"%[current.hunger,current.fatigue,current.hygiene]
 for id in FIELDS:
  value_labels[id].text="%.1f%%"%float(current[id]);gauges[id].value=float(current[id])
  var wellbeing:float=100.-float(current[id]) if id in ["hunger","fatigue"] else float(current[id]);var colour:Color=glyphs.warning_color(wellbeing)
  var fill:=StyleBoxFlat.new();fill.bg_color=colour;fill.set_corner_radius_all(3);gauges[id].add_theme_stylebox_override("fill",fill)
 stamina_note.text="Stamina capacity %.1f%% · raw charge %.1f%%. Distinct from hunger or fatigue."%[current.stamina_capacity,current.raw_stamina_charge]
 var a:Dictionary=current.active_action;action_note.visible=not a.is_empty();action_note.text="Current activity: "+str(a.get("kind","")).capitalize() if not a.is_empty() else ""
func open_panel()->void:
 if modal.visible or (can_open.is_valid() and not bool(can_open.call())):return
 claims.clear();opening.call();modal.show();open_count+=1;refresh(true);cluster.hide()
func close_panel()->void:
 if not modal.visible:return
 claims.clear();modal.hide();close_count+=1;closing.call();cluster.visible=show_cluster and (not warnings_only or visible_warning()) and (not other_modal.is_valid() or not bool(other_modal.call()))
func visible_warning()->bool:
 return not stats_snapshot.is_empty() and (float(stats_snapshot.hunger)>50. or float(stats_snapshot.fatigue)>50. or float(stats_snapshot.hygiene)<50.)
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:claims.clear()
func _input(ev:InputEvent)->void:
 if not is_instance_valid(modal):return
 if ev is InputEventKey and ev.pressed and not ev.echo:
  var key:int=ev.physical_keycode if ev.physical_keycode!=KEY_NONE else ev.keycode
  if key==KEY_F5 and (modal.visible or not can_open.is_valid() or bool(can_open.call())):
   if modal.visible:close_panel()
   else:open_panel()
   get_viewport().set_input_as_handled();return
  if modal.visible:
   if key==KEY_ESCAPE:close_panel()
   get_viewport().set_input_as_handled();return
 if not mobile:return
 if ev is InputEventScreenTouch:
  if ev.pressed:
   var b:Button=close_button if modal.visible and close_button.get_global_rect().has_point(ev.position) else cluster if not modal.visible and cluster.is_visible_in_tree() and cluster.get_global_rect().has_point(ev.position) else null
   if not b and not modal.visible:return
   var valid:bool=b!=null
   for c in claims.values():
    if c.button==b and c.valid:valid=false
   claims[ev.index]={"button":b,"valid":valid,"origin":ev.position};get_viewport().set_input_as_handled()
  elif claims.has(ev.index):
   var c:Dictionary=claims[ev.index];claims.erase(ev.index);var b:Button=c.button
   if b and c.valid and not ev.canceled and b.is_visible_in_tree() and b.get_global_rect().has_point(ev.position):b.pressed.emit()
   elif b:cancel_count+=1
   get_viewport().set_input_as_handled()
  elif modal.visible:get_viewport().set_input_as_handled()
 elif ev is InputEventScreenDrag and claims.has(ev.index):
  var c:Dictionary=claims[ev.index]
  if ev.position.distance_to(c.origin)>10.:c.valid=false
  get_viewport().set_input_as_handled()
func _process(dt:float)->void:
 if not is_instance_valid(modal):return
 # UI sampling cadence only, never an independent clock or stat update.
 redraw_timer+=dt
 if redraw_timer>=.16:redraw_timer=0.;refresh()
 var e:Dictionary=safe_get.call() if safe_get.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.}
 var clock:Rect2=clock_rect_get.call() if clock_rect_get.is_valid() else Rect2(get_viewport().get_visible_rect().position+Vector2(e.left,e.top),Vector2(186.,HIT))
 if str(get_viewport().get_visible_rect())+str(e)+str(clock)!=last_layout:layout()
 cluster.visible=show_cluster and (not warnings_only or visible_warning()) and not modal.visible and (not other_modal.is_valid() or not bool(other_modal.call()))
 if modal.visible and is_instance_valid(world):
  if is_instance_valid(world.immersive_r2):world.immersive_r2.root.hide()
  if is_instance_valid(world.calendar_hud):world.calendar_hud.clock_button.hide()
func install_estate(estate:Node,needs:Needs,extra_modal_open:Callable=Callable())->bool:
 world=estate
 var other:Callable=func():return estate.map_ui.visible or estate.pause_ui.visible or estate.shortcuts89.menu_panel.visible or (is_instance_valid(estate.calendar_hud) and estate.calendar_hud.modal.visible) or (extra_modal_open.is_valid() and bool(extra_modal_open.call())) or (not estate.player.control_enabled and not modal.visible)
 var ok:bool=install(estate.overlay_root,needs,estate.use_mobile_hud(),func():return estate.mobile84.safe_edges if is_instance_valid(estate.mobile84) else {"left":16.,"right":16.,"top":16.,"bottom":16.},func():return estate.player.control_enabled and not bool(other.call()),func():prior_control=estate.player.control_enabled;estate.shortcuts89.release_actions();estate.player.set_control(false);Input.mouse_mode=Input.MOUSE_MODE_VISIBLE,func():estate.shortcuts89.release_actions();estate.player.set_control(prior_control),other,func():return estate.calendar_hud.clock_button.get_global_rect() if is_instance_valid(estate.calendar_hud) else Rect2(Vector2(16.,16.),Vector2(186.,HIT)))
 if ok and is_instance_valid(estate.calendar_hud):
  var previous:Callable=estate.calendar_hud.eyes
  estate.calendar_hud.eyes=func():return modal.visible or (previous.is_valid() and bool(previous.call()))
 return ok
func painted_regions()->Array[Rect2]:
 var out:Array[Rect2]=[]
 if not cluster.is_visible_in_tree():return out
 for i in range(3):
  var id:String=FIELDS[i];var wellbeing:float=100.-float(stats_snapshot[id]) if id in ["hunger","fatigue"] else float(stats_snapshot[id])
  if warnings_only and wellbeing>=50.:continue
  var p:Vector2=cluster.get_global_rect().get_center()+Vector2(float(i-1)*36.,0.)
  out.append(Rect2(p-Vector2(15,15),Vector2(30,30)))
 return out
func metrics()->Dictionary:return {"opens":open_count,"closes":close_count,"canceled_touches":cancel_count,"active_claims":claims.size(),"display_updates":updated_count,"physical_android":OS.has_feature("android")}
