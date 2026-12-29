extends Node
class_name EstateShortcutsA89
## Isolated UI/input policy. No geometry, player physics, inventory ownership or grip change.
const Bindings=preload("res://estate_bindings_a89.gd")
var profile:Bindings=Bindings.new()
var estate:Node
var actor:EstatePlayer
var inventory:EstateInventory
var menu_panel:Control
var safe_center:CenterContainer
var modal_body:VBoxContainer
var panel_kind:String=""
var auto_paused:bool=false
var capture_action:String=""
var feedback:Label
var hint:Label
var bag_button:Button
var settings_button:Button
var key_buttons:Dictionary={}
var vehicle_layout_signature:String=""
var routed:Dictionary={"escape":0,"map":0,"view":0,"bag":0,"controls":0,"release_mouse":0}
func install(world:Node,path:String)->void:
 estate=world;actor=estate.player;inventory=estate.candidate_inventory;process_priority=200
 profile.configure(path)
 var pause_box:Container=estate.quality_button.get_parent()
 settings_button=make_button("Controls / shortcuts",62.,func():open_controls())
 pause_box.add_child(settings_button);pause_box.move_child(settings_button,estate.quality_button.get_index()+2)
 if is_instance_valid(estate.mobile84):estate.mobile84.style_button(settings_button,410.,64.,20)
 # Bag button belongs to same visible tool group, preserving vehicle HUD hiding.
 bag_button=make_button("Bag",84. if estate.use_mobile_hud() else 48.,func():open_inventory())
 if estate.use_mobile_hud():
  var row:Container=estate.mobile84.tools.get_child(1);row.add_child(bag_button);estate.mobile84.style_button(bag_button,122.,84.,20);bag_button.focus_mode=Control.FOCUS_NONE
  estate.mobile84.touch_buttons.append(bag_button)
  if is_instance_valid(estate.router84):estate.router84.call("register_button",bag_button)
 else:
  var row:Container=estate.inventory_label.get_parent();row.add_child(bag_button);bag_button.text="Bag [Tab]";bag_button.custom_minimum_size.x=105.;bag_button.focus_mode=Control.FOCUS_NONE
 for b in estate.overlay_root.find_children("*","Button",true,false):
  if estate.pause_ui.is_ancestor_of(b) or estate.map_ui.is_ancestor_of(b):continue
  if b in [estate.pov_button,estate.interaction_button,bag_button] or b.text in ["Map","Pause","Equip","Next","Drop","Run","Walk","Jump"]:b.focus_mode=Control.FOCUS_NONE
 for n in estate.overlay_root.find_children("*","Label",true,false):
  if n.text.begins_with("WASD"):hint=n;break
 actor.interaction_focus_changed.connect(update_interaction_prompt)
 update_labels()
 make_modal()
func make_button(text:String,height:float,cb:Callable)->Button:
 var b:=Button.new();b.text=text;b.custom_minimum_size.y=height;b.add_theme_font_size_override("font_size",18);b.pressed.connect(cb);return b
func update_interaction_prompt(prompt:String)->void:
 if prompt.is_empty():return
 estate.interaction_button.text=prompt if estate.use_mobile_hud() else profile.text_for("interact")+"  "+prompt
func update_labels()->void:
 if is_instance_valid(hint):
  hint.text="%s/%s/%s/%s move | %s run | %s jump | %s interact | F1 controls"%[profile.text_for("forward"),profile.text_for("left"),profile.text_for("back"),profile.text_for("right"),profile.text_for("run"),profile.text_for("jump"),profile.text_for("interact")]
 if not actor.last_prompt.is_empty():update_interaction_prompt(actor.last_prompt)
 for name in key_buttons:
  if is_instance_valid(key_buttons[name]):key_buttons[name].text=profile.text_for(name)
func make_modal()->void:
 menu_panel=Control.new();menu_panel.name="ControlsAndInventory_A89";menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);estate.overlay_root.add_child(menu_panel);menu_panel.hide()
 var shade:=ColorRect.new();shade.color=Color(.025,.055,.04,.89);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);menu_panel.add_child(shade)
 safe_center=CenterContainer.new();safe_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);menu_panel.add_child(safe_center)
 var box:=PanelContainer.new();var style:=StyleBoxFlat.new();style.bg_color=Color("#20372b");style.border_color=Color("#789381");style.set_border_width_all(1);style.set_corner_radius_all(16);style.content_margin_left=22;style.content_margin_right=22;style.content_margin_top=16;style.content_margin_bottom=16;box.add_theme_stylebox_override("panel",style);safe_center.add_child(box)
 modal_body=VBoxContainer.new();modal_body.custom_minimum_size.x=680.;modal_body.add_theme_constant_override("separation",8);box.add_child(modal_body)
