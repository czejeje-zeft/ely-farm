extends "res://estate_a95r2.gd"
## Matched camera/time/native output; actual existing inventory callbacks, no
## simulated possession. Synthetic ScreenTouch is not physical Android proof.
var out_r2:String=""
var receipts:Dictionary={}
func _ready()->void:
 assert("--a95r2-qa" in OS.get_cmdline_user_args())
 GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false;GameState.resume_requested=false
 GameState.write_json(control_path(),{})
 await super._ready()
 out_r2=ProjectSettings.globalize_path("res://../qa/quality/M6/immersive-a95r2/"+("mobile" if use_mobile_hud() else "desktop"))
 DirAccess.make_dir_recursive_absolute(out_r2)
 call_deferred("run_r2")
func frames(n:int=8)->void:
 for i in range(n):await get_tree().process_frame
func tick(n:int=4)->void:
 for i in range(n):await get_tree().physics_frame
func screenshot(tag:String)->void:
 if DisplayServer.get_name()=="headless":return
 for i in range(2):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image();assert(im.save_png(out_r2.path_join(tag+".png"))==OK)
func coverage(regions:Array,view:Rect2)->float:
 var r:Array[Rect2]=[];var xs:Array[float]=[]
 for original in regions:
  var box:Rect2=original.intersection(view)
  if not box.has_area():continue
  r.append(box);xs.append(box.position.x);xs.append(box.end.x)
 xs.sort();var area:float=0.
 for i in range(xs.size()-1):
  var a:float=xs[i];var b:float=xs[i+1]
  if b<=a:continue
  var spans:Array[Vector2]=[]
  for box in r:
   if box.position.x<b and box.end.x>a:spans.append(Vector2(box.position.y,box.end.y))
  if spans.is_empty():continue
  spans.sort_custom(func(k:Vector2,l:Vector2)->bool:return k.x<l.x)
  var lo:float=spans[0].x;var hi:float=spans[0].y;var height:float=0.
  for j in range(1,spans.size()):
   if spans[j].x>hi:height+=hi-lo;lo=spans[j].x;hi=spans[j].y
   else:hi=maxf(hi,spans[j].y)
  height+=hi-lo;area+=(b-a)*height
 return area/view.get_area()*100.
func old_regions()->Array:
 var p:Node=inventory_label
 while p and not p is MarginContainer:p=p.get_parent()
 assert(p)
 var list:Array=[]
 for c in p.find_children("*","Control",true,false):
  if not c.is_visible_in_tree():continue
  if c is PanelContainer or c is Button:list.append(c.get_global_rect())
  elif c is Label:
   var rect:Rect2=c.get_global_rect();var w:float=c.get_theme_font("font").get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,c.get_theme_font_size("font_size")).x
   rect.size.x=minf(rect.size.x,w);list.append(rect)
 if use_mobile_hud():
  var origin:Vector2=mobile84.new_joystick.origin();list.append(Rect2(origin-Vector2(77,77),Vector2(154,154)))
  list.append(Rect2(origin+Vector2(-77,78),Vector2(225,22)))
 return list
func push_touch(id:int,p:Vector2,down:bool)->void:
 var ev:=InputEventScreenTouch.new();ev.index=id;ev.position=p;ev.pressed=down;get_viewport().push_input(ev,true)
func tap_touch(b:Button,id:int=3)->void:
 assert(b and b.is_visible_in_tree(),"expected visible touch target")
 var p:=b.get_global_rect().get_center();push_touch(id,p,true);await tick(2);push_touch(id,p,false);await frames()
func find_btn(root:Node,label:String)->Button:
 for b in root.find_children("*","Button",true,false):
  if b.text==label and b.is_visible_in_tree():return b
 return null
func click(b:Button)->void:
 assert(b and b.is_visible_in_tree())
 var p:=b.get_global_rect().get_center();var vp:=get_viewport()
 var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;vp.push_input(m,true)
 var ev:=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;ev.position=p;ev.global_position=p;vp.push_input(ev,true);await frames(2)
 ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=false;ev.position=p;ev.global_position=p;vp.push_input(ev,true);await frames()
