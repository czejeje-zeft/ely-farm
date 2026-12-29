extends Node
class_name ImmersiveHudA95R2
## UI-only revision. The old HUD is retained, hidden: original callback nodes,
## inventory ownership, shortcuts and actor/vehicle input are unchanged.
const Insets=preload("res://mobile_quality_a76.gd")
const HIT:=64.0
const ICON:=40
const PATHS={
 "map":'<path d="M13 15 21 12 29 16 37 13 37 34 29 37 21 33 13 36Z M21 12V33 M29 16V37"/>',
 "view":'<path d="M10 24 Q23 10 38 24 Q23 38 10 24Z"/><circle cx="24" cy="24" r="5"/>',
 "pause":'<path d="M19 15V33 M29 15V33"/>',
 "jump":'<path d="M24 11V34 M15 20 24 11 33 20 M15 37H33"/>',
 "run":'<circle cx="29" cy="12" r="3"/><path d="M26 18 21 25 28 29 32 36 M21 25 15 34 10 34 M25 19 32 23 37 19"/>',
 "tools":'<path d="M15 17Q15 13 20 13H28Q33 13 33 17V35H15Z M19 13V10H29V13 M15 24H33 M19 27H29"/>',
 "interact":'<path d="M24 12 36 24 24 36 12 24Z M24 19V29 M19 24H29"/>'
}
var estate:Node
var actor:EstatePlayer
var old_margin:MarginContainer
var root:Control
var joy:Control
var icons:Dictionary={}
var tool_panel:PanelContainer
var tool_label:Label
var tool_buttons:Dictionary={}
var desktop_prompt:Label
var desktop_hint:Label
var context_prompt:Label
var source_buttons:Dictionary={}
var safe:Dictionary={}
var enabled_mobile:bool=false
var expanded:bool=false
var expanded_time:float=0.
var last_signature:String=""
var icon_rects:Array[Control]=[]
var current_prompt:String=""
var toast:Label
var toast_s:float=0.
class Guide extends Control:
 var actor:EstatePlayer
 var edges:Dictionary={}
 var prior:Vector2=Vector2.INF
 var prior_move:Vector2=Vector2.INF
 var prior_active:bool=false
 const RADIUS:=44.0
 func _ready()->void:mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 func base()->Vector2:return Vector2(float(edges.get("left",16))+56.,size.y-float(edges.get("bottom",16))-56.)
 func center()->Vector2:return actor.touch_origin if actor.touch_move_id!=-1 else base()
 func _process(_dt:float)->void:
  if not is_instance_valid(actor):return
  var p:=center();var active:=actor.touch_move_id!=-1
  if prior!=p or prior_move!=actor.touch_move or prior_active!=active:
   prior=p;prior_move=actor.touch_move;prior_active=active;queue_redraw()
 func _draw()->void:
  if not is_instance_valid(actor) or not actor.input_available():return
  var active:=actor.touch_move_id!=-1;var p:=center();var q:=p+actor.touch_move*42.
  draw_circle(p,RADIUS,Color(.035,.085,.06,.16 if not active else .29))
  draw_arc(p,RADIUS,0.,TAU,48,Color(.92,.96,.92,.46 if not active else .76),2.,true)
  draw_circle(q,16.,Color(.88,.94,.88,.36 if not active else .68))
func find_button(root_node:Node,text:String)->Button:
 for b in root_node.find_children("*","Button",true,false):
  if b.text==text:return b
 return null
func ancestor_margin(n:Node)->MarginContainer:
 while n and not n is MarginContainer:n=n.get_parent()
 return n as MarginContainer
func icon_texture(key:String,active:bool=false)->Texture2D:
 var fill:="#34684a" if active else "#13251d"
 var svg:String='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 48 48"><circle cx="24" cy="24" r="22" fill="%s" fill-opacity="%s" stroke="#d5e3d8" stroke-opacity="0.62" stroke-width="1.2"/><g stroke="#f2f8f2" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round" fill="none">%s</g></svg>'%[ICON,ICON,fill,"0.74" if active else "0.33",PATHS[key]]
 var image:=Image.new();assert(image.load_svg_from_string(svg)==OK);return ImageTexture.create_from_image(image)
