extends Node
const Adapter=preload("res://sim_world_climate_adapter_s1.gd")
const CalendarHud=preload("res://sim_calendar_hud_s0.gd")
var c:Adapter
var hud:CalendarHud
var player_control:bool=true
var other_modal:bool=false
var opened:int=0
var closed:int=0
var safe:Dictionary={"left":76.,"right":108.,"top":30.,"bottom":24.}
func _ready()->void:
 c=Adapter.new();assert(c.initialize({"version":1,"absolute_minute":600.,"seed":149217}))
 var layer:=Control.new();add_child(layer);layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud=CalendarHud.new();add_child(hud)
 hud.install(layer,c,true,func():return safe,func():return player_control and not other_modal,func():opened+=1;player_control=false,func():closed+=1;player_control=true,func():return other_modal)
 call_deferred("run")
func frames(n:int=5)->void:
 for i in range(n):await get_tree().process_frame
func touch(id:int,p:Vector2,down:bool,canceled:bool=false)->void:
 var e:=InputEventScreenTouch.new();e.index=id;e.position=p;e.pressed=down;e.canceled=canceled;get_viewport().push_input(e,true)
func tap(b:Button,id:int=9)->void:
 assert(b.is_visible_in_tree());var p:=b.get_global_rect().get_center();touch(id,p,true);await frames(2);touch(id,p,false);await frames()
func key(k:int)->void:
 var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;get_viewport().push_input(e,true);await frames(2);e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;get_viewport().push_input(e,true);await frames()
func run()->void:
 await frames(15)
 assert(hud.clock_button.text=="10:00 · Jum 1",hud.clock_button.text)
 var receipt:Dictionary=c.state();var now_sample:Dictionary=c.sample()
 await tap(hud.clock_button);assert(hud.modal.visible and not player_control and opened==1)
 assert(hud.current_label.text==c.clock.calendar_label() and hud.weather_label.text.contains(str(now_sample.source_year)) and hud.weather_label.text.contains("not a forecast") and not hud.schedule_label.visible)
 var viewport:=get_viewport().get_visible_rect();var valid:=Rect2(viewport.position+Vector2(safe.left,safe.top),viewport.size-Vector2(safe.left+safe.right,safe.top+safe.bottom))
 assert(valid.grow(1.).encloses(hud.panel.get_global_rect()),str(hud.panel.get_global_rect()))
 for b in hud.buttons.values():assert(valid.grow(1.).encloses(b.get_global_rect()) and b.size.x>=70. and b.size.y>=70.,str(b.get_global_rect()))
 assert(hud.shown_year==2027 and hud.shown_month==1 and hud.days_in_month(2028,2)==29 and hud.days_in_month(2027,2)==28)
 await tap(hud.buttons.prev);assert(hud.shown_year==2026 and hud.shown_month==12)
 await tap(hud.buttons.next);assert(hud.shown_year==2027 and hud.shown_month==1)
 await tap(hud.buttons.next);assert(hud.shown_month==2)
 await tap(hud.buttons.today);assert(hud.shown_month==1)
 var p:Vector2=hud.buttons.next.get_global_rect().get_center();touch(5,p,true);touch(5,p,false,true);await frames();assert(hud.shown_month==1)
 touch(5,p,true);var d:=InputEventScreenDrag.new();d.index=5;d.position=valid.get_center();d.relative=d.position-p;get_viewport().push_input(d,true);touch(5,d.position,false);await frames();assert(hud.shown_month==1)
 assert(c.state()==receipt,"calendar inspection changed actual simulation state")
 await tap(hud.buttons.close);assert(not hud.modal.visible and player_control and closed==1 and hud.claims.is_empty())
 await key(KEY_F3);assert(hud.modal.visible and not player_control and opened==2)
 await key(KEY_ESCAPE);assert(not hud.modal.visible and player_control and closed==2)
 other_modal=true;await frames();assert(not hud.clock_button.visible);await key(KEY_F3);assert(opened==2 and not hud.modal.visible)
 other_modal=false;await frames();assert(hud.clock_button.visible)
 c.advance(6.);await frames();assert(hud.clock_button.text=="10:01 · Jum 1")
 print("S0_CALENDAR_HUD_ACTUAL_PASS ",{"clock_actual":hud.clock_button.text,"weather_source_year":now_sample.source_year,"no_fake_forecast":true,"calendar_rollover_and_leap":true,"read_only":true,"safe_rect":str(valid),"touch_hit_sizes":hud.buttons.close.size,"metrics":hud.metrics(),"physical_android":false})
 get_tree().quit()