func tap_key(k:int)->void:
 var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;Input.parse_input_event(e);await tick()
 e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;Input.parse_input_event(e);await tick()
func mobile_regression()->void:
 var hud:=immersive_r2;var view:=get_viewport().get_visible_rect();var e:=hud.safe
 var valid:=Rect2(view.position+Vector2(e.left,e.top),view.size-Vector2(e.left+e.right,e.top+e.bottom))
 var count:int=0
 for b in hud.icons.values():
  if not b.is_visible_in_tree():continue
  assert(valid.grow(1.).encloses(b.get_global_rect()) and b.size.x>=70. and b.size.y>=70.)
  count+=1
 assert(count==6 and not hud.tool_panel.visible and not hud.old_margin.visible)
 var mode:bool=player.third_person;await tap_touch(hud.icons.view);assert(player.third_person!=mode);await tap_touch(hud.icons.view);assert(player.third_person==mode)
 await tap_touch(hud.icons.run);assert(player.mobile_run);await tap_touch(hud.icons.run);assert(not player.mobile_run)
 await tap_touch(hud.icons.map);assert(map_ui.visible and not player.control_enabled);await click(find_btn(map_ui,"Close"));assert(player.control_enabled)
 await tap_touch(hud.icons.pause);assert(pause_ui.visible);await click(find_btn(pause_ui,"Resume"));assert(player.control_enabled)
 # Actual two-finger walking + Jump, same A86 actor.
 var p:Vector2=hud.joy.base();var q:Vector2=hud.icons.jump.get_global_rect().get_center()
 push_touch(0,p,true);var drag:=InputEventScreenDrag.new();drag.index=0;drag.position=p+Vector2(0,70);drag.relative=Vector2(0,70);get_viewport().push_input(drag,true);await tick()
 assert(player.touch_move_id==0 and player.touch_move.length()>.7)
 var start:Vector3=player.global_position
 push_touch(1,q,true);await tick(2);push_touch(1,q,false)
 var rise:float=0.;var air:bool=false
 for i in range(180):
  await get_tree().physics_frame;rise=maxf(rise,player.global_position.y-start.y)
  if not player.is_on_floor():air=true
  if air and player.is_on_floor():break
 var dist:float=Vector2(player.global_position.x-start.x,player.global_position.z-start.z).length()
 push_touch(0,p,false);await tick()
 assert(air and rise>.2 and dist>.25 and player.is_on_floor() and player.touch_move_id==-1 and router84.claims.is_empty())
 # Actual existing estate pickup ray and the context-only Interact icon.
 await walk_a30(home_target(3.9,15.),"immersive garden");await walk_a30(home_target(3.35,11.7),"immersive ramp");await walk_a30(home_target(3.35,10.14),"immersive deck");await walk_a30(home_target(2.5,11.4),"immersive tools")
 await aim_a30(home.tool_can.global_position+Vector3.UP*home.tool_can.bounds.size.y*.53);assert(player.focused_interactable==home.tool_can);await frames();assert(hud.icons.interact.visible);await tap_touch(hud.icons.interact);assert("watering-can" in candidate_inventory.slots())
 await aim_a30(home.tool_bucket.global_position+Vector3.UP*home.tool_bucket.bounds.size.y*.53);assert(player.focused_interactable==home.tool_bucket);await frames();await tap_touch(hud.icons.interact);assert("wooden-bucket" in candidate_inventory.slots())
 # Equip / cycle / drop only on explicit expanded Tools, using original button callbacks.
 await tap_touch(hud.icons.tools);assert(hud.expanded and hud.tool_panel.visible);await screenshot("03-tools-on-demand");await tap_touch(hud.tool_buttons.equip);await tick();assert(candidate_inventory.equipped=="watering-can" and not hud.expanded)
 await tap_touch(hud.icons.tools);await tap_touch(hud.tool_buttons.next);await tick();assert(candidate_inventory.equipped=="wooden-bucket");await tap_touch(hud.tool_buttons.next);await tick();assert(candidate_inventory.equipped=="watering-can")
 await tap_touch(hud.tool_buttons.drop);await tick();assert(candidate_inventory.equipped.is_empty() and not "watering-can" in candidate_inventory.slots() and not hud.expanded)
 await tap_touch(hud.icons.tools);await tap_touch(hud.tool_buttons.bag);assert(shortcuts89.menu_panel.visible and shortcuts89.panel_kind=="inventory");await click(find_btn(shortcuts89.menu_panel,"Close"));assert(player.control_enabled and not hud.expanded)
 # Outside touch dismisses panel but remains movement input; no camera area interception.
 await tap_touch(hud.icons.tools);assert(hud.expanded);var p2:Vector2=hud.joy.base();push_touch(0,p2,true);await tick(2);assert(not hud.expanded and player.touch_move_id==0);push_touch(0,p2,false);await tick();assert(player.touch_move_id==-1 and router84.claims.is_empty())
 receipts["mobile"]={"visible_icon_count_idle":count,"hit_target_logical":hud.HIT,"two_finger_jump_peak_m":rise,"movement_during_jump_m":dist,"actual_pickups":2,"actual_equip_next_drop":true,"bag_actual":true,"outside_touch_preserved":true,"map_pov_pause_run":true,"router":router84.metrics(),"physical_android":false}
