extends Node3D
class_name KitchenStationsS4
## Isolated actual house station adapter: raycast targets on existing source
## furniture, no altered walls/facade/furniture collision. Modal exists only
## during interaction; shared S0 clock and S4 goods ledger are injected.
const Interaction=preload("res://kitchen_station_interactable_s4.gd")
const Visuals=preload("res://kitchen_station_visuals_s4.gd")
const WORLD_ACTIONS:Array[String]=["forward","back","left","right","run","jump","interact","equip_toggle","equip_next","drop_equipped","vehicle_view","estate_map_a89","vehicle_engine"]
var house:HouseA15Builder
var actor:EstatePlayer
var model:SimKitchenJobsS4
var visuals:Node3D
var stations:Dictionary={}
var definitions:Dictionary={}
var layer:CanvasLayer
var modal:PanelContainer
var body:VBoxContainer
var action_bar:HBoxContainer
var title_label:Label
var status_label:Label
var source_option:OptionButton
var item_option:OptionButton
var destination_option:OptionButton
var quantity:SpinBox
var transfer_button:Button
var recipe_buttons:Dictionary={}
var active_station:String=""
var prior_control:bool=false
var prior_mouse_mode:int=0
var message_text:String=""
var elapsed:float=0.
var initial_collision_proof:Dictionary={}
var outcomes:Array[Dictionary]=[]
var owns_job_ticks:bool=true
var last_job_signature:String=""
signal modal_opened(id:String)
signal modal_closed
func definition(id:String,title:String,pos:Vector3,size:Vector3,zone:String="",dest:Array=[])->Dictionary:
 return {"id":id,"title":title,"position":pos,"size":size,"zone":zone,"destinations":dest}
func collision_records()->Dictionary:
 var result:Dictionary={}
 for n in house.find_children("*","CollisionShape3D",true,false):
  if not n.shape:continue
  result[str(n.get_instance_id())]=str(n.shape.get_instance_id())+":"+str(n.global_transform)+":"+str(n.disabled)
 return result
func install(h:HouseA15Builder,p:EstatePlayer,processor:SimKitchenJobsS4,local_job_scheduler:bool=true)->Dictionary:
 house=h;actor=p;model=processor;owns_job_ticks=local_job_scheduler;assert(get_parent()==house and actor and model.ledger and model.clock)
 initial_collision_proof=collision_records();var f:=house.floor_y+.015
 visuals=Visuals.new();visuals.name="PhysicalKitchenWorkObjectsS4";add_child(visuals);var visual_proof:Dictionary=visuals.build(h,processor)
 var stove_top:float=visual_proof.actual_stove_top_y;var shelves:Array=visual_proof.rack_shelf_y
 # Target plating lies on the accessible face or actual work surface, not in
 # source appliance collider. All positions are in canonical house plan m.
 var rows:Array=[
  definition("kitchen-dry","Kitchen dry cabinet",house.at(7.685,11.32,f+.75),Vector3(.075,.30,.24),"kitchen-dry",["kitchen-prep","house-carried"]),
  definition("kitchen-fridge","Kitchen refrigerator",house.at(10.19,9.875,f+1.28),Vector3(.16,.38,.08),"kitchen-fridge",["kitchen-prep","bakery-prep","house-carried"]),
  definition("kitchen-prep","Kitchen prep board",house.at(7.64,11.46,f+.96),Vector3(.10,.20,.25),"kitchen-prep",["house-carried"]),
  definition("kitchen-stove","Stove and pot",house.at(9.95,12.365,stove_top+.085),Vector3(.40,.19,.08)),
  definition("kitchen-output","Kitchen serving dishes",house.at(7.64,11.97,f+.97),Vector3(.10,.22,.24),"kitchen-output",["house-carried"]),
  definition("bakery-rack","Bakery ingredient rack",house.at(11.16,12.30,float(shelves[1])+.12),Vector3(.08,.26,.46),"bakery-rack",["bakery-prep","house-carried"]),
  definition("bakery-prep","Bakery preparation storage",house.at(12.35,9.77,f+.98),Vector3(.25,.18,.10),"bakery-prep",["house-carried"]),
  definition("bakery-mixer","Stand mixer",house.at(11.14,9.74,f+1.19),Vector3(.28,.26,.09)),
  definition("bakery-bench","Pastry bench and proof bowl",house.at(12.02,9.77,f+1.05),Vector3(.27,.22,.09)),
  definition("bakery-oven","Bakery oven",house.at(13.24,10.69,f+1.06),Vector3(.32,.29,.08)),
  definition("bakery-output","Bakery finished roll tray",house.at(11.16,12.30,float(shelves[3])+.05),Vector3(.08,.18,.44),"bakery-output",["house-carried"])]
 for d in rows:
  var n:=Interaction.new();n.name=d.id;add_child(n);n.position=d.position;n.configure(d.id,d.title,d.size,Callable(self,"open_station"));stations[d.id]=n;definitions[d.id]=d
 var after:=collision_records();for id in initial_collision_proof:assert(after.get(id)==initial_collision_proof[id],"original collision altered")
 assert(after.size()==initial_collision_proof.size()+stations.size())
 build_modal();return {"station_count":stations.size(),"existing_collision_count":initial_collision_proof.size(),"added_thin_interaction_targets":stations.size(),"original_collision_shapes_and_transforms_unchanged":true,"visuals":visual_proof,"actual_source_layout":definitions.duplicate(true),"no_a55_change":true,"owns_job_ticks":owns_job_ticks,"shared_ledger_attached":true}
