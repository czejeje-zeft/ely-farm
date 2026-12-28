extends Node
## Actual A78 menu scene; dedicated QA settings file. No production saves/settings edited.
## Desktop resize tests are not physical Android. Synthetic cutout layout separately marked.
const P=preload("res://mobile_quality_a76.gd")
const QA_SETTINGS="user://elyfarm-a78-ui-qa-settings.json"
const OUT="res://../qa/quality/M6/mobile-a78-ui"
var menu:Control
var option:OptionButton
var adaptive:CheckButton
var rows:Array=[]
var checks:Array=[]
var out:String
var native_render:bool=false
func _ready()->void:
 assert("--a78-ui-qa" in OS.get_cmdline_user_args(),"QA path requires --a78-ui-qa")
 native_render=DisplayServer.get_name()!="headless"
 out=ProjectSettings.globalize_path(OUT+("/native" if native_render else "/headless"));DirAccess.make_dir_recursive_absolute(out)
 GameState.write_json(QA_SETTINGS,{});call_deferred("run")
func wait_layout(frames:int=5)->void:
 for i in range(frames):await get_tree().process_frame
func click(b:Control)->void:
 assert(b and b.is_visible_in_tree())
 var vp:=get_viewport();var p:=b.get_global_rect().get_center()
 var motion:=InputEventMouseMotion.new();motion.position=p;motion.global_position=p;vp.push_input(motion,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;vp.push_input(e,true)
 await get_tree().process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;vp.push_input(e,true)
 await wait_layout()
func find_button(root:Node,label:String)->Button:
 for n in root.find_children("*","Button",true,false):
  if n.text==label and n.is_visible_in_tree():return n
 return null
func open_menu()->void:
 if is_instance_valid(menu):menu.queue_free();await get_tree().process_frame
 var scene:=load("res://menu_a78.tscn") as PackedScene;assert(scene)
 menu=scene.instantiate() as Control
 # Guard before the menu is attached; it will read only isolated QA settings.
 assert(menu.has_method("settings_path") and menu.call("settings_path")==QA_SETTINGS)
 add_child(menu);await wait_layout()
 await click(find_button(menu,"Settings"))
 assert(menu.settings.is_visible_in_tree() and not menu.actions.is_visible_in_tree())
 var opts:Array=menu.settings.find_children("*","OptionButton",true,false);var ticks:Array=menu.settings.find_children("*","CheckButton",true,false)
 assert(opts.size()==1 and ticks.size()==1);option=opts[0];adaptive=ticks[0]
func select_render(i:int)->void:
 assert(not option.disabled and option.item_count==3)
 # Real popup signal path, not hand editing GameState. Signal-only fallback is
 # intentionally restricted to headless/explicit QA flag and marked in receipt.
 if native_render and not "--a78-ui-qa-signal" in OS.get_cmdline_user_args():
  await click(option)
  var popup:=option.get_popup();assert(popup.visible,"actual option popup must open")
  popup.set_focused_item(i)
  var key:=InputEventKey.new();key.keycode=KEY_ENTER;key.pressed=true;popup.push_input(key,true);await get_tree().process_frame
  key=InputEventKey.new();key.keycode=KEY_ENTER;key.pressed=false;popup.push_input(key,true);await wait_layout()
  assert(option.selected==i and not popup.visible,"actual popup input failed")
 else:
  option.select(i);option.item_selected.emit(i);await wait_layout()
 assert(GameState.render_quality==i and GameState.quality==0,"render preset must not change proven Eco geometry tier")
 var d:Dictionary=GameState.read_json(QA_SETTINGS);assert(int(d.get("quality",-1))==i)
 checks.append({"preset":i,"persisted_quality":d.quality,"geometry_quality":GameState.quality,"input":"popup keyboard input" if native_render and not "--a78-ui-qa-signal" in OS.get_cmdline_user_args() else "actual menu selection signal"})
func record_layout(tag:String,requested:Vector2i)->void:
 var w:=get_window()
 if native_render and not OS.has_feature("mobile"):w.size=requested
 await wait_layout(12)
 var view:=get_viewport().get_visible_rect();var bounds:Array=[];var outside:Array=[]
 for n in menu.find_children("*","Control",true,false):
  if not n is BaseButton and not n is Slider:continue
  if not n.is_visible_in_tree():continue
  var r:Rect2=n.get_global_rect();bounds.append({"control":n.name,"rect":str(r),"type":n.get_class(),"text":n.text if n is BaseButton else "slider"})
  if not view.grow(1.).encloses(r):outside.append(str(n.name))
 var row:Dictionary={"tag":tag,"requested_window":str(requested),"actual_window":str(w.size),"logical_viewport":str(view),"menu_bounds":str(menu.get_global_rect()),"visible_controls":bounds,"clipped_controls":outside,"physical_android":OS.has_feature("android")}
 assert(outside.is_empty() and bounds.size()>=3,"interactive menu controls clipped")
 if native_render:
  for i in range(3):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();var file:=tag+"-"+str(requested.x)+"x"+str(requested.y)+".png";assert(im.save_png(out.path_join(file))==OK)
  row["image_size"]=str(im.get_size());row["file"]=file
  row["edge_pixels"]=[str(im.get_pixel(1,1)),str(im.get_pixel(im.get_width()-2,1)),str(im.get_pixel(1,im.get_height()-2)),str(im.get_pixel(im.get_width()-2,im.get_height()-2))]
 rows.append(row);print("A78_MENU_ASPECT ",row.tag," ",row.logical_viewport," controls ",bounds.size()," cropped ",outside.size())
func safe_area_layout_probe()->Dictionary:
 # Actual Godot Control layout, using a simulated Android screen + cutouts on
 # desktop. On Android, read actual OS rectangles and keep coordinate basis explicit.
 var physical:=Rect2(0,0,2400,1080);var safe:=Rect2(100,20,2220,1040)
 var is_android:=OS.has_feature("android")
 if is_android:
  var sid:=DisplayServer.window_get_current_screen();var window_pos:=DisplayServer.window_get_position()-DisplayServer.screen_get_position(sid)
  physical=Rect2(Vector2(window_pos),Vector2(DisplayServer.window_get_size()));safe=Rect2(DisplayServer.get_display_safe_area(sid))
 var root:=Control.new();add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);await wait_layout()
 var margins:Dictionary=P.safe_margins(physical,safe,root.size)
 var full:=ColorRect.new();full.color=Color("#152a25");root.add_child(full);full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var inset:=MarginContainer.new();root.add_child(inset);inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for edge in ["left","right","top","bottom"]:inset.add_theme_constant_override("margin_"+edge,int(margins[edge]))
 var v:=VBoxContainer.new();inset.add_child(v)
 var placed:Array[Button]=[]
 for edge in ["top","bottom"]:
  var h:=HBoxContainer.new();v.add_child(h)
  var left:=Button.new();left.text=edge+" left";h.add_child(left);placed.append(left)
  var space:=Control.new();space.size_flags_horizontal=Control.SIZE_EXPAND_FILL;h.add_child(space)
  var right:=Button.new();right.text=edge+" right";h.add_child(right);placed.append(right)
  if edge=="top":
   var middle:=Control.new();middle.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(middle)
 await wait_layout(10)
 var valid:=Rect2(margins.left,margins.top,root.size.x-margins.left-margins.right,root.size.y-margins.top-margins.bottom)
 var rects:Array=[]
 for b in placed:
  var r:=b.get_global_rect();assert(valid.grow(1.).encloses(r),"safe-inset control outside projected safe zone");rects.append({"text":b.text,"rect":str(r)})
 var proof:Dictionary={"physical_android":is_android,"synthetic_cutouts":not is_android,"window_screen_coords":str(physical),"safe_screen_coords":str(safe),"logical_size":str(root.size),"safe_logical_rect":str(valid),"margins":margins,"controls":rects}
 if native_render:
  for i in range(3):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();var file:="safe-insets-"+("android-device" if is_android else "synthetic-cutout")+".png";assert(im.save_png(out.path_join(file))==OK);proof["file"]=file
 root.queue_free();await get_tree().process_frame
 return proof
