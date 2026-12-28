extends Node
class_name SimGoodsShopHudS4
## Testable candidate only. All stock, price, capacity and transaction writes use
## the one canonical director.goods ledger. No UI production or free stock.
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const HIT:=76.
var goods:Ledger
var overlay:Control
var world:Node
var pause_entry:Button
var return_to_pause:bool=false
var operation_guard:Callable
var allow_storage_transfer:bool=true
var sale_sources:Array[String]=[]
var delivery_destinations:Array[String]=[]
var quantity_group:HBoxContainer
var action_group:HBoxContainer
var mobile:bool
var shop_zone:String
var public_zones:Array[String]=[]
var zone_categories:Dictionary={} # optional per-zone allowed item categories from physical station adapter
var source_index:int=0
var dest_index:int=0
var mode:String="buy"
var selected:String=""
var qty:int=0
var step:int=1
var shown_revision:int=-1
var action_serial:int=0
var busy:bool=false
var modal:Control
var panel:PanelContainer
var scroll:ScrollContainer
var rows:VBoxContainer
var header:Label
var zone_summary:Label
var quantity_label:Label
var quote_label:Label
var feedback:Label
var source_btn:Button
var dest_btn:Button
var buttons:Dictionary={}
var item_buttons:Dictionary={}
var claims:Dictionary={}
var safe_get:Callable
var eligible:Callable
var on_open:Callable
var on_close:Callable
var last_layout:String=""
var prior_control:bool=false
var actual_actions:int=0
var rejected_actions:int=0
var cancelled_taps:int=0
var result:Dictionary={}
func install(parent:Control,ledger:Ledger,shop_id:String,zones:Array[String],is_mobile:bool,safe_provider:Callable,can_open:Callable,showing:Callable,closing:Callable,category_rules:Dictionary={})->bool:
 if ledger==null or not ledger.zones.has(shop_id) or ledger._private_zone(shop_id):return false
 for z in zones:
  if z!=shop_id and ledger.zones.has(z) and not ledger._private_zone(z) and not public_zones.has(z):public_zones.append(z)
 if public_zones.is_empty():return false
 sale_sources=public_zones.duplicate();delivery_destinations=public_zones.duplicate()
 goods=ledger;overlay=parent;shop_zone=shop_id;zone_categories=category_rules.duplicate(true);mobile=is_mobile;safe_get=safe_provider;eligible=can_open;on_open=showing;on_close=closing;process_priority=550;dest_index=1 if public_zones.size()>1 else 0
 modal=Control.new();modal.name="S4GoodsModal";overlay.add_child(modal);modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);modal.mouse_filter=Control.MOUSE_FILTER_STOP
 var shade:=ColorRect.new();shade.color=Color(.025,.055,.04,.89);modal.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_STOP
 panel=PanelContainer.new();panel.name="S4GoodsPanel";modal.add_child(panel)
 var style:=StyleBoxFlat.new();style.bg_color=Color("#1b3026");style.border_color=Color("#799488");style.set_border_width_all(1);style.set_corner_radius_all(10);style.content_margin_left=14;style.content_margin_right=14;style.content_margin_top=10;style.content_margin_bottom=10;panel.add_theme_stylebox_override("panel",style)
 var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",5);panel.add_child(stack)
 var top:=HBoxContainer.new();stack.add_child(top);header=label("",22);header.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;top.add_child(header)
 buttons.close=button("Close",92,HIT,close_panel);top.add_child(buttons.close)
 var tabs:=HBoxContainer.new();stack.add_child(tabs)
 for m in ["buy","sell","storage"]:
  var b:=button(str(m).capitalize(),100,HIT,func():choose_mode(m));b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;tabs.add_child(b);buttons[m]=b
 var zones_row:=HBoxContainer.new();stack.add_child(zones_row)
 source_btn=button("",120,HIT,func():cycle_source());source_btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL;zones_row.add_child(source_btn)
 dest_btn=button("",120,HIT,func():cycle_destination());dest_btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL;zones_row.add_child(dest_btn)
 zone_summary=label("",16);zone_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(zone_summary)
 scroll=ScrollContainer.new();scroll.custom_minimum_size.y=84.;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;stack.add_child(scroll)
 rows=VBoxContainer.new();rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;rows.add_theme_constant_override("separation",4);scroll.add_child(rows)
 quote_label=label("",17);quote_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(quote_label)
 var quantity_row:=HBoxContainer.new();quantity_group=quantity_row;stack.add_child(quantity_row)
 buttons.minus=button("−",76,HIT,func():change_qty(-step));quantity_row.add_child(buttons.minus)
 quantity_label=label("0",19);quantity_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;quantity_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;quantity_row.add_child(quantity_label)
 buttons.plus=button("+",76,HIT,func():change_qty(step));quantity_row.add_child(buttons.plus)
 buttons.step=button("Step",108,HIT,cycle_step);quantity_row.add_child(buttons.step)
 buttons.max=button("Max",80,HIT,func():set_qty(maximum(selected)));quantity_row.add_child(buttons.max)
 var action_row:=HBoxContainer.new();action_group=action_row;stack.add_child(action_row)
 feedback=label("",16);feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;feedback.size_flags_horizontal=Control.SIZE_EXPAND_FILL;action_row.add_child(feedback)
 buttons.commit=button("Buy",132,HIT,execute_selected);action_row.add_child(buttons.commit)
 modal.hide();layout();get_viewport().size_changed.connect(layout);return true