func build_modal()->void:
 layer=CanvasLayer.new();layer.layer=65;add_child(layer)
 var backdrop:=Control.new();backdrop.name="StationModalInputShield";backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);backdrop.mouse_filter=Control.MOUSE_FILTER_STOP;layer.add_child(backdrop)
 var center:=CenterContainer.new();center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);center.mouse_filter=Control.MOUSE_FILTER_IGNORE;layer.add_child(center)
 modal=PanelContainer.new();modal.custom_minimum_size=Vector2(590,480);modal.mouse_filter=Control.MOUSE_FILTER_STOP;center.add_child(modal)
 var style:=StyleBoxFlat.new();style.bg_color=Color(.035,.075,.058,.97);style.border_color=Color("#768b7e");style.set_border_width_all(1);style.set_corner_radius_all(12);style.content_margin_left=22;style.content_margin_right=22;style.content_margin_top=16;style.content_margin_bottom=16;modal.add_theme_stylebox_override("panel",style)
 var column:=VBoxContainer.new();column.add_theme_constant_override("separation",10);modal.add_child(column)
 var header:=HBoxContainer.new();column.add_child(header);title_label=Label.new();title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;title_label.add_theme_font_size_override("font_size",23);header.add_child(title_label)
 var close:=Button.new();close.name="CloseStation";close.text="Close";close.custom_minimum_size=Vector2(86,54);header.add_child(close);close.pressed.connect(close_station)
 var scroll:=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.custom_minimum_size=Vector2(550,280);column.add_child(scroll)
 body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",8);scroll.add_child(body)
 action_bar=HBoxContainer.new();action_bar.add_theme_constant_override("separation",8);column.add_child(action_bar)
 status_label=Label.new();status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status_label.custom_minimum_size=Vector2(0,52);column.add_child(status_label)
 modal.hide();layer.hide()
func add_text(t:String)->Label:
 var l:=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(l);return l
func clear_body()->void:
 for n in body.get_children():body.remove_child(n);n.queue_free()
 for n in action_bar.get_children():action_bar.remove_child(n);n.queue_free()
 recipe_buttons={};source_option=null;item_option=null;destination_option=null;quantity=null;transfer_button=null
func open_station(id:String)->void:
 if not definitions.has(id) or not active_station.is_empty():return
 active_station=id;prior_control=actor.control_enabled;prior_mouse_mode=Input.mouse_mode;release_world_actions();actor.set_control(false);Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 title_label.text=definitions[id].title;message_text="";layer.show();modal.show();rebuild_modal();modal_opened.emit(id)
func close_station()->void:
 if active_station.is_empty():return
 release_world_actions();modal.hide();layer.hide();active_station="";actor.set_control(prior_control);Input.mouse_mode=prior_mouse_mode;modal_closed.emit()
func modal_active()->bool:return not active_station.is_empty()
func zone_text(zone:String)->String:
 var s:Dictionary=model.ledger.stats(zone);var lines:Array[String]=[]
 for id in s.quantities:lines.append("%s: %d %s"%[str(id).replace("-"," "),int(s.quantities[id]),str(model.ledger.catalog[id].unit)])
 return "%s  |  %.2f / %.2f kg  •  %.2f / %.2f L\n%s"%[zone,int(s.mass_mg)/1000000.,int(s.capacity_mg)/1000000.,int(s.volume_ul)/1000000.,int(s.capacity_ul)/1000000.,"  •  ".join(lines) if not lines.is_empty() else "Empty"]
