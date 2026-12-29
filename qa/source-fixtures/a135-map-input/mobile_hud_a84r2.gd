extends Node
class_name MobileHudA84R2
## UI-only layout policy; original Buttons retain their connections.
## Never scales/offsets 3D viewport, changes player touch IDs, or alters render preset.
const Insets=preload("res://mobile_quality_a76.gd")
const EDGES=["left","right","top","bottom"]
const H:=84.0
var live_margin:MarginContainer
var map_margin:MarginContainer
var pause_center:Control
var menu_center:Control
var overlay:Control
var player:EstatePlayer
var old_joystick:Control
var new_joystick:Control
var bottom:HBoxContainer
var tools:VBoxContainer
var touch_buttons:Array[Button]=[]
var safe_edges:Dictionary={}
var safe_source:String=""
var sample_elapsed:float=0.0
var previous_signature:String=""
var qa_window:Rect2=Rect2()
var qa_safe:Rect2=Rect2()
var allow_qa:bool=false
var last_metrics:Dictionary={}
class SafeJoystick extends Control:
 var actor:EstatePlayer
 var margins:Dictionary={}
 var last_pos:=Vector2.INF
 var last_move:=Vector2.INF
 var last_enabled:bool=false
 func _ready()->void:
  mouse_filter=MOUSE_FILTER_IGNORE
  set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 func update_area(edges:Dictionary)->void:
  margins=edges.duplicate()
  queue_redraw()
 func origin()->Vector2:
  return actor.touch_origin if actor.touch_move_id!=-1 else Vector2(float(margins.get("left",16))+90.,size.y-float(margins.get("bottom",16))-105.)
 func _process(_dt:float)->void:
  if not is_instance_valid(actor):return
  var p:=origin()
  if p!=last_pos or actor.touch_move!=last_move or actor.control_enabled!=last_enabled:
   last_pos=p;last_move=actor.touch_move;last_enabled=actor.control_enabled;queue_redraw()
 func _draw()->void:
  if not is_instance_valid(actor) or not actor.control_enabled:return
  var p:=origin();var k:=p+actor.touch_move*70.
  draw_circle(p,77.,Color("#10241f")*Color(1,1,1,.48))
  draw_arc(p,77.,0.,TAU,48,Color(.91,.96,.91,.78),3.,true)
  draw_circle(k,31.,Color(.86,.94,.84,.72))
  draw_arc(k,31.,0.,TAU,32,Color(.97,.99,.96,.93),2.,true)
  if actor.touch_move_id==-1:
   var caption:="Move / right drag to look"
   var baseline:=Vector2(float(margins.get("left",16))+5.,size.y-float(margins.get("bottom",16))-5.)
   var font:=get_theme_default_font()
   draw_string(font,baseline+Vector2(1.,1.),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#10251d"))
   draw_string(font,baseline,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#edf5ec"))
func ancestor_margin(n:Node)->MarginContainer:
 while n and not n is MarginContainer:n=n.get_parent()
 return n as MarginContainer
func find_text_button(root:Node,label:String)->Button:
 for n in root.find_children("*","Button",true,false):
  if n.text==label:return n
 return null
func style_button(b:BaseButton,w:float,h:float,font_size:int=20,accent:bool=false)->void:
 b.custom_minimum_size=Vector2(w,h)
 b.add_theme_font_size_override("font_size",font_size)
 for item in ["normal","hover","pressed","disabled","focus"]:
  var c:=Color("#174536") if accent else Color("#1b2d26")
  if item=="hover":c=c.lightened(.15)
  elif item=="pressed":c=c.darkened(.23)
  elif item=="disabled":c=Color("#39443d")
  var box:=StyleBoxFlat.new();box.bg_color=Color(c.r,c.g,c.b,.95);box.border_color=Color("#86ab91") if accent else Color("#648172")
  box.set_border_width_all(2 if accent or item=="focus" else 1);box.set_corner_radius_all(13);box.content_margin_left=12.;box.content_margin_right=12.;box.content_margin_top=7.;box.content_margin_bottom=7.
  b.add_theme_stylebox_override(item,box)
 b.add_theme_color_override("font_color",Color("#edf4e8"))
 b.add_theme_color_override("font_pressed_color",Color.WHITE)
 if b is Button:b.clip_text=true;b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
func align_row(parent:Container)->HBoxContainer:
 var row:=HBoxContainer.new();row.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.alignment=BoxContainer.ALIGNMENT_END;row.add_theme_constant_override("separation",10);parent.add_child(row);return row
func install_world(hud:Control,actor:EstatePlayer,run:Button,interact:Button,inventory:Label,pause:Control,map:Control,qa:bool=false)->void:
 overlay=hud;player=actor;allow_qa=qa
 live_margin=ancestor_margin(run);assert(live_margin and ancestor_margin(interact)==live_margin)
 bottom=run.get_parent() as HBoxContainer;assert(bottom)
 var equip:=find_text_button(bottom,"Equip");var next:=find_text_button(bottom,"Next");var drop:=find_text_button(bottom,"Drop");var jump:=find_text_button(bottom,"Jump")
 assert(equip and next and drop and jump)
 for node in bottom.get_children():
  if node is Label and node!=inventory:
   node.hide();node.mouse_filter=Control.MOUSE_FILTER_IGNORE
  elif node is Control and not node is BaseButton and node!=inventory:
   node.custom_minimum_size.x=180.0
 # Keep movement side free and original callbacks, focus signals and inventory updater.
 tools=VBoxContainer.new();tools.name="RightThumbControlsA84";tools.mouse_filter=Control.MOUSE_FILTER_IGNORE;tools.size_flags_horizontal=Control.SIZE_SHRINK_END;tools.add_theme_constant_override("separation",10);bottom.add_child(tools)
 inventory.reparent(tools,false);inventory.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;inventory.add_theme_font_size_override("font_size",20);inventory.add_theme_color_override("font_color",Color("#f5f9f4"));inventory.add_theme_color_override("font_outline_color",Color("#14291f"));inventory.add_theme_constant_override("outline_size",6)
 var item_row:=align_row(tools);var action_row:=align_row(tools)
 for b in [equip,next,drop]:b.reparent(item_row,false);style_button(b,122.,H);touch_buttons.append(b)
 for b in [interact,run,jump]:b.reparent(action_row,false);style_button(b,190. if b==interact else 125.,H,20,b!=run);touch_buttons.append(b)
 # Top controls and pause/map preserve original callbacks and remain in safe rect.
 for b in live_margin.find_children("*","Button",true,false):
  b.focus_mode=Control.FOCUS_NONE
  if b in touch_buttons:continue
  style_button(b,168. if b.text in ["First person","Third person"] else 128.,72.,19);touch_buttons.append(b)
 for n in pause.get_children():
  if n is CenterContainer:pause_center=n;break
 assert(pause_center)
 for b in pause_center.find_children("*","BaseButton",true,false):
  style_button(b,410.,64.,20)
 for n in map.get_children():
  if n is MarginContainer:map_margin=n;break
 if map_margin:
  for b in map_margin.find_children("*","BaseButton",true,false):style_button(b,126.,72.,20)
 for n in overlay.find_children("*","Control",false,false):
  if n is JoystickOverlay:old_joystick=n;break
 assert(old_joystick)
 old_joystick.hide()
 var joy:=SafeJoystick.new();joy.name="SafeJoystickA84";joy.actor=player;overlay.add_child(joy);overlay.move_child(joy,old_joystick.get_index()+1);new_joystick=joy
 get_viewport().size_changed.connect(refresh)
 refresh()
func install_menu(root:Control,qa:bool=false)->void:
 allow_qa=qa
 for n in root.get_children():
  if n is CenterContainer:menu_center=n;break
 assert(menu_center)
 for b in root.find_children("*","BaseButton",true,false):style_button(b,410.,62.,20)
 get_viewport().size_changed.connect(refresh)
 refresh()
func set_synthetic_safe_area(window_rect:Rect2,safe_rect:Rect2)->void:
 assert(allow_qa)
 qa_window=window_rect;qa_safe=safe_rect;refresh()
func clear_synthetic_safe_area()->void:
 assert(allow_qa)
 qa_window=Rect2();qa_safe=Rect2();refresh()
func source_rects()->Dictionary:
 if allow_qa and qa_window.has_area():return {"window":qa_window,"safe":qa_safe,"source":"synthetic screen safe rect"}
 var w:=get_window()
 # Physical display coordinates: convert window desktop position to the current screen-relative safe-rect basis.
 if OS.has_feature("android"):
  var wid:int=w.get_window_id()
  var sid:=DisplayServer.window_get_current_screen(wid)
  var origin:=DisplayServer.window_get_position(wid)-DisplayServer.screen_get_position(sid)
  var r:=Rect2(Vector2(origin),Vector2(DisplayServer.window_get_size(wid)))
  var s:=Rect2(DisplayServer.get_display_safe_area(sid))
  if r.has_area() and s.has_area() and r.intersects(s):
   return {"window":r,"safe":s,"source":"Android DisplayServer safe area"}
  return {"window":r,"safe":r,"source":"Android safe area unavailable: padding only"}
 var r:=Rect2(Vector2.ZERO,Vector2(w.size))
 return {"window":r,"safe":r,"source":"desktop window padding"}
func apply_margin(container:MarginContainer,pad:Dictionary)->void:
 if not is_instance_valid(container):return
 for k in EDGES:container.add_theme_constant_override("margin_"+k,int(pad[k]))
func apply_offsets(c:Control,pad:Dictionary)->void:
 if not is_instance_valid(c):return
 c.offset_left=float(pad.left);c.offset_top=float(pad.top);c.offset_right=-float(pad.right);c.offset_bottom=-float(pad.bottom)
func refresh()->void:
 var view:=get_viewport().get_visible_rect()
 var coords:=source_rects()
 var sig:=str(view)+str(coords)
 if sig==previous_signature:return
 previous_signature=sig;safe_source=coords.source
 safe_edges=Insets.safe_margins(coords.window,coords.safe,view.size,16.)
 apply_margin(live_margin,safe_edges);apply_margin(map_margin,safe_edges)
 apply_offsets(pause_center,safe_edges);apply_offsets(menu_center,safe_edges)
 if is_instance_valid(new_joystick):new_joystick.update_area(safe_edges)
 last_metrics={"source":safe_source,"window_screen":str(coords.window),"physical_safe":str(coords.safe),"logical_viewport":str(view),"safe_margins":safe_edges.duplicate(),"render_scale_unchanged":get_viewport().scaling_3d_scale}
func _process(dt:float)->void:
 # Android system bar/cutout state may change without a scene resize.
 sample_elapsed+=dt
 if sample_elapsed>=.5:
  sample_elapsed=0.;refresh()