func label(txt:String,sz:int)->Label:
 var l:=Label.new();l.text=txt;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color(.92,.96,.93));l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func button(txt:String,w:float,h:float,cb:Callable)->Button:
 var b:=Button.new();b.text=txt;b.custom_minimum_size=Vector2(w,h);b.focus_mode=Control.FOCUS_NONE;b.add_theme_font_size_override("font_size",18);b.pressed.connect(cb)
 if mobile:b.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return b
func label_zone(id:String)->String:return str(goods.zones[id].get("label",id.replace("_"," ").capitalize()))
func label_item(id:String)->String:return str(goods.catalog[id].get("label",id.replace("_"," ").capitalize()))
func rupiah(amount:int)->String:
 var raw:=str(amount);var out:=""
 for i in range(raw.length()):
  if i>0 and (raw.length()-i)%3==0:out+="."
  out+=raw[i]
 return "Rp "+out
func amount(item:String,n:int)->String:
 var u:String=str(goods.catalog.get(item,{}).get("unit",""));return "%d %s"%[n,u] if not u.is_empty() else str(n)
func from_zone()->String:return shop_zone if mode=="buy" else public_zones[source_index]
func to_zone()->String:return shop_zone if mode=="sell" else public_zones[dest_index] if mode=="storage" else public_zones[dest_index]
func layout()->void:
 if not is_instance_valid(modal):return
 var v:=get_viewport().get_visible_rect();var e:Dictionary=safe_get.call() if safe_get.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.};var valid:=Rect2(v.position+Vector2(e.left,e.top),v.size-Vector2(e.left+e.right,e.top+e.bottom))
 var w:=minf(800.,valid.size.x-12.);var h:=minf(690.,valid.size.y-12.);panel.position=valid.get_center()-Vector2(w,h)*.5;panel.size=Vector2(w,h);last_layout=str(v)+str(e)
func eligible_lots(zone:String,item:String)->int:
 # Exact FIFO prefix: canonical S4._take sorts by timestamp then lot ID. A
 # nontradable/seed reservation blocks sale of all later same-item lots too.
 var batches:Array=goods.lots.get(zone,[]).duplicate()
 batches.sort_custom(func(a,b):return int(a.created_game_s)<int(b.created_game_s) or (int(a.created_game_s)==int(b.created_game_s) and str(a.lot_id)<str(b.lot_id)))
 var total:int=0
 for b in batches:
  if b.item_id!=item:continue
  if not bool(b.get("tradable",true)):break
  total+=int(b.qty_base)
 return total
func available(item:String)->int:
 if not goods.catalog.has(item):return 0
 var d:Dictionary=goods.catalog[item]
 if mode=="buy" and (int(d.buy_idr)<=0 or not bool(d.get("buy_allowed",true))):return 0
 if mode=="sell" and (int(d.sell_idr)<=0 or not bool(d.get("sale_allowed",true))):return 0
 if mode!="storage" and not destination_allows(item):return 0
 # Reserved bags cannot be purchased/sold; storage displays them accurately and
 # only permits transfer between explicitly configured non-private locations.
 return goods.stock(from_zone(),item) if mode=="storage" else eligible_lots(from_zone(),item)
func destination_allows(item:String)->bool:
 var allowed:Array=zone_categories.get(to_zone(),[])
 return allowed.is_empty() or str(goods.catalog.get(item,{}).get("category","")) in allowed