func add_option(name:String)->OptionButton:
 var o:=OptionButton.new();o.name=name;o.custom_minimum_size=Vector2(0,48);body.add_child(o);return o
func source_id(o:OptionButton)->String:return str(o.get_item_metadata(o.selected)) if is_instance_valid(o) and o.selected>=0 else ""
func job_signature()->String:
 var d:Dictionary=model.jobs.get(active_station,{})
 return str(d.get("tx",""))+":"+str(d.get("status","idle"))+(":"+str(model.ledger.transactions.size())+":"+str(model.fixture_energy_wh)+":"+str(model.reserved_wh) if str(definitions.get(active_station,{}).get("zone","")).is_empty() else "")
func rebuild_modal()->void:
 last_job_signature=job_signature();clear_body();var d:Dictionary=definitions[active_station]
 if not str(d.zone).is_empty():
  add_text(zone_text(d.zone))
  source_option=add_option("SourceZone");source_option.add_item(d.zone);source_option.set_item_metadata(0,d.zone)
  if d.zone!="kitchen-output" and d.zone!="bakery-output":source_option.add_item("house-carried");source_option.set_item_metadata(1,"house-carried")
  item_option=add_option("SourceItem");destination_option=add_option("DestinationZone")
  quantity=SpinBox.new();quantity.name="QuantityBaseUnits";quantity.min_value=1.;quantity.max_value=1.;quantity.step=1.;quantity.value=1.;quantity.custom_minimum_size=Vector2(205,54);quantity.prefix="Qty";action_bar.add_child(quantity)
  transfer_button=Button.new();transfer_button.name="TransferMeasuredGoods";transfer_button.text="Transfer";transfer_button.custom_minimum_size=Vector2(0,54);transfer_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;action_bar.add_child(transfer_button)
  source_option.item_selected.connect(func(_i):refresh_choices());item_option.item_selected.connect(func(_i):refresh_qty());transfer_button.pressed.connect(do_transfer);refresh_choices()
 else:
  var recipes:=model.recipes_for(active_station);var progress:Dictionary=model.progress(active_station)
  for r in recipes:
   var gui:Array[String]=[]
   for id in r.ingredients:gui.append("%s %d %s (%d available)"%[str(id).replace("-"," "),int(r.ingredients[id]),str(model.ledger.catalog[id].unit),model.ledger.stock(r.input_zone,id)])
   add_text("%s\nNeeds: %s\nTime %.1f game min  |  %d Wh fixture energy"%[r.title,", ".join(gui),float(r.duration_game_s)/60.,int(r.energy_wh)])
   var readiness:Dictionary=model.availability(active_station,r.id)
   var b:=Button.new();b.name="Recipe_"+str(r.id);b.text=r.title if readiness.ok else r.title+" · unavailable";b.custom_minimum_size=Vector2(0,54);b.disabled=not readiness.ok;body.add_child(b);recipe_buttons[r.id]=b;b.pressed.connect(func():start_recipe(r.id))
   if not readiness.ok:add_text(str(readiness.reason))
  if recipes.is_empty():add_text("No compatible recipes")
  if progress.running:
   if str(progress.status)=="finish-blocked":
    var retry:=Button.new();retry.name="RetryBlockedCraft";retry.text="Retry completion";retry.custom_minimum_size=Vector2(0,54);retry.size_flags_horizontal=Control.SIZE_EXPAND_FILL;action_bar.add_child(retry);retry.pressed.connect(func():resolve_job(true))
   var cancel:=Button.new();cancel.name="ReturnReservedIngredients";cancel.text="Retry ingredient return" if str(progress.status)=="refund-blocked" else "Cancel and return ingredients";cancel.custom_minimum_size=Vector2(0,54);cancel.size_flags_horizontal=Control.SIZE_EXPAND_FILL;action_bar.add_child(cancel);cancel.pressed.connect(func():resolve_job(false))
 update_status()
func refresh_choices()->void:
 var source:=source_id(source_option);var d:Dictionary=definitions[active_station];item_option.clear();destination_option.clear()
 if source.is_empty():return
 for id in model.ledger.catalog:
  if model.ledger.stock(source,id)<=0:continue
  var name:String="%s (%d %s)"%[str(id).replace("-"," "),model.ledger.stock(source,id),str(model.ledger.catalog[id].unit)];item_option.add_item(name);item_option.set_item_metadata(item_option.item_count-1,id)
 var options:Array=[d.zone] if source=="house-carried" else d.destinations
 for to in options:
  if to==source:continue
  destination_option.add_item(to);destination_option.set_item_metadata(destination_option.item_count-1,to)
 refresh_qty()