func run()->void:
 await open_menu()
 assert(GameState.render_quality==0 and GameState.quality==0 and not GameState.adaptive_resolution and option.selected==0 and not adaptive.button_pressed,"default fixed Eco")
 await select_render(1);assert(not adaptive.disabled)
 await click(adaptive)
 assert(GameState.adaptive_resolution and GameState.read_json(QA_SETTINGS).adaptive_resolution,"adaptive toggle persistence")
 await select_render(2);assert(adaptive.disabled,"Detail must have adaptation disabled")
 await select_render(1);assert(not adaptive.disabled and adaptive.button_pressed,"return from Detail retains explicit preference")
 await click(adaptive);assert(not GameState.adaptive_resolution and not GameState.read_json(QA_SETTINGS).adaptive_resolution)
 await select_render(0)
 # Reconstruct actual menu: reads previously persisted isolated QA path.
 await open_menu()
 assert(option.selected==0 and not adaptive.button_pressed and not GameState.adaptive_resolution)
 var sizes=[Vector2i(1280,720),Vector2i(1280,576),Vector2i(1200,600),Vector2i(1024,768)] if native_render and not OS.has_feature("mobile") else [get_window().size]
 for size in sizes:
  await record_layout("settings",size)
  await click(find_button(menu.settings,"Back"))
  await record_layout("main",size)
  await click(find_button(menu.actions,"Settings"))
 menu.hide()
 var safe_proof:Dictionary=await safe_area_layout_probe()
 assert(GameState.quality==0)
 var f:=FileAccess.open(out.path_join("settings-aspect.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"actual_menu":true,"rendered":native_render,"physical_android":OS.has_feature("android"),"settings_path":QA_SETTINGS,"selection_checks":checks,"adaptive_toggle_actual_click":true,"reloaded_persisted_settings":true,"aspects":rows,"safe_area":safe_proof,"warning":"Desktop screenshots show engine output, not phone OS-level letterboxing."},"\t"));f.close()
 print("A78_SETTINGS_ASPECT_PASS ",checks.size()," selections, ",rows.size()," layouts, safe ",safe_proof.synthetic_cutouts)
 get_tree().quit()
