extends Node3D
# Source estate station adapter. No second clock or second inventory. It
# accepts the same authoritative S0 receipt used by kitchen/farm/weather.
const Target=preload("res://needs_station_interactable_s5.gd")
const Bridge=preload("res://sim_prepared_meal_bridge_s4.gd")
var house:HouseA15Builder
var actor:EstatePlayer
var bridge:RefCounted
var definitions:Dictionary={}
var targets:Dictionary={}
var active_station:String=""
var layer:CanvasLayer
var panel:PanelContainer
var content:VBoxContainer
var title:Label
var feedback:Label
var actions:VBoxContainer
var close_button:Button
var start_button:Button
var cancel_button:Button
var sleep_now_button:Button
var quantities:Dictionary={}
var prior_control:bool
var prior_mouse:int
var sleep_advance:Callable
var last_result:Dictionary={}
var initial_collision:Dictionary={}
signal sleep_skip_requested(seconds:float)
func physical_collision()->Dictionary:
 var out:Dictionary={}
 for n in house.find_children("*","CollisionShape3D",true,false):
  if not n.shape:continue
  out[str(n.get_instance_id())]=str(n.shape.get_instance_id())+":"+str(n.global_transform)+":"+str(n.disabled)
 return out
func source_row(id:String)->Dictionary:
 for r in house.plan.furniture:
  if r.id==id:return r
 return {}
func utility_schema(house_water_ml:int)->Dictionary:
 # Caller must supply the canonical actual water inventory, not fixture amount
 # invented by the world adapter. Pure S5 proof uses explicit QA source charge.
 return {"food_g":{},"water_ml":{"house_tank":house_water_ml},"stations":{"main_table":{"kind":"table","usable":true,"reserved_by":""},"main_bed":{"kind":"bed","usable":true,"reserved_by":""},"house_shower":{"kind":"shower","usable":true,"reserved_by":"","flow_ml_per_min":7000,"water_source":"house_tank"}},"action_reservations":{}}
func install(h:HouseA15Builder,p:EstatePlayer,b:RefCounted)->Dictionary:
 house=h;actor=p;bridge=b;assert(get_parent()==house and bridge.goods and bridge.clock and bridge.needs)
 initial_collision=physical_collision()
 var table:Dictionary=source_row("dining-table");var bed:Dictionary=source_row("master-bed");var shower:Dictionary=source_row("bath-shower");assert(not table.is_empty() and not bed.is_empty() and not shower.is_empty())
 var f:float=house.floor_y+.015
 # Use true source surfaces: table west edge, bed foot, exposed shower valve.
 # The target is millimetres outside modeled furniture and does not replace it.
 var rows:Array=[
  {"id":"main_table","source_id":table.id,"room":table.room,"kind":"table","title":"Dining table","pos":house.at(float(table.x)-float(table.w)/2.-.035,float(table.z),f+float(table.h)+.02),"size":Vector3(.045,.08,.22)},
  {"id":"main_bed","source_id":bed.id,"room":bed.room,"kind":"bed","title":"Master bed","pos":house.at(float(bed.x),float(bed.z)+float(bed.d)/2.+.035,f+float(bed.h)*.74),"size":Vector3(.28,.18,.045)},
  {"id":"house_shower","source_id":shower.id,"room":shower.room,"kind":"shower","title":"Shared bathroom shower","pos":house.at(float(shower.x)+float(shower.w)*.38,float(shower.z)-float(shower.d)*.40+.035,f+1.15),"size":Vector3(.10,.22,.055)}]
 for r in rows:
  var n:=Target.new();n.name=r.id;add_child(n);n.position=r.pos;n.setup(r.id,r.title,r.size,Callable(self,"offer_station"));targets[r.id]=n;definitions[r.id]=r
 var after:=physical_collision()
 for id in initial_collision:assert(after.get(id)==initial_collision[id],"original collision altered")
 assert(after.size()==initial_collision.size()+targets.size())
 build_panel();return {"source_layout":definitions.duplicate(true),"original_collision_count":initial_collision.size(),"added_thin_ray_targets":targets.size(),"original_collision_unchanged":true}
func room_contains(id:String)->bool:
 var local:Vector3=house.to_local(actor.global_position);var pos:=Vector2(local.x+7.5,local.z+9.)
 if absf(local.y-house.floor_y)>.65:return false
 for r in house.plan.rooms:
  if r.id!=id:continue
  for rr in r.rects:
   if Rect2(float(rr[0]),float(rr[1]),float(rr[2]),float(rr[3])).has_point(pos):return true
 return false
func actual_reach(id:String)->bool:
 if not targets.has(id) or not is_instance_valid(actor) or not actor.is_inside_tree() or not is_instance_valid(actor.head):return false
 var n:Node3D=targets[id];if not room_contains(definitions[id].room):return false
 var d:=n.global_position-actor.global_position
 if Vector2(d.x,d.z).length()>1.75 or absf(d.y)>2.1:return false
 var q:=PhysicsRayQueryParameters3D.create(actor.head.global_position,n.global_position,1,[actor.get_rid()]);q.collide_with_areas=false
 var hit:Dictionary=actor.get_world_3d().direct_space_state.intersect_ray(q)
 return not hit.is_empty() and hit.get("collider")==n.target_body
func offer_station(id:String)->bool:
 if not active_station.is_empty() or not actual_reach(id) or not bridge.is_synced() or bridge.clock.paused:return false
 active_station=id;prior_control=actor.control_enabled;prior_mouse=Input.mouse_mode;actor.set_control(false);Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;title.text=definitions[id].title;feedback.text="";layer.show();panel.show();refresh_actions();return true
