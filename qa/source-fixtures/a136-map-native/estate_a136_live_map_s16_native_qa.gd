extends Node
## Rendered current A125 world, actual pointer/touch map navigation. Isolated
## QA entry only; no default scene changes or production save writes.
const WORLD="res://estate_integrated_a124_farm_life_review.tscn"
const SAVE="user://elyfarm-a124-farm-life-review-save.json"
func _ready()->void:
 var runner:=Runner.new();runner.name="A136FarmLifeMapS16NativeRunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 var samples:Array=[]
 var out_dir:String
 func _ready()->void:call_deferred("run")
 func frames(n:int=4)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int=4)->void:
  for i in range(n):await get_tree().physics_frame
 func draw_frames(n:int=4)->void:
  for i in range(n):await RenderingServer.frame_post_draw
 func world_ready()->Node:
  for i in range(12000):
   var w:=get_tree().current_scene
   if is_instance_valid(w) and w.scene_file_path==WORLD:
    var fault:Variant=w.get("simulation_fault")
    if fault!=null and not str(fault).is_empty():
     fail_guard("source world fault: "+str(fault));return null
    if is_instance_valid(w.get("live_map97")) and is_instance_valid(w.get("preservation_bindings")) and w.get("needs_ready")==true and is_instance_valid(w.get("android_back_s10")) and w.android_back_s10.active_runtime and w.get("source_ready8")==true and w.get("source_ready12")==true:
     await frames(4)
     if not is_instance_valid(w):fail_guard("world lost during settlement");return null
     if not w.simulation_fault.is_empty():fail_guard("source world fault during settlement: "+w.simulation_fault);return null
     return w
   await get_tree().process_frame
  fail_guard("scene not ready");return null
 func fail_guard(reason:String)->void:
  print("A136_MAP_NATIVE_FAIL ",JSON.stringify({"reason":reason}))
  get_tree().quit(1)
 func key(k:int)->void:
  var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=true;Input.parse_input_event(e);await ticks()
  e=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=false;Input.parse_input_event(e);await ticks();await frames()
 func mouse_button(code:int,p:Vector2,pressed:bool)->void:
  var e:=InputEventMouseButton.new();e.button_index=code;e.position=p;e.global_position=p;e.pressed=pressed;get_viewport().push_input(e,true)
 func mouse_move(p:Vector2,d:Vector2)->void:
  var e:=InputEventMouseMotion.new();e.position=p;e.global_position=p;e.relative=d;get_viewport().push_input(e,true)
 func touch(i:int,p:Vector2,down:bool,cancelled:bool=false)->void:
  var e:=InputEventScreenTouch.new();e.index=i;e.position=p;e.pressed=down;e.canceled=cancelled;get_viewport().push_input(e,true)
 func drag(i:int,p:Vector2,d:Vector2)->void:
  var e:=InputEventScreenDrag.new();e.index=i;e.position=p;e.relative=d;get_viewport().push_input(e,true)
 func button(w:Node,b:Button)->void:
  assert(b.is_visible_in_tree() and not b.disabled);var p:=b.get_global_rect().get_center()
  if w.use_mobile_hud():
   touch(9,p,true);await ticks(2);touch(9,p,false);await frames()
  else:
   mouse_move(p,Vector2.ZERO);mouse_button(MOUSE_BUTTON_LEFT,p,true);await frames(2);mouse_button(MOUSE_BUTTON_LEFT,p,false);await frames()
 func open_map(w:Node)->void:
  assert(not w.map_ui.visible)
  if w.use_mobile_hud():await button(w,w.immersive_r2.icons.map)
  else:await key(KEY_M)
  assert(w.live_map97.observed_open and w.map_ui.visible and not w.player.control_enabled and not w.immersive_r2.root.visible)
 func close_map(w:Node)->void:
  if w.use_mobile_hud():await button(w,w.live_map97.buttons.close)
  else:await key(KEY_ESCAPE)
  assert(not w.map_ui.visible and not w.live_map97.observed_open and w.player.control_enabled and w.live_map97.sub.render_target_update_mode==SubViewport.UPDATE_DISABLED)
  var before:int=w.live_map97.requests;await draw_frames(5)
  assert(w.live_map97.requests==before and w.live_map97.modal_claims.is_empty() and w.live_map97.map_touches.is_empty() and not w.live_map97.mouse_dragging)
  assert(w.player.touch_move_id==-1 and w.player.touch_look_id==-1)
  if is_instance_valid(w.get("router84")):assert(w.router84.claims.is_empty())
 func capture(w:Node,tag:String)->Image:
  var lm:Node=w.live_map97;await draw_frames(5)
  assert(lm.actual_render and lm.sub.world_3d==w.get_viewport().world_3d and lm.metrics().main_camera_still_same)
  var s:Dictionary=lm.status;var actual:Vector3=w.player.global_position
  assert(s.plan.distance_to(Vector2(actual.x+200.,actual.z+125.))<.001 and s.world.distance_to(actual)<.001 and s.projection_error_px<.08 and s.heading.distance_to(s.source_heading)<.001)
  var r:Rect2=lm.map_hit_rect();var actor_pixel:Vector2=r.position+Vector2(s.viewport_pixel)/Vector2(lm.sub.size)*r.size
  assert(lm.screen_to_plan(actor_pixel).distance_to(s.plan)<.01)
  if w.use_mobile_hud():
   var e:Dictionary=w.mobile84.safe_edges;var view:Rect2=w.get_viewport().get_visible_rect();var safe:=Rect2(view.position+Vector2(e.left,e.top),view.size-Vector2(e.left+e.right,e.top+e.bottom))
   assert(safe.grow(1.).encloses(r))
   for b:Button in lm.buttons.values():assert(safe.grow(1.).encloses(b.get_global_rect()) and b.size.x>=70. and b.size.y>=70.)
  var img:Image=lm.sub.get_texture().get_image();assert(img.get_size()==lm.sub.size)
  var colors:Dictionary={}
  for y in range(15,img.get_height(),31):
   for x in range(15,img.get_width(),31):colors[img.get_pixel(x,y).to_html(false)]=true
  assert(colors.size()>32,"actual rendered aerial has no varied pixels")
  assert(img.save_png(out_dir.path_join(tag+"-aerial.png"))==OK)
  assert(w.get_viewport().get_texture().get_image().save_png(out_dir.path_join(tag+"-modal.png"))==OK)
  samples.append({"tag":tag,"metrics":lm.metrics(),"actual_varied_aerial_pixel_samples":colors.size()})
  return img
 func compare_pixels(a:Image,b:Image)->Dictionary:
  assert(a.get_size()==b.get_size());var total:=0;var changed:=0;var mean:float=0.
  for y in range(9,a.get_height(),19):
   for x in range(9,a.get_width(),19):
    var p:=a.get_pixel(x,y);var q:=b.get_pixel(x,y);var d:=absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b)
    total+=1;mean+=d/3.;if d>.06:changed+=1
  return {"samples":total,"changed_fraction":float(changed)/float(total),"mean_abs_rgb":mean/float(total)}
 func real_pan(w:Node,delta:Vector2)->void:
  var lm:Node=w.live_map97;var r:Rect2=lm.map_hit_rect();var start:=r.get_center();var prior:Vector2=lm.center_plan;var meter_per_screen_px:float=lm.camera.size/r.size.y
  var requests:int=lm.requests
  # Burst of eight pointer events, all in one frame. Release commits pending
  # pan; no per-pixel render loop. Count only immediate render requests here.
  if w.use_mobile_hud():
   touch(2,start,true)
   for i in range(1,9):drag(2,start+delta*float(i)/8.,delta/8.)
   touch(2,start+delta,false)
  else:
   mouse_button(MOUSE_BUTTON_LEFT,start,true)
   for i in range(1,9):mouse_move(start+delta*float(i)/8.,delta/8.)
   mouse_button(MOUSE_BUTTON_LEFT,start+delta,false)
  assert(lm.requests-requests<=2,"map rendered every drag event")
  assert(lm.center_plan.distance_to(lm.clamp_map_center(prior-delta*meter_per_screen_px))<.04 and lm.pan_updates>0)
  await frames()
 func real_anchored_zoom(w:Node)->void:
  var lm:Node=w.live_map97;var r:Rect2=lm.map_hit_rect();var mid:=r.get_center();var anchor:Vector2
  if w.use_mobile_hud():
   var left:=mid-Vector2(45,0);var right:=mid+Vector2(45,0);var moved:=right+Vector2(45,0)
   touch(3,left,true);touch(4,right,true)
   mid=(left+moved)*.5;anchor=lm.screen_to_plan(mid);drag(4,moved,moved-right)
   touch(3,left,false);touch(4,moved,false)
  else:
   mid+=Vector2(12,8);anchor=lm.screen_to_plan(mid);mouse_button(MOUSE_BUTTON_WHEEL_UP,mid,true);mouse_button(MOUSE_BUTTON_WHEEL_UP,mid,false)
  await frames();assert(lm.level==2 and lm.screen_to_plan(mid).distance_to(anchor)<.05)
 func run()->void:
  assert(DisplayServer.get_name()!="headless" and "--s16-actual-native-map-qa" in OS.get_cmdline_user_args(),"Actual renderer only; not a headless pixel claim")
  assert(not FileAccess.file_exists(SAVE),"Fresh isolated QA APPDATA required")
  assert(ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a124_farm_life_review.tscn")
  assert(ProjectSettings.get_setting("application/run/main_scene")=="res://menu_integrated_a115_life_s7d_review.tscn")
  get_window().size=Vector2i(1280,720);await frames(3)
  GameState.resume_requested=false;GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false
  get_tree().change_scene_to_file(WORLD);var w:=await world_ready()
  if not is_instance_valid(w):return
  assert(w.simulation_fault.is_empty())
  var lm:Node=w.live_map97;assert(lm.actual_render and w.lights_a55.fixture_count==45 and not w.use_a56_facade())
  if w.use_mobile_hud():w.mobile84.allow_qa=true;w.mobile84.set_synthetic_safe_area(Rect2(0,0,2400,1080),Rect2(100,20,2220,1040));await frames(5)
  out_dir=ProjectSettings.globalize_path("res://../qa/quality/M6/a136-map-s16/"+("mobile" if w.use_mobile_hud() else "desktop"));DirAccess.make_dir_recursive_absolute(out_dir)
  var origin:Vector3=w.player.global_position;var yaw:float=w.player.yaw;var pitch:float=w.player.pitch;var main:Camera3D=w.get_viewport().get_camera_3d()
  await open_map(w);await capture(w,"01-overview")
  await button(w,lm.buttons.zoom_in);assert(lm.level==1 and lm.center_plan.distance_to(lm.world_to_plan(origin))<.01)
  var zoomed:=await capture(w,"02-actor-zoom")
  var delta:=Vector2(-110.,-60.);await real_pan(w,delta)
  var panned:=await capture(w,"03-panned-real-world")
  var pixel_diff:=compare_pixels(zoomed,panned);assert(pixel_diff.changed_fraction>.08,"panned aerial unchanged; not genuine map image update")
  await real_anchored_zoom(w);await capture(w,"04-pointer-or-pinch-zoom")
  await button(w,lm.buttons.locate);assert(lm.level==2 and lm.center_plan.distance_to(lm.world_to_plan(origin))<.01);await capture(w,"05-locate-same-zoom")
  assert(w.player.global_position.distance_to(origin)<.02 and is_equal_approx(w.player.yaw,yaw) and is_equal_approx(w.player.pitch,pitch) and w.get_viewport().get_camera_3d()==main)
  await button(w,lm.buttons.overview);await close_map(w)
  # Genuine existing courtyard walk, not a teleport. Reopen map to verify
  # exact in-game location changes with actual player movement.
  await w.walk_a30(w.home_target(3.9,15.),"S16 actual courtyard walk")
  assert(w.player.global_position.distance_to(origin)>.5)
  await open_map(w);await capture(w,"06-actual-walked-live-location");await close_map(w)
  assert(not FileAccess.file_exists(SAVE),"QA must not write production save")
  var f:=FileAccess.open(out_dir.path_join("proof.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify({"actual_native_aerial":true,"actual_pan_zoom_diff":pixel_diff,"actual_input":true,"exact_live_walking_position":true,"closed_render_disabled":true,"samples":samples,"source_a55_preserved":true,"physical_android":false},"\t"));f.close()
  print("A136_S16_ACTUAL_FARMLIFE_MAP_PASS ",samples.size());get_tree().quit(0)