func apply_safe()->void:
 if not is_instance_valid(safe_center):return
 var e:Dictionary={"left":16,"right":16,"top":16,"bottom":16}
 if is_instance_valid(estate.mobile84):e=estate.mobile84.safe_edges
 safe_center.offset_left=e.left;safe_center.offset_right=-e.right;safe_center.offset_top=e.top;safe_center.offset_bottom=-e.bottom
func clear_body()->void:
 for n in modal_body.get_children():modal_body.remove_child(n);n.queue_free()
 feedback=null;key_buttons.clear();capture_action=""
func title(text:String)->void:
 var t:=Label.new();t.text=text;t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;t.add_theme_font_size_override("font_size",28);modal_body.add_child(t)
func line(text:String)->Label:
 var l:=Label.new();l.text=text;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.custom_minimum_size.x=640.;l.add_theme_font_size_override("font_size",17);modal_body.add_child(l);return l
func show_modal(kind:String)->void:
 if not is_instance_valid(menu_panel) or not actor.application_input_available() or GameplayInputGateS9.external_modal(estate):return
 if menu_panel.visible and panel_kind==kind:close_modal();return
 if menu_panel.visible:close_modal()
 if estate.map_ui.visible:estate.toggle_map()
 auto_paused=not estate.pause_ui.visible
 if auto_paused:estate.toggle_pause()
 panel_kind=kind;clear_body();apply_safe();menu_panel.show();release_actions();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func open_controls()->void:
 if not actor.application_input_available() or GameplayInputGateS9.external_modal(estate):return
 show_modal("controls")
 if not menu_panel.visible:return
 title("CONTROLS / SHORTCUTS")
 if estate.use_mobile_hud():line("Touch: drag left to move, drag right to look. Run toggles pace. Jump and tools respond to a second finger. Map / Pause / POV at top. Bag opens your actual carried items.")
 else:line("Click world to capture mouse; mouse moves camera. F2 releases cursor without pausing. ESC pauses or closes current panel. TAB opens Bag. F1 opens this guide.")
 var sc:=ScrollContainer.new();sc.custom_minimum_size=Vector2(680,350.);sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;modal_body.add_child(sc)
 var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",15);grid.add_theme_constant_override("v_separation",6);grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(grid)
 for action in profile.keys:
  var name:=Label.new();name.text=profile.LABELS[action];name.size_flags_horizontal=Control.SIZE_EXPAND_FILL;name.add_theme_font_size_override("font_size",18);grid.add_child(name)
  var b:=make_button(profile.text_for(action),46.,func():begin_capture(action));b.custom_minimum_size.x=132.;grid.add_child(b);key_buttons[action]=b
 feedback=line("Select a key to change it. Duplicate or reserved keys are rejected.")
 var actions:=HBoxContainer.new();actions.alignment=BoxContainer.ALIGNMENT_END;modal_body.add_child(actions)
 actions.add_child(make_button("Reset defaults",54.,func():profile.reset();capture_action="";update_labels();feedback.text="Defaults restored."));actions.add_child(make_button("Close",54.,close_modal))
 if not profile.last_error.is_empty():feedback.text=profile.last_error
func begin_capture(action:String)->void:
 capture_action=action;feedback.text="Press a new physical key for "+str(profile.LABELS[action])+". Esc cancels."
func open_inventory()->void:
 if not actor.application_input_available() or GameplayInputGateS9.external_modal(estate):return
 if not actor.control_enabled and not estate.pause_ui.visible and not menu_panel.visible:
  return
 if estate.tractor.has_driver() or estate.active_car()!=null or estate.active_bike()!=null:
  estate.zone_label.text="Park and exit vehicle before opening Bag.";return
 show_modal("inventory")
 if not menu_panel.visible:return
 title("BAG  /  %d OF %d"%[inventory.slots().size(),inventory.CAPACITY])
 var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",10);grid.add_theme_constant_override("v_separation",8);modal_body.add_child(grid)
 var slots:=inventory.slots()
 for i in range(inventory.CAPACITY):
  var label:=Label.new();label.custom_minimum_size=Vector2(330,48);label.add_theme_font_size_override("font_size",18)
  if i<slots.size():
   var id:String=slots[i];label.text=("%d  %s"%[i+1,str(inventory.items[id].kind).replace("_"," ")])+("  [EQUIPPED]" if id==inventory.equipped else "")
  else:label.text="%d  (empty)"%(i+1)
  grid.add_child(label)
 line("Close Bag to use Equip, Next or Drop. Item ownership is unchanged.")
 modal_body.add_child(make_button("Close",54.,close_modal))
func release_actions()->void:
 for a in profile.keys:Input.action_release(a)