@warning_ignore("integer_division")
func by_capacity(item:String,destination:String)->int:
 var stat:Dictionary=goods.stats(destination);var d:Dictionary=goods.catalog[item];var cap:int=Ledger.MAX_QTY
 for pair in [["mass_mg","capacity_mg"],["volume_ul","capacity_ul"]]:
  var factor:int=int(d.mass_mg if pair[0]=="mass_mg" else d.volume_ul)
  if factor>0:cap=mini(cap,maxi(0,int(stat[pair[1]])-int(stat[pair[0]]))/factor)
 return maxi(0,cap)
func cost(item:String,count:int)->int:
 var d:Dictionary=goods.catalog[item]
 return 0 if mode=="storage" else goods._unit_money(int(d.buy_idr if mode=="buy" else d.sell_idr),count,int(d.price_basis),mode=="buy")
@warning_ignore("integer_division")
func maximum(item:String)->int:
 if not goods.catalog.has(item) or from_zone()==to_zone() or not destination_allows(item) or (mode=="storage" and not allow_storage_transfer):return 0
 var max_q:int=mini(mini(available(item),Ledger.MAX_QTY),by_capacity(item,to_zone()))
 if mode=="storage":return max_q
 var max_money:int=goods.cash_idr if mode=="buy" else Ledger.LIMIT-goods.cash_idr
 var lo:int=0;var hi:int=max_q
 while lo<hi:
  var mid:int=(lo+hi+1)/2
  if cost(item,mid)<=max_money:lo=mid
  else:hi=mid-1
 return lo
func quote(item:String,count:int)->Dictionary:
 # Read-only preview. Canonical ledger integer rounding and exact live capacities.
 if not goods.catalog.has(item):return {"ok":false,"reason":"Unknown item"}
 if mode=="storage" and not allow_storage_transfer:return {"ok":false,"reason":"Remote storage is inspection only"}
 var mx:int=maximum(item);var total:int=cost(item,maxi(0,mini(count,Ledger.MAX_QTY)));var reason:String=""
 if count<=0:reason="Choose a quantity"
 elif count>mx:reason="Exceeds available stock, destination capacity or funds"
 elif mode=="sell" and total<=0:reason="Sale value rounds to zero; choose more"
 return {"ok":reason.is_empty(),"reason":reason,"mode":mode,"from":from_zone(),"to":to_zone(),"item_id":item,"qty_base":count,"maximum":mx,"available":available(item),"total_idr":total,"cash_after_idr":goods.cash_idr-total if mode=="buy" else goods.cash_idr+total,"revision":goods.transactions.size()}
func capacity_text(zone:String)->String:
 var s:Dictionary=goods.stats(zone)
 return "%s · %.2f/%.2f kg · %.2f/%.2f L"%[label_zone(zone),float(s.mass_mg)/1000000.,float(s.capacity_mg)/1000000.,float(s.volume_ul)/1000000.,float(s.capacity_ul)/1000000.]
func open_panel(initial:String="buy")->bool:
 if modal.visible:return false
 if not eligible.is_valid() or not bool(eligible.call()):return false
 on_open.call();modal.show();claims.clear();choose_mode(initial);return true
func close_panel()->void:
 if not modal.visible:return
 claims.clear();modal.hide();on_close.call()
func choose_mode(m:String)->void:
 if not m in ["buy","sell","storage"]:return
 mode=m;selected="";qty=0;step=1;feedback.text=""
 if mode=="sell" and not public_zones[source_index] in sale_sources:source_index=public_zones.find(sale_sources[0])
 if mode=="buy" and not public_zones[dest_index] in delivery_destinations:dest_index=public_zones.find(delivery_destinations[0])
 refresh_rows()
func cycle_source()->void:
 if mode=="buy":return
 var choices:Array[String]=sale_sources if mode=="sell" else public_zones
 source_index=public_zones.find(choices[(choices.find(public_zones[source_index])+1)%choices.size()]);selected="";qty=0;refresh_rows()
func cycle_destination()->void:
 if mode=="sell":return
 var choices:Array[String]=delivery_destinations if mode=="buy" else public_zones
 dest_index=public_zones.find(choices[(choices.find(public_zones[dest_index])+1)%choices.size()]);selected="";qty=0;refresh_rows()
