extends Node
class_name SimCalendarHudS0
## Read-only S0/S1 UI. The calendar never advances/pauses the simulation itself.
## F3 is reserved here; existing A89 profile rebinds letters/digits only.
const Clock=preload("res://sim_world_clock_s0.gd")
const HIT:=76.
const CLOCK_WIDTH:=186.
const ABBREV:Array[String]=["Min","Sen","Sel","Rab","Kam","Jum","Sab"]
var climate:Node # not used: S1 is RefCounted; source remains Object below
var source:Object
var overlay:Control
var world:Node
var clock_button:Button
var modal:Control
var panel:PanelContainer
var body:VBoxContainer
var month_label:Label
var current_label:Label
var weather_label:Label
var schedule_label:Label
var date_grid:GridContainer
var buttons:Dictionary={}
var claims:Dictionary={}
var mobile:bool=false
var shown_year:int=2027
var shown_month:int=1
var last_minute:String=""
var last_layout:String=""
var prior_control:bool=false
var safe_get:Callable
var open_guard:Callable
var opening:Callable
var closing:Callable
var schedule_get:Callable
var eyes:Callable
var open_count:int=0
var close_count:int=0
var tap_count:int=0
var cancel_count:int=0
var show_clock:bool=true
func install(parent:Control,actual_climate:Object,is_mobile:bool,safe_provider:Callable,can_open:Callable,on_open:Callable,on_close:Callable,other_modal:Callable,actual_schedule:Callable=Callable())->void:
 assert(actual_climate.has_method("sample") and actual_climate.get("clock")!=null)
 overlay=parent;source=actual_climate;mobile=is_mobile;safe_get=safe_provider;open_guard=can_open;opening=on_open;closing=on_close;eyes=other_modal;schedule_get=actual_schedule;process_priority=500
 clock_button=make_button("",CLOCK_WIDTH,HIT,open_calendar);clock_button.name="S0Clock";clock_button.tooltip_text="Calendar / current weather (F3)"
 clock_button.add_theme_font_size_override("font_size",18)
 for state in ["normal","hover","pressed","focus","disabled"]:clock_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
 clock_button.add_theme_color_override("font_color",Color(.95,.98,.95));clock_button.add_theme_color_override("font_outline_color",Color(.03,.06,.04,.9));clock_button.add_theme_constant_override("outline_size",4)
 overlay.add_child(clock_button)
 modal=Control.new();modal.name="S0CalendarModal";overlay.add_child(modal);modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);modal.mouse_filter=Control.MOUSE_FILTER_STOP
 var shade:=ColorRect.new();shade.color=Color(.025,.055,.04,.86);modal.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_STOP
 panel=PanelContainer.new();panel.name="S0CalendarPanel";modal.add_child(panel)
 var sty:=StyleBoxFlat.new();sty.bg_color=Color("#1b3026");sty.border_color=Color("#799488");sty.set_border_width_all(1);sty.set_corner_radius_all(12);sty.content_margin_left=18;sty.content_margin_right=18;sty.content_margin_top=12;sty.content_margin_bottom=12;panel.add_theme_stylebox_override("panel",sty)
 body=VBoxContainer.new();body.add_theme_constant_override("separation",8);panel.add_child(body)
 var header:=HBoxContainer.new();body.add_child(header)
 var title:=label("CALENDAR  /  WEATHER",23);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
 buttons.close=make_button("Close",100,HIT,close_calendar);header.add_child(buttons.close)
 current_label=label("",18);body.add_child(current_label)
 var row:=HBoxContainer.new();body.add_child(row)
 buttons.prev=make_button("‹",HIT,HIT,func():navigate(-1));row.add_child(buttons.prev)
 month_label=label("",24);month_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;month_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(month_label)
 buttons.today=make_button("Today",100,HIT,jump_today);row.add_child(buttons.today)
 buttons.next=make_button("›",HIT,HIT,func():navigate(1));row.add_child(buttons.next)
 var scroll:=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body.add_child(scroll)
 var inner:=VBoxContainer.new();inner.size_flags_horizontal=Control.SIZE_EXPAND_FILL;inner.add_theme_constant_override("separation",12);scroll.add_child(inner)
 date_grid=GridContainer.new();date_grid.columns=7;date_grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;date_grid.add_theme_constant_override("h_separation",4);date_grid.add_theme_constant_override("v_separation",4);inner.add_child(date_grid)
 weather_label=label("",18);weather_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;inner.add_child(weather_label)
 schedule_label=label("",17);schedule_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;inner.add_child(schedule_label);schedule_label.hide()
 modal.hide();layout();refresh(true)
 get_viewport().size_changed.connect(layout)