func close_modal()->void:
 if not is_instance_valid(menu_panel) or not menu_panel.visible:return
 var resume:=auto_paused;menu_panel.hide();clear_body();panel_kind="";auto_paused=false
 release_actions()
 if resume and estate.pause_ui.visible:estate.toggle_pause()
func vehicle_huds()->Array:
 var result:Array=[estate.drive_ui]
 result.append_array(estate.car_controls.values());result.append_array(estate.bike_controls.values())
 return result
func sync_vehicle_labels()->void:
 var mobile:bool=estate.use_mobile_hud()
 var e:Dictionary={"left":16,"right":16,"top":16,"bottom":16}
 if is_instance_valid(estate.mobile84):e=estate.mobile84.safe_edges
 var size:Vector2=get_viewport().get_visible_rect().size
 var signature:=str(size)+str(e)
 var relayout:bool=signature!=vehicle_layout_signature;vehicle_layout_signature=signature
 for ui in vehicle_huds():
  if not is_instance_valid(ui):continue
  if relayout:
   # Keep exact existing TouchScreenButton actions; relocate only visuals inside safe edges.
   ui.drive.left.position=Vector2(e.left+4.,size.y-e.bottom-86.)
   ui.drive.right.position=Vector2(e.left+104.,size.y-e.bottom-86.)
   ui.drive.forward.position=Vector2(size.x-e.right-90.,size.y-e.bottom-180.)
   ui.drive.back.position=Vector2(size.x-e.right-90.,size.y-e.bottom-90.)
   var mid:float=(float(e.left)-float(e.right))*.5
   var row:Control=ui.start_button.get_parent()
   row.offset_left=-170.+mid;row.offset_right=170.+mid;row.offset_top=-74.-float(e.bottom);row.offset_bottom=-14.-float(e.bottom)
   ui.status.offset_left=-200.+mid;ui.status.offset_right=200.+mid;ui.status.offset_top=-170.-float(e.bottom);ui.status.offset_bottom=-135.-float(e.bottom)
  if not ui.visible_controls:continue
  var start:String="STOP ENGINE" if ui.tractor.engine_running else "IGNITION"
  ui.start_button.text=start if mobile else start+" ["+profile.text_for("vehicle_engine")+"]"
  ui.exit_button.text="EXIT" if mobile else "EXIT ["+profile.text_for("interact")+"]"
  for action in ["left","right","forward","back"]:
   var l:Label=ui.drive[action].get_child(0)
   var text:String={"left":"LEFT","right":"RIGHT","forward":"GO","back":"BRAKE" if ui.tractor in estate.bikes.values() else "REV"}[action]
   l.text=text if mobile else text+" ["+profile.text_for(action)+"]"
func _process(_dt:float)->void:
 if not is_instance_valid(estate):return
 if is_instance_valid(menu_panel) and menu_panel.visible:apply_safe()
 sync_vehicle_labels()
func consume()->void:get_viewport().set_input_as_handled()
func _input(event:InputEvent)->void:
 if not is_instance_valid(estate) or not actor.application_input_available() or GameplayInputGateS9.external_modal(estate) or not event is InputEventKey or not event.pressed or event.echo:return
 var key:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
 if is_instance_valid(menu_panel) and menu_panel.visible:
  if not capture_action.is_empty():
   if key==KEY_ESCAPE:feedback.text="Key change cancelled."
   elif profile.rebind(capture_action,key):feedback.text="Saved. "+str(profile.LABELS[capture_action])+" = "+profile.text_for(capture_action);update_labels()
   else:feedback.text=profile.last_error
   capture_action="";consume();return
  if key==KEY_ESCAPE or (key==KEY_TAB and panel_kind=="inventory") or (key==KEY_F1 and panel_kind=="controls"):close_modal();consume()
  elif key==KEY_M or key==KEY_V or key==KEY_TAB or key==KEY_F1 or key==KEY_F2:consume()
  return
 if key==KEY_ESCAPE:
  routed.escape+=1
  if estate.map_ui.visible:estate.toggle_map()
  else:estate.toggle_pause()
  release_actions();consume();return
 if key==KEY_F1:routed.controls+=1;open_controls();consume();return
 if key==KEY_TAB:routed.bag+=1;open_inventory();consume();return
 if key==KEY_F2:
  routed.release_mouse+=1;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;consume();return
 if key==profile.key_for("estate_map_a89"):
  if not estate.pause_ui.visible:routed.map+=1;estate.toggle_map();release_actions()
  consume();return
 if key==profile.key_for("vehicle_view") and actor.control_enabled and not estate.map_ui.visible and not estate.pause_ui.visible:
  routed.view+=1;estate.pov_button.pressed.emit();consume();return
 # Bypass legacy hard-coded M/V only in this candidate. Vehicles still receive
 # the configurable vehicle_view action through InputMap (not a second signal).
 if key==KEY_M or key==KEY_V:consume()