func desktop_regression()->void:
 assert(not immersive_r2.old_margin.visible and immersive_r2.desktop_hint.visible)
 var mode:bool=player.third_person;await tap_key(KEY_V);assert(player.third_person!=mode);await tap_key(KEY_V)
 await tap_key(KEY_M);assert(map_ui.visible);await tap_key(KEY_M);assert(player.control_enabled and not map_ui.visible)
 await tap_key(KEY_ESCAPE);assert(pause_ui.visible);await tap_key(KEY_ESCAPE);assert(player.control_enabled)
 await tap_key(KEY_TAB);assert(shortcuts89.menu_panel.visible);await tap_key(KEY_ESCAPE)
 await tap_key(KEY_F1);assert(shortcuts89.menu_panel.visible);await tap_key(KEY_ESCAPE)
 receipts["desktop"]={"permanent_tool_buttons":0,"map_view_pause_bag_controls_shortcuts":true}
func run_r2()->void:
 await frames(12)
 if use_mobile_hud():
  mobile84.allow_qa=true;mobile84.set_synthetic_safe_area(Rect2(0,0,2400,1080),Rect2(100,20,2220,1040));await frames()
 # Fixed matched camera/time, not a performance benchmark.
 lookdev_mode=true;var prior_pos:Vector3=player.global_position;var prior_clock:float=climate.absolute_minute;var view:=get_viewport().get_visible_rect();var before:float=coverage(old_regions(),view)
 await screenshot("01-prior-HUD-matched")
 install_immersive_r2();await frames(12)
 assert(player.global_position.distance_to(prior_pos)<.05 and is_equal_approx(climate.absolute_minute,prior_clock))
 var after:float=coverage(immersive_r2.painted_regions(),view)
 receipts={"native":DisplayServer.get_name()!="headless","coverage_metric":"union of visible painted element bounding rectangles, conservative not alpha pixel count; excludes hit boxes and hidden controls","logical_view":str(view),"before_pct":before,"after_pct":after,"reduction_pct":100.*(before-after)/before,"matched_camera_time":true,"fixed_3d_scale":get_viewport().scaling_3d_scale}
 assert(after<before*.45,"insufficient HUD footprint reduction")
 await screenshot("02-immersive-HUD-matched");print("A95R2_HUD_COVERAGE ",receipts)
 lookdev_mode=false
 if use_mobile_hud():await mobile_regression()
 else:await desktop_regression()
 var f:=FileAccess.open(out_r2.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify(receipts,"\t"));f.close()
 print("A95R2_IMMERSIVE_ACTUAL_PASS ",receipts);get_tree().quit()