func make_button(txt:String,w:float,h:float,cb:Callable)->Button:
 var b:=Button.new();b.text=txt;b.custom_minimum_size=Vector2(w,h);b.focus_mode=Control.FOCUS_NONE;b.add_theme_font_size_override("font_size",18);b.pressed.connect(cb)
 if mobile:b.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return b
func label(txt:String,sz:int)->Label:
 var l:=Label.new();l.text=txt;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color(.91,.96,.93));l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func layout()->void:
 if not is_instance_valid(overlay):return
 var v:=get_viewport().get_visible_rect();var e:Dictionary=safe_get.call() if safe_get.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.}
 var valid:=Rect2(v.position+Vector2(e.left,e.top),v.size-Vector2(e.left+e.right,e.top+e.bottom))
 clock_button.position=valid.position;clock_button.size=Vector2(CLOCK_WIDTH,HIT)
 var width:=minf(760.,valid.size.x-16.);var height:=minf(680.,valid.size.y-16.)
 panel.position=valid.get_center()-Vector2(width,height)*.5;panel.size=Vector2(width,height)
 last_layout=str(v)+str(e)
func date()->Dictionary:return source.get("clock").calendar()
func refresh(force:bool=false)->void:
 var d:=date();var stamp:String="%d-%d-%d %s"%[d.year,d.month,d.day,source.get("clock").clock_label()]
 if not force and stamp==last_minute:return
 var day_changed:bool=not last_minute.begins_with("%d-%d-%d "%[d.year,d.month,d.day]);last_minute=stamp
 clock_button.text="%s · %s %d"%[source.get("clock").clock_label(),ABBREV[int(d.weekday)],d.day]
 current_label.text=source.get("clock").calendar_label()
 if not modal.visible:return
 var s:Dictionary=source.sample()
 if s.has("source_year") and s.has("temperature_c"):
  var bearing:String="calm" if not bool(s.get("wind_direction_valid",true)) else "%.0f°"%float(s.wind_from_direction_deg)
  weather_label.text="CURRENT IN-GAME WEATHER · HISTORICAL REPLAY %d (not a forecast)\n%.1f °C   humidity %.0f%%   cloud %.0f%%\nRain %.2f mm/h · wind %.1f m/s from %s · gust %.1f m/s\nSolar %.0f W/m² · %s"%[s.source_year,s.temperature_c,s.relative_humidity_pct,s.cloud_cover_pct,s.rain_mm_per_hr,s.wind_speed_mps,bearing,s.gust_mps,s.solar_wm2,str(s.get("source","historical source unavailable"))]
 else:weather_label.text="Current historical weather unavailable"
 if day_changed or force:build_grid()
func days_in_month(y:int,m:int)->int:
 var next_y:int=y+1 if m==12 else y;var next_m:int=1 if m==12 else m+1
 var a:int=Time.get_unix_time_from_datetime_dict({"year":y,"month":m,"day":1,"hour":0,"minute":0,"second":0})
 var b:int=Time.get_unix_time_from_datetime_dict({"year":next_y,"month":next_m,"day":1,"hour":0,"minute":0,"second":0})
 return int((b-a)/86400.)
func build_grid()->void:
 for n in date_grid.get_children():date_grid.remove_child(n);n.queue_free()
 month_label.text="%s %d"%[Clock.MONTH_NAMES[shown_month],shown_year]
 for a in ABBREV:
  var h:=label(a,17);h.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;h.size_flags_horizontal=Control.SIZE_EXPAND_FILL;date_grid.add_child(h)
 var begin:int=Time.get_unix_time_from_datetime_dict({"year":shown_year,"month":shown_month,"day":1,"hour":0,"minute":0,"second":0})
 var offset:int=int(Time.get_datetime_dict_from_unix_time(begin).weekday)
 var now:=date();var total:=days_in_month(shown_year,shown_month)
 for i in range(42):
  var day:int=i-offset+1;var l:=label(str(day) if day>=1 and day<=total else "",19)
  l.custom_minimum_size.y=32.;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  if day==int(now.day) and shown_month==int(now.month) and shown_year==int(now.year):
   var highlight:=StyleBoxFlat.new();highlight.bg_color=Color("#44765c");highlight.set_corner_radius_all(5);l.add_theme_stylebox_override("normal",highlight);l.add_theme_color_override("font_color",Color.WHITE);l.text="[ %d ]"%day
  date_grid.add_child(l)
 schedule_label.hide()
 if schedule_get.is_valid():
  var real_schedule:Variant=schedule_get.call(shown_year,shown_month)
  if real_schedule is Array and not real_schedule.is_empty():
   var lines:Array[String]=[]
   for item in real_schedule:lines.append(str(item))
   schedule_label.text="CROP SCHEDULE\n"+"\n".join(lines);schedule_label.show()
