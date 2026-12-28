extends Node
const Clock=preload("res://sim_world_clock_s0.gd")
const Needs=preload("res://player_needs_state.gd")
const Hud=preload("res://sim_life_status_hud_s5.gd")
var vp:SubViewport
var h:Hud
var model:Needs
var clock:Clock
var control:bool=true
var other:bool=false
var mobile:bool=false
var safe:Dictionary={}
var clock_area:Rect2
var proof:Array=[]
func _ready()->void:call_deferred("run")
func frames(n:int=7)->void:
 for i in range(n):await get_tree().process_frame
func touch(id:int,p:Vector2,down:bool,canceled:bool=false)->void:
 var e:=InputEventScreenTouch.new();e.index=id;e.position=p;e.pressed=down;e.canceled=canceled;vp.push_input(e,true)
func tap(b:Button)->void:
 var p:=b.get_global_rect().get_center()
 if mobile:touch(8,p,true);await frames(2);touch(8,p,false)
 else:
  var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;vp.push_input(m,true)
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=true;vp.push_input(e,true);await frames(2);e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=false;vp.push_input(e,true)
 await frames()
func key(k:int)->void:
 var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;vp.push_input(e,true);await frames(2);e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;vp.push_input(e,true);await frames()
func run()->void:
 for spec in [[Vector2i(1280,720),false],[Vector2i(1600,720),true],[Vector2i(1280,720),true]]:
  mobile=bool(spec[1]);safe={"left":76.,"right":108.,"top":30.,"bottom":24.} if mobile else {"left":16.,"right":16.,"top":16.,"bottom":16.};control=true;other=false
  vp=SubViewport.new();vp.size=spec[0];vp.disable_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;add_child(vp)
  var overlay:=Control.new();vp.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  clock=Clock.new();model=Needs.new();assert(model.reset_at(0.))
  clock_area=Rect2(Vector2(safe.left,safe.top),Vector2(186.,76.));h=Hud.new();vp.add_child(h);assert(h.install(overlay,model,mobile,func():return safe,func():return control and not other,func():control=false,func():control=true,func():return other,func():return clock_area));await frames(15)
  var v:=vp.get_visible_rect();var inset:=Rect2(v.position+Vector2(safe.left,safe.top),v.size-Vector2(safe.left+safe.right,safe.top+safe.bottom));var hit:=h.cluster.get_global_rect();assert(inset.grow(1.).encloses(hit) and not hit.intersects(clock_area) and hit.size.y>=70.)
  if mobile:assert(hit.end.x<=inset.end.x-3.*76.)
  var painted:float=0.
  for r in h.painted_regions():painted+=r.get_area();assert(inset.encloses(r))
  assert(painted/v.get_area()*100.<.35)
  var prior:Dictionary=model.snapshot()
  if mobile:
   var p:=hit.get_center();touch(2,p,true);touch(2,p,false,true);await frames();assert(not h.modal.visible and h.cancel_count==1)
  await tap(h.cluster);assert(h.modal.visible and not control and not h.cluster.visible and h.open_count==1)
  assert(inset.grow(1.).encloses(h.panel.get_global_rect()) and inset.grow(1.).encloses(h.close_button.get_global_rect()))
  var actual:Dictionary=model.stats()
  for id in Hud.FIELDS:assert(is_equal_approx(h.gauges[id].value,float(actual[id])) and h.value_labels[id].text=="%.1f%%"%actual[id])
  assert(model.snapshot()==prior and h.stamina_note.text.contains("Distinct"))
  await key(KEY_F3);await key(KEY_F4);assert(h.modal.visible and not control)
  await tap(h.close_button);assert(not h.modal.visible and control and h.claims.is_empty() and h.close_count==1)
  other=true;await frames();assert(not h.cluster.visible);await key(KEY_F5);assert(h.open_count==1)
  other=false;await frames();assert(h.cluster.visible);await key(KEY_F5);assert(h.modal.visible and not control);await key(KEY_ESCAPE);assert(not h.modal.visible and control and h.close_count==2)
  # Only actual shared S0 receipt mutates model. UI reads exact resulting stats.
  var ledger:Dictionary={"food_g":{},"water_ml":{},"stations":{},"action_reservations":{}}
  var receipt:Dictionary=clock.advance_game_seconds(21600.);assert(model.consume_clock_receipt(receipt,{"activity":"farm_heavy"},ledger).ok)
  var after:Dictionary=model.snapshot();h.refresh(true);assert(h.stats_snapshot==model.stats() and h.visible_warning() and model.snapshot()==after)
  h.warnings_only=true;h.refresh(true);assert(h.painted_regions().size()==2,"expected hunger+fatigue warnings only")
  await key(KEY_F5);assert(h.modal.visible);for id in Hud.FIELDS:assert(is_equal_approx(h.gauges[id].value,float(model.stats()[id])))
  await key(KEY_ESCAPE);assert(control and model.snapshot()==after)
  proof.append({"logical_view":str(v),"mobile_synthetic":mobile,"cluster_hit":str(hit),"painted_area_pct":100.*painted/v.get_area(),"actual_hunger":model.stats().hunger,"actual_fatigue":model.stats().fatigue,"actual_hygiene":model.stats().hygiene,"actual_stamina":model.stats().stamina,"warning_glyphs":h.painted_regions().size(),"safe_nonoverlap":true,"read_only":true,"other_modal_guard":true,"metrics":h.metrics()})
  vp.queue_free();await frames(10)
 print("S5_LIFE_STATUS_ACTUAL_PASS ",proof)
 get_tree().quit()