func icon_button(key:String,desc:String,cb:Callable)->Button:
 var b:=Button.new();b.name="Immersive_"+key;b.text="";b.tooltip_text=desc;b.custom_minimum_size=Vector2(HIT,HIT);b.size=Vector2(HIT,HIT);b.focus_mode=Control.FOCUS_NONE
 b.icon=icon_texture(key);b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;b.vertical_icon_alignment=VERTICAL_ALIGNMENT_CENTER
 for state in ["normal","hover","pressed","disabled","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
 b.pressed.connect(cb);root.add_child(b);icons[key]=b;icon_rects.append(b)
 return b
func make_label(text:String,fsize:int=16)->Label:
 var l:=Label.new();l.text=text;l.add_theme_font_size_override("font_size",fsize);l.add_theme_color_override("font_color",Color(.93,.97,.94,.93));l.add_theme_color_override("font_outline_color",Color(.045,.075,.055,.88));l.add_theme_constant_override("outline_size",4);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func source_action(key:String)->void:
 if not GameplayInputGateS9.world_available(estate,actor):return
 if key not in ["map","view","pause"] and not GameplayInputGateS9.walking_available(estate,actor):return
 if key=="interact" and (current_prompt.is_empty() or not estate.interaction_button.visible):return
 var original:Button=source_buttons.get(key)
 if is_instance_valid(original) and not original.disabled:original.pressed.emit()
func install(world:Node)->void:
 estate=world;actor=estate.player;enabled_mobile=estate.use_mobile_hud();process_priority=350
 old_margin=ancestor_margin(estate.inventory_label);assert(old_margin)
 source_buttons={"map":find_button(old_margin,"Map"),"view":estate.pov_button,"pause":find_button(old_margin,"Pause"),"interact":estate.interaction_button,"equip":find_button(old_margin,"Equip"),"next":find_button(old_margin,"Next"),"drop":find_button(old_margin,"Drop"),"bag":estate.shortcuts89.bag_button}
 for b in source_buttons.values():assert(is_instance_valid(b),"Missing original connected HUD control")
 if enabled_mobile:
  source_buttons["jump"]=find_button(old_margin,"Jump");source_buttons["run"]=estate.run_button;assert(source_buttons.jump and source_buttons.run)
  estate.mobile84.new_joystick.hide()
 old_margin.hide()
 root=Control.new();root.name="ImmersiveHUD_A95R2";root.mouse_filter=Control.MOUSE_FILTER_IGNORE;estate.overlay_root.add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 estate.overlay_root.move_child(root,mini(estate.pause_ui.get_index(),estate.map_ui.get_index()))
 if enabled_mobile:
  var g:=Guide.new();g.actor=actor;root.add_child(g);joy=g
  icon_button("map","Map",func():close_tools();source_action("map"))
  icon_button("view","Switch view",func():source_action("view"))
  icon_button("pause","Pause / Controls",func():close_tools();source_action("pause"))
  icon_button("run","Toggle run / walk",func():source_action("run");refresh_run())
  icon_button("jump","Jump",func():source_action("jump"))
  icon_button("tools","Tools / Bag",toggle_tools)
  icon_button("interact","Contextual action",func():source_action("interact"))
  context_prompt=make_label("",15);context_prompt.clip_text=false;context_prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;root.add_child(context_prompt);context_prompt.hide()
  build_tools()
  if is_instance_valid(estate.router84):
   for b in icons.values():estate.router84.call("register_button",b)
   for b in tool_buttons.values():estate.router84.call("register_button",b)
 else:
  desktop_hint=make_label("F1 Controls  /  TAB Bag",14);root.add_child(desktop_hint)
  desktop_prompt=make_label("",18);root.add_child(desktop_prompt);desktop_prompt.hide()
 toast=make_label("",17);toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;toast.clip_text=true;toast.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;root.add_child(toast);toast.hide()
 actor.interaction_result.connect(func(message:String):
  if not message.is_empty():toast.text=message;toast_s=2.5;toast.show())
 actor.interaction_focus_changed.connect(func(prompt:String):current_prompt=prompt)
 current_prompt=actor.last_prompt
 get_viewport().size_changed.connect(layout);layout();update_visibility()
func refresh_run()->void:
 if icons.has("run"):icons.run.icon=icon_texture("run",actor.mobile_run)
func build_tools()->void:
 tool_panel=PanelContainer.new();tool_panel.name="OnDemandTools";root.add_child(tool_panel);tool_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var style:=StyleBoxFlat.new();style.bg_color=Color(.045,.095,.075,.88);style.border_color=Color(.59,.73,.63,.64);style.set_border_width_all(1);style.set_corner_radius_all(10);style.content_margin_left=9;style.content_margin_right=9;style.content_margin_top=8;style.content_margin_bottom=8;tool_panel.add_theme_stylebox_override("panel",style)
 var box:=VBoxContainer.new();box.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_theme_constant_override("separation",6);tool_panel.add_child(box)
 tool_label=make_label("",16);box.add_child(tool_label)
 var grid:=GridContainer.new();grid.columns=2;grid.mouse_filter=Control.MOUSE_FILTER_IGNORE;grid.add_theme_constant_override("h_separation",6);grid.add_theme_constant_override("v_separation",6);box.add_child(grid)
 for key in ["equip","next","drop","bag"]:
  var b:=Button.new();b.text=str(key).capitalize();b.custom_minimum_size=Vector2(94,48);b.focus_mode=Control.FOCUS_NONE;b.add_theme_font_size_override("font_size",16)
  b.pressed.connect(func():activate_tool(key));grid.add_child(b);tool_buttons[key]=b
 tool_panel.hide()
func activate_tool(key:String)->void:
 if not expanded or not GameplayInputGateS9.walking_available(estate,actor):return
 expanded_time=0.
 if key=="bag":close_tools();source_action("bag");return
 source_action(key)
 if key=="equip" or key=="drop":close_tools()
func toggle_tools()->void:
 if not GameplayInputGateS9.walking_available(estate,actor):return
 if expanded:close_tools()
 else:
  expanded=true;expanded_time=0.;tool_panel.show();update_tool_label()
func close_tools()->void:
 expanded=false;expanded_time=0.
 if is_instance_valid(tool_panel):tool_panel.hide()
func update_tool_label()->void:
 if not is_instance_valid(tool_label):return
 var inv:EstateInventory=estate.candidate_inventory
 var item:String="Empty hand" if inv.equipped.is_empty() else str(inv.items.get(inv.equipped,{}).get("kind",inv.equipped)).trim_suffix("_01").replace("_"," ").capitalize()
 tool_label.text="%s  |  %d/%d"%[item,inv.slots().size(),inv.CAPACITY]
func layout()->void:
 if not is_instance_valid(root):return
 var view:=get_viewport().get_visible_rect();safe={"left":16.,"right":16.,"top":16.,"bottom":16.}
 if is_instance_valid(estate.mobile84):safe=estate.mobile84.safe_edges.duplicate()
 var x0:float=safe.left;var y0:float=safe.top;var x1:float=view.end.x-safe.right;var y1:float=view.end.y-safe.bottom
 if enabled_mobile:
  joy.edges=safe.duplicate();joy.queue_redraw()
  for i in range(3):
   var id:String=["map","view","pause"][i];icons[id].position=Vector2(x1-(3-i)*HIT,y0);icons[id].size=Vector2(HIT,HIT)
  icons.run.position=Vector2(x0+116.,y1-HIT);icons.jump.position=Vector2(x1-HIT,y1-HIT);icons.tools.position=Vector2(x1-HIT,y1-2*HIT);icons.interact.position=Vector2(x1-2*HIT,y1-HIT)
  layout_context()
  tool_panel.size=Vector2(212.,142.);tool_panel.position=Vector2(x1-HIT-tool_panel.size.x-6.,maxf(y0+HIT+6.,y1-2*HIT-tool_panel.size.y-6.))
 else:
  desktop_hint.position=Vector2(x0+4.,y1-24.)
  desktop_prompt.position=Vector2(view.size.x*.5-240.,y1-75.);desktop_prompt.size=Vector2(480.,25.);desktop_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 toast.position=Vector2(view.size.x*.5-230.,y0+8.);toast.size=Vector2(460.,26.)
 last_signature=str(view)+str(safe)
func layout_context()->void:
 if not is_instance_valid(context_prompt):return
 var view:=get_viewport().get_visible_rect()
 var x1:float=view.end.x-safe.right;var y1:float=view.end.y-safe.bottom
 var width:float=minf(320.,maxf(150.,(view.size.x-float(safe.left)-float(safe.right))*.42))
 var height:float=maxf(22.,context_prompt.get_theme_font("font").get_multiline_string_size(current_prompt,HORIZONTAL_ALIGNMENT_LEFT,width,context_prompt.get_theme_font_size("font_size")).y+8.)
 context_prompt.size=Vector2(width,height);context_prompt.position=Vector2(x1-HIT-width-6.,maxf(float(safe.top)+HIT+6.,y1-HIT-height-5.));context_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
func mounted()->bool:return GameplayInputGateS9.mounted(estate)
func update_visibility()->void:
 var modal:bool=GameplayInputGateS9.any_modal(estate)
 root.visible=GameplayInputGateS9.world_available(estate,actor)
 var walking:bool=GameplayInputGateS9.walking_available(estate,actor)
 if enabled_mobile:
  for key in ["run","jump","tools"]:icons[key].visible=walking
  joy.visible=walking
  icons.interact.visible=walking and estate.interaction_button.visible and not current_prompt.is_empty()
  context_prompt.visible=icons.interact.visible and not expanded
  if context_prompt.text!=current_prompt:context_prompt.text=current_prompt;layout_context()
  if not walking or modal:close_tools()
 else:
  desktop_hint.visible=walking
  desktop_prompt.visible=walking and estate.interaction_button.visible and not current_prompt.is_empty()
  desktop_prompt.text=estate.shortcuts89.profile.text_for("interact")+"  "+current_prompt
func _process(dt:float)->void:
 if not is_instance_valid(root):return
 var current:=str(get_viewport().get_visible_rect())+str(estate.mobile84.safe_edges if is_instance_valid(estate.mobile84) else safe)
 if current!=last_signature:layout()
 update_visibility()
 if toast_s>0.:
  toast_s=maxf(0.,toast_s-dt)
  if toast_s<=0.:toast.hide()
 if expanded:
  expanded_time+=dt;update_tool_label()
  if expanded_time>7.:close_tools()
func _input(event:InputEvent)->void:
 if not expanded:return
 if event is InputEventScreenTouch and event.pressed and not tool_panel.get_global_rect().has_point(event.position) and not icons.tools.get_global_rect().has_point(event.position):
  close_tools()
 # Touch outside the panel only dismisses it; never consumes look/movement.
func painted_regions()->Array:
 var out:Array=[]
 if not root.visible:return out
 if toast.visible:out.append(toast.get_global_rect())
 if enabled_mobile:
  for b in icon_rects:
   if b.is_visible_in_tree():out.append(Rect2(b.get_global_rect().get_center()-Vector2(ICON,ICON)*.5,Vector2(ICON,ICON)))
  if joy.visible:out.append(Rect2(joy.center()-Vector2(44,44),Vector2(88,88)))
  if context_prompt.visible:out.append(context_prompt.get_global_rect())
  if expanded:out.append(tool_panel.get_global_rect())
 else:
  if desktop_hint.visible:out.append(desktop_hint.get_global_rect())
  if desktop_prompt.visible:out.append(desktop_prompt.get_global_rect())
 return out