func navigate(delta:int)->void:
 if not modal.visible:return
 var m:int=shown_month+delta;var y:int=shown_year
 if m<1:m=12;y-=1
 if m>12:m=1;y+=1
 if y<1900 or y>2300:return
 shown_year=y;shown_month=m;build_grid()
func jump_today()->void:
 var d:=date();shown_year=int(d.year);shown_month=int(d.month);build_grid()
func open_calendar()->void:
 if modal.visible or (open_guard.is_valid() and not bool(open_guard.call())):return
 claims.clear();opening.call();modal.show();open_count+=1;jump_today();refresh(true);clock_button.hide();layout()
func close_calendar()->void:
 if not modal.visible:return
 claims.clear();modal.hide();close_count+=1;closing.call();clock_button.visible=show_clock and (not eyes.is_valid() or not bool(eyes.call()))
func target(p:Vector2)->Button:
 if modal.visible:
  for b in buttons.values():
   if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(p):return b
 elif clock_button.is_visible_in_tree() and clock_button.get_global_rect().has_point(p):return clock_button
 return null
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:claims.clear()
func _input(ev:InputEvent)->void:
 if not is_instance_valid(modal):return
 if ev is InputEventKey and ev.pressed and not ev.echo:
  var key:int=ev.physical_keycode if ev.physical_keycode!=KEY_NONE else ev.keycode
  if key==KEY_F3 and (modal.visible or not open_guard.is_valid() or bool(open_guard.call())):
   if modal.visible:close_calendar()
   else:open_calendar()
   get_viewport().set_input_as_handled();return
  if modal.visible and key==KEY_ESCAPE:close_calendar();get_viewport().set_input_as_handled();return
  # Do not let shortcuts open competing modals while this calendar owns input.
  if modal.visible:get_viewport().set_input_as_handled();return
 if not mobile:return
 if ev is InputEventScreenTouch:
  if ev.pressed:
   var b:=target(ev.position)
   if b:
    var valid:bool=true
    for c in claims.values():
     if c.button==b and c.valid:valid=false
    claims[ev.index]={"button":b,"valid":valid};get_viewport().set_input_as_handled()
   elif modal.visible:
    # ScrollContainer may receive touch/mouse emulation, gameplay is disabled.
    # Track non-button fingers, prevent release leaking if calendar closes.
    claims[ev.index]={"button":null,"valid":false}
  elif claims.has(ev.index):
   var c:Dictionary=claims[ev.index];claims.erase(ev.index);var b:Button=c.button
   if b:
    if c.valid and not ev.canceled and b.is_visible_in_tree() and b.get_global_rect().has_point(ev.position):tap_count+=1;b.pressed.emit()
    else:cancel_count+=1
    get_viewport().set_input_as_handled()
  elif modal.visible:get_viewport().set_input_as_handled()
 elif ev is InputEventScreenDrag and claims.has(ev.index):
  var c:Dictionary=claims[ev.index];var b:Button=c.button
  if b:
   if not b.get_global_rect().has_point(ev.position):c.valid=false
   get_viewport().set_input_as_handled()
func _process(_dt:float)->void:
 if not is_instance_valid(modal):return
 var e:Dictionary=safe_get.call() if safe_get.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.}
 if str(get_viewport().get_visible_rect())+str(e)!=last_layout:layout()
 if modal.visible and is_instance_valid(world) and is_instance_valid(world.immersive_r2):world.immersive_r2.root.hide()
 clock_button.visible=show_clock and not modal.visible and (not eyes.is_valid() or not bool(eyes.call()))
 refresh()
func install_estate(estate:Node)->void:
 world=estate
 install(estate.overlay_root,estate.climate,estate.use_mobile_hud(),func():return estate.mobile84.safe_edges if is_instance_valid(estate.mobile84) else {"left":16.,"right":16.,"top":16.,"bottom":16.},func():return estate.player.control_enabled and not estate.map_ui.visible and not estate.pause_ui.visible and not estate.shortcuts89.menu_panel.visible,func():prior_control=estate.player.control_enabled;estate.shortcuts89.release_actions();estate.player.set_control(false);Input.mouse_mode=Input.MOUSE_MODE_VISIBLE,func():estate.shortcuts89.release_actions();estate.player.set_control(prior_control),func():return estate.map_ui.visible or estate.pause_ui.visible or estate.shortcuts89.menu_panel.visible)
 # User-hidden HUD can still access calendar from the real Pause menu, but this
 # wrapper only installs the world control; root should add Pause affordance.
func metrics()->Dictionary:return {"open_count":open_count,"close_count":close_count,"touch_actions":tap_count,"canceled_touches":cancel_count,"active_claims":claims.size(),"physical_android":OS.has_feature("android")}