func refresh_rows()->void:
 shown_revision=goods.transactions.size();header.text="FARM GOODS  ·  "+rupiah(goods.cash_idr)
 source_btn.text="From: "+label_zone(from_zone())+("  ›" if mode!="buy" else "");source_btn.disabled=mode=="buy" or (mode=="sell" and sale_sources.size()==1)
 dest_btn.text="To: "+label_zone(to_zone())+("  ›" if mode!="sell" else "");dest_btn.disabled=mode=="sell" or (mode=="buy" and delivery_destinations.size()==1)
 var read_only:bool=mode=="storage" and not allow_storage_transfer
 dest_btn.visible=not read_only;quantity_group.visible=not read_only;action_group.visible=not read_only
 zone_summary.text=capacity_text(from_zone()) if read_only else capacity_text(from_zone())+"\n"+capacity_text(to_zone())
 if mode!="storage":zone_summary.text+="\nSimulation prices · Merchant order/dispatch abstraction (no physical transport)"
 for k in ["buy","sell","storage"]:buttons[k].disabled=k==mode
 for c in rows.get_children():rows.remove_child(c);c.queue_free()
 item_buttons.clear();var ids:Array=goods.catalog.keys();ids.sort()
 for id in ids:
  var item:String=str(id);var n:int=available(item)
  if n<=0:continue
  var d:Dictionary=goods.catalog[item];var total:int=goods.stock(from_zone(),item);var suffix:String=""
  if mode!="storage":suffix=" · "+rupiah(int(d.buy_idr if mode=="buy" else d.sell_idr))+" / "+amount(item,int(d.price_basis))
  if total>n:suffix+=" · "+amount(item,total-n)+" reserved"
  if mode=="storage" and eligible_lots(from_zone(),item)<total:suffix+=" · reserved lot(s)"
  var b:=button(label_item(item)+" · "+amount(item,n)+suffix,0,64,func():select_item(item));b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;b.tooltip_text=b.text;rows.add_child(b);item_buttons[item]=b
 if not item_buttons.has(selected):selected="";qty=0
 if item_buttons.is_empty():rows.add_child(label("No eligible stock in this location.",17))
 update_quote()
func select_item(id:String)->void:
 if not item_buttons.has(id):return
 selected=id;step=mini(int(goods.catalog[id].price_basis),Ledger.MAX_QTY);qty=mini(step,maximum(id));feedback.text="";shown_revision=goods.transactions.size();update_quote()
func cycle_step()->void:
 if selected.is_empty():return
 var basis:int=int(goods.catalog[selected].price_basis);var steps:Array[int]=[1]
 if basis>100:steps.append(100)
 if basis>1:steps.append(basis)
 step=steps[(steps.find(step)+1)%steps.size()];update_quote()
func change_qty(delta:int)->void:set_qty(qty+delta)
func set_qty(n:int)->void:
 qty=clampi(n,0,maximum(selected));update_quote()
func update_quote()->void:
 for id in item_buttons:item_buttons[id].modulate=Color(.74,1.,.81) if id==selected else Color.WHITE
 buttons.commit.text=mode.capitalize() if mode!="storage" else "Transfer"
 if selected.is_empty():
  quote_label.text="Choose an item to view exact quantity and total.";quantity_label.text="0";buttons.commit.disabled=true
  for k in ["minus","plus","max","step"]:buttons[k].disabled=true
  return
 if mode=="storage" and not allow_storage_transfer:
  quote_label.text=label_item(selected)+" · "+amount(selected,goods.stock(from_zone(),selected))+"\nRemote storage is inspection only. Transfer goods at physical stations.";buttons.commit.disabled=true;return
 var mx:int=maximum(selected);qty=clampi(qty,0,mx);quantity_label.text=amount(selected,qty);buttons.step.text="Step "+str(step);buttons.minus.disabled=qty<=0;buttons.plus.disabled=qty>=mx;buttons.max.disabled=mx<=0;buttons.step.disabled=mx<=0
 var msg:String="%s · max %s"%[label_item(selected),amount(selected,mx)]
 if mode!="storage":
  var total:int=cost(selected,qty);msg+=" · "+rupiah(total)+" · after "+rupiah(goods.cash_idr-total if mode=="buy" else goods.cash_idr+total)
 if mx==0:
  if from_zone()==to_zone():msg+="\nChoose different source and destination."
  elif not destination_allows(selected):msg+="\nDestination does not accept this category."
  elif by_capacity(selected,to_zone())==0:msg+="\nDestination full."
  elif mode=="buy":msg+="\nInsufficient funds."
  elif mode=="sell":msg+="\nCash limit or unavailable stock."
 var preview:Dictionary=quote(selected,qty)
 if qty>0 and not preview.ok:msg+="\n"+str(preview.reason)
 quote_label.text=msg;buttons.commit.disabled=not preview.ok or busy