func build_panel()->void:
 layer=CanvasLayer.new();layer.layer=66;add_child(layer)
 var center:=CenterContainer.new();center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);center.mouse_filter=Control.MOUSE_FILTER_IGNORE;layer.add_child(center)
 panel=PanelContainer.new();panel.custom_minimum_size=Vector2(340,0);center.add_child(panel);content=VBoxContainer.new();content.add_theme_constant_override("separation",8);panel.add_child(content)
 title=Label.new();title.add_theme_font_size_override("font_size",20);content.add_child(title)
 actions=VBoxContainer.new();content.add_child(actions);feedback=Label.new();feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;content.add_child(feedback)
 close_button=Button.new();close_button.text="Close";close_button.custom_minimum_size.y=44;close_button.pressed.connect(close_station);content.add_child(close_button);layer.hide()
func action_active()->bool:return not bridge.meal.is_empty() or not bridge.needs.action.is_empty()
func refresh_actions()->void:
 for n in actions.get_children():actions.remove_child(n);n.queue_free()
 quantities.clear();start_button=null;cancel_button=null;sleep_now_button=null
 if action_active():
  cancel_button=Button.new();cancel_button.text="Cancel action";cancel_button.custom_minimum_size.y=44;cancel_button.pressed.connect(cancel_action);actions.add_child(cancel_button)
  if not bridge.needs.action.is_empty() and bridge.needs.action.kind=="sleep":
   sleep_now_button=Button.new();sleep_now_button.text="Sleep until rested (advance world)";sleep_now_button.custom_minimum_size.y=44;sleep_now_button.pressed.connect(request_sleep_advance);actions.add_child(sleep_now_button)
  close_button.disabled=true;return
 close_button.disabled=false
 var kind:String=definitions[active_station].kind
 if kind=="table":
  for item in preload("res://sim_prepared_nutrition_s4.gd").EDIBLE_PREPARED:
   var stock:int=bridge.goods.stock("house-carried",item);if stock<=0:continue
   var row:=HBoxContainer.new();actions.add_child(row);var label:=Label.new();label.text=item+" ("+bridge.goods.catalog[item].unit+")";label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(label)
   var q:=SpinBox.new();q.min_value=0;q.max_value=mini(stock,1500 if item!="bread-roll" else 20);q.step=1;q.value=0;q.custom_minimum_size.x=100;row.add_child(q);quantities[item]=q
  start_button=Button.new();start_button.text="Eat selected food";start_button.disabled=quantities.is_empty();start_button.pressed.connect(start_selected_meal)
 elif kind=="bed":start_button=Button.new();start_button.text="Sleep 8 hours";start_button.pressed.connect(func():start_nonmeal("sleep",480.))
 else:start_button=Button.new();start_button.text="Shower (6 minutes)";start_button.pressed.connect(func():start_nonmeal("shower",6.))
 start_button.custom_minimum_size.y=44;actions.add_child(start_button)
func result(r:Dictionary)->Dictionary:
 last_result=r.duplicate(true);feedback.text="Action started" if r.ok else str(r.get("reason","Action unavailable"));if not active_station.is_empty():refresh_actions()
 return r
func start_selected_meal()->Dictionary:
 var items:Dictionary={}
 for item in quantities:
  var q:int=int(quantities[item].value);if q>0:items[item]=q
 return start_meal(items)
func start_meal(items:Dictionary)->Dictionary:
 if active_station!="main_table" or not actual_reach(active_station):return result({"ok":false,"reason":"Actual dining table not in reach"})
 return result(bridge.start_prepared_meal({"station_id":active_station,"actor_in_reach":true,"from_zone":"house-carried","duration_game_seconds":480},items))
func start_nonmeal(kind:String,duration:float)->Dictionary:
 if kind not in ["sleep","shower"] or active_station!=("main_bed" if kind=="sleep" else "house_shower") or not actual_reach(active_station):return result({"ok":false,"reason":"Actual station not in reach"})
 return result(bridge.request_nonmeal(kind,{"station_id":active_station,"actor_in_reach":true,"duration_game_minutes":duration}))
func request_sleep_advance()->void:
 if active_station!="main_bed" or not actual_reach(active_station) or bridge.needs.action.is_empty() or bridge.needs.action.kind!="sleep":return
 var remain:float=(float(bridge.needs.action.end)-float(bridge.needs.minute))*60.;if remain>0.:sleep_skip_requested.emit(remain)
func cancel_action()->Dictionary:
 var r:Dictionary
 if not bridge.meal.is_empty():r=bridge.cancel_meal()
 elif not bridge.needs.action.is_empty():r=bridge.needs.cancel_action(float(bridge.needs.minute),bridge.utility_ledger)
 else:r={"ok":false,"reason":"No action"}
 return result(r)
func close_station()->void:
 if active_station.is_empty() or action_active():return
 layer.hide();active_station="";actor.set_control(prior_control);Input.mouse_mode=prior_mouse
func consume_receipt(receipt:Dictionary,activity:String,paused:bool)->Dictionary:
 # Caller invokes once per authoritative S1/S0 receipt. Never advance clock here.
 var ctx:Dictionary={"activity":activity,"paused":paused,"meal_actor_in_reach":actual_reach("main_table") if not bridge.meal.is_empty() else false}
 var old:bool=action_active()
 if not bridge.needs.action.is_empty() and not actual_reach(str(bridge.needs.action.station_id)) and int(receipt.elapsed_game_ms)>0:
  # Reach failure cancels before applying the elapsed interval, refunds unused
  # reserved water, then ordinary time progresses once.
  var r:Dictionary=bridge.needs.cancel_action(float(bridge.needs.minute),bridge.utility_ledger);if not r.ok:return r
 var r:Dictionary=bridge.advance_shared_receipt(receipt,ctx)
 if not active_station.is_empty() and old and not action_active():feedback.text="Action ended";refresh_actions()
 return r