func refresh_qty()->void:
 if not is_instance_valid(quantity):return
 var source:=source_id(source_option);var id:=source_id(item_option);var available:int=0 if source.is_empty() or id.is_empty() else model.ledger.stock(source,id)-model.reserved_by_zone(source,id)
 quantity.suffix="" if id.is_empty() else str(model.ledger.catalog[id].unit);quantity.max_value=maxi(1,available);quantity.value=minf(quantity.value,float(quantity.max_value));transfer_button.disabled=available<=0 or destination_option.item_count==0
func do_transfer()->void:
 var source:=source_id(source_option);var id:=source_id(item_option);var destination:=source_id(destination_option);var count:int=int(quantity.value)
 var result:=model.transfer(source,destination,id,count);outcomes.append(result);message_text="Transferred %d %s of %s"%[count,model.ledger.catalog[id].unit,id] if result.ok else str(result.reason);rebuild_modal();visuals.refresh()
func start_recipe(id:String)->void:
 var result:=model.start(active_station,id);outcomes.append(result);message_text="Started. Ingredients reserved; output only after actual game time." if result.ok else str(result.reason);rebuild_modal();visuals.refresh()
func resolve_job(retry:bool)->void:
 var result:Dictionary=model.retry(active_station) if retry else model.cancel(active_station);outcomes.append(result);message_text="Appliance operation completed or reserved ingredients returned." if result.ok else str(result.reason);rebuild_modal();visuals.refresh()
func update_status()->void:
 if active_station.is_empty():return
 var p:=model.progress(active_station);var text:="Fixture energy available: %d Wh"%(model.fixture_energy_wh-model.reserved_wh)
 if p.running:
  text+="  |  %s  %.0f%%  •  %d game seconds left"%[p.recipe_id,float(p.fraction)*100.,p.remaining_game_s]
  if str(p.status)!="running":text+="\nBlocked: "+str(p.blocked_reason)+". Ingredients remain in the private station reserve."
 if not message_text.is_empty():text+="\n"+message_text
 status_label.text=text
func apply_job_receipts(results:Array[Dictionary])->void:
 if not results.is_empty():
  for receipt in results:outcomes.append(receipt)
  var r:Dictionary=results[-1];var detail:Dictionary=r.result
  message_text="Finished "+str(r.recipe_id) if detail.ok else str(detail.reason)
  visuals.refresh()
  if not active_station.is_empty():rebuild_modal()
func _process(dt:float)->void:
 if not model:return
 if owns_job_ticks:apply_job_receipts(model.update())
 elapsed+=dt
 if elapsed>.20:
  elapsed=0.;visuals.refresh()
  # Root clock/receipt pipeline may complete jobs while this modal is open.
  if not active_station.is_empty() and job_signature()!=last_job_signature:
   message_text="Appliance state updated by shared world clock.";rebuild_modal()
  update_status()
func release_world_actions()->void:
 for name in WORLD_ACTIONS:
  if InputMap.has_action(name):Input.action_release(name)
func _input(event:InputEvent)->void:
 # The host disables global shortcut router and hides the world HUD while
 # this modal owns input. Consume key presses/releases including rebinding;
 # retain numeric SpinBox text entry only (digits, editing, clipboard).
 if active_station.is_empty() or not event is InputEventKey:return
 var k:=event as InputEventKey
 for name in WORLD_ACTIONS:
  if InputMap.has_action(name) and k.is_action(name):Input.action_release(name)
 var physical:Key=k.physical_keycode if k.physical_keycode!=KEY_NONE else k.keycode
 if physical==KEY_ESCAPE:
  if k.pressed and not k.echo:close_station()
  get_viewport().set_input_as_handled();return
 if is_instance_valid(quantity) and quantity.get_line_edit().has_focus():
  var numeric:bool=(k.unicode>=48 and k.unicode<=57) or physical in [KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_KP_0,KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_7,KEY_KP_8,KEY_KP_9,KEY_BACKSPACE,KEY_DELETE,KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END,KEY_ENTER,KEY_KP_ENTER]
  var clipboard:bool=(k.ctrl_pressed or k.meta_pressed) and physical in [KEY_A,KEY_C,KEY_V,KEY_X]
  if numeric or clipboard:return
 get_viewport().set_input_as_handled()