func transaction_id()->String:
 var id:String=""
 while id.is_empty() or goods.transactions.has(id):
  action_serial+=1;id="ui:s4:%d:%d"%[goods.transactions.size(),action_serial]
 return id
func execute_selected()->void:
 if busy or selected.is_empty() or not modal.visible or qty<=0 or (mode=="storage" and not allow_storage_transfer):return
 if operation_guard.is_valid() and not bool(operation_guard.call()):feedback.text="Station unavailable.";return
 if shown_revision!=goods.transactions.size():feedback.text="Stock changed. Review current quantities.";refresh_rows();return
 var preview:Dictionary=quote(selected,qty)
 if not preview.ok:rejected_actions+=1;feedback.text=str(preview.reason);refresh_rows();return
 busy=true;var id:=transaction_id();var item:=selected;var n:=qty;var expected:int=int(preview.total_idr)
 if mode=="buy":result=goods.buy(id,from_zone(),to_zone(),item,n)
 elif mode=="sell":result=goods.sell(id,from_zone(),to_zone(),item,n)
 else:result=goods.transfer(id,from_zone(),to_zone(),item,n)
 busy=false
 if bool(result.get("ok",false)):
  actual_actions+=1
  if mode!="storage":assert(int(result.details.total_idr)==expected)
  feedback.text="Done · "+amount(item,n)
 else:rejected_actions+=1;feedback.text=str(result.get("reason","Transaction rejected"))
 qty=0;refresh_rows()
func current_buttons()->Array:
 var all:Array=buttons.values();all.append(source_btn);all.append(dest_btn);all.append_array(item_buttons.values());return all
func target(p:Vector2)->Button:
 for b in current_buttons():
  if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree() or not b.get_global_rect().has_point(p):continue
  if rows.is_ancestor_of(b) and not scroll.get_global_rect().has_point(p):continue
  return b
 return null
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:claims.clear()
func _input(e:InputEvent)->void:
 if not is_instance_valid(modal):return
 if e is InputEventKey and e.pressed and not e.echo:
  var k:int=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
  if k==KEY_F4 and (modal.visible or (eligible.is_valid() and bool(eligible.call()))):
   if modal.visible:close_panel()
   else:open_panel()
   get_viewport().set_input_as_handled();return
  if modal.visible:
   if k==KEY_ESCAPE:close_panel()
   get_viewport().set_input_as_handled();return
 if mobile and not modal.visible and is_instance_valid(pause_entry):
  if e is InputEventScreenTouch:
   if e.pressed and pause_entry.is_visible_in_tree() and not pause_entry.disabled and pause_entry.get_global_rect().has_point(e.position):
    claims[e.index]={"button":pause_entry,"valid":true,"scroll":false,"origin":e.position};get_viewport().set_input_as_handled();return
   if not e.pressed and claims.has(e.index):
    var claim:Dictionary=claims[e.index];claims.erase(e.index)
    if claim.valid and not e.canceled and pause_entry.is_visible_in_tree() and pause_entry.get_global_rect().has_point(e.position):pause_entry.pressed.emit()
    get_viewport().set_input_as_handled();return
  elif e is InputEventScreenDrag and claims.has(e.index):
   var claim:Dictionary=claims[e.index]
   if e.position.distance_to(claim.origin)>10.:claim.valid=false
   get_viewport().set_input_as_handled();return
 if not modal.visible or not mobile:return
 if e is InputEventScreenTouch:
  if e.pressed:
   var b:=target(e.position);var ok:bool=b!=null;var in_scroll:bool=scroll.get_global_rect().has_point(e.position)
   for c in claims.values():
    if c.button==b and c.valid:ok=false
   claims[e.index]={"button":b,"valid":ok,"scroll":in_scroll,"origin":e.position};get_viewport().set_input_as_handled()
  elif claims.has(e.index):
   var c:Dictionary=claims[e.index];claims.erase(e.index);var b:Button=c.button
   if b and c.valid and not e.canceled and is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(e.position):b.pressed.emit()
   elif b:cancelled_taps+=1
   get_viewport().set_input_as_handled()
  else:get_viewport().set_input_as_handled()
 elif e is InputEventScreenDrag and claims.has(e.index):
  var c:Dictionary=claims[e.index]
  if e.position.distance_to(c.origin)>10.:c.valid=false
  if c.scroll and not c.valid:scroll.scroll_vertical=clampi(scroll.scroll_vertical-roundi(e.relative.y),0,int(scroll.get_v_scroll_bar().max_value))
  get_viewport().set_input_as_handled()
func _process(_dt:float)->void:
 if not is_instance_valid(modal) or not modal.visible:return
 var e:Dictionary=safe_get.call() if safe_get.is_valid() else {"left":16.,"right":16.,"top":16.,"bottom":16.}
 if str(get_viewport().get_visible_rect())+str(e)!=last_layout:layout()
 # Do not auto-commit stale preview; refresh after explicit review on attempted
 # commit. Retain state and display a notice rather than guessing quantities.
 if goods.transactions.size()!=shown_revision and not busy and not feedback.text.begins_with("Stock changed"):
  feedback.text="Stock changed. Review quantities before confirming."
 if is_instance_valid(world) and is_instance_valid(world.immersive_r2):world.immersive_r2.root.hide()
func install_estate(estate:Node,ledger:Ledger,merchant:String,locations:Array[String],physical_guard:Callable,category_rules:Dictionary={},allow_remote_transfer:bool=false,dispatch_zones:Array[String]=["farm"],delivery_zones:Array[String]=[])->bool:
 # Root integration passes physical/context eligibility and includes calendar in
 # its central modal ownership. No hidden always-open world shortcut.
 world=estate
 operation_guard=physical_guard
 var ok:bool=install(estate.overlay_root,ledger,merchant,locations,estate.use_mobile_hud(),func():return estate.mobile84.safe_edges if is_instance_valid(estate.mobile84) else {"left":16.,"right":16.,"top":16.,"bottom":16.},func():return estate.player.control_enabled and not estate.map_ui.visible and not estate.pause_ui.visible and not estate.shortcuts89.menu_panel.visible and (not is_instance_valid(estate.calendar_hud) or not estate.calendar_hud.modal.visible) and physical_guard.is_valid() and bool(physical_guard.call()),func():prior_control=estate.player.control_enabled;estate.shortcuts89.release_actions();estate.player.set_control(false);Input.mouse_mode=Input.MOUSE_MODE_VISIBLE,func():restore_estate_control(),category_rules)
 if ok:
  allow_storage_transfer=allow_remote_transfer
  sale_sources.clear();for z in dispatch_zones:
   if public_zones.has(z):sale_sources.append(z)
  if sale_sources.is_empty():return false
  if not delivery_zones.is_empty():
   delivery_destinations.clear();for z in delivery_zones:
    if public_zones.has(z):delivery_destinations.append(z)
   if delivery_destinations.is_empty():return false
  pause_entry=button("Farm goods / storage (F4)",260.,HIT,open_from_pause);pause_entry.name="S4PauseGoods";var box:Control=estate.quality_button.get_parent();box.add_child(pause_entry);box.move_child(pause_entry,estate.shortcuts89.settings_button.get_index()+1)
  # Calendar clock hidden while this modal owns the world. Other calendar
  # protections remain intact. F4 cannot open over Calendar, map or pause.
  var cal=estate.calendar_hud
  if is_instance_valid(cal):
   var previous:Callable=cal.eyes;cal.eyes=func():return modal.visible or (previous.is_valid() and bool(previous.call()))
 return ok
func open_from_pause()->void:
 if not is_instance_valid(world) or not world.pause_ui.visible or modal.visible:return
 return_to_pause=true;world.toggle_pause()
 if not open_panel("storage"):
  return_to_pause=false;world.toggle_pause()
func restore_estate_control()->void:
 world.shortcuts89.release_actions();world.player.set_control(prior_control)
 if return_to_pause:
  return_to_pause=false
  if not world.pause_ui.visible:world.toggle_pause()
func metrics()->Dictionary:return {"actual_transactions":actual_actions,"rejected_actions":rejected_actions,"cancelled_taps":cancelled_taps,"active_claims":claims.size(),"physical_android":OS.has_feature("android")}
