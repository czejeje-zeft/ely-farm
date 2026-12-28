extends "res://estate_a95r2.gd"
const LiveMap=preload("res://estate_live_aerial_map_a97.gd")
var live_map97:Node
var results97:Array=[]
var perf97:Dictionary={}
var out97:String=""
func a33_path()->String:return "user://elyfarm-a97-live-map-qa-save.json"
func settings_path()->String:return "user://elyfarm-a97-live-map-qa-settings.json"
func control_path()->String:return "user://elyfarm-a97-live-map-qa-controls.json"
func _ready()->void:
 GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false;GameState.resume_requested=false;GameState.write_json(control_path(),{})
 await super._ready()
 assert(immersive_r2 and geometry.main_gate and lights_a55.fixture_count==45 and not use_a56_facade())
 out97=ProjectSettings.globalize_path("res://../qa/quality/M6/live-map-a97/"+("mobile" if use_mobile_hud() else "desktop"));DirAccess.make_dir_recursive_absolute(out97);out_a30=out97
 live_map97=LiveMap.new();live_map97.name="ActualLiveAerialMapA97";add_child(live_map97);live_map97.install(self)
 call_deferred("route97")
func ticks97(n:int=4)->void:
 for i in range(n):await get_tree().physics_frame
func frames97(n:int=4)->void:
 for i in range(n):await get_tree().process_frame
func key97(k:int)->void:
 var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;Input.parse_input_event(e);await ticks97()
 e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;Input.parse_input_event(e);await ticks97();await frames97()
func touch97(id:int,p:Vector2,down:bool)->void:
 var e:=InputEventScreenTouch.new();e.index=id;e.position=p;e.pressed=down;get_viewport().push_input(e,true)
func tap97(b:Button,id:int=4)->void:
 assert(b and b.is_visible_in_tree());var p:=b.get_global_rect().get_center();touch97(id,p,true);await ticks97(2);touch97(id,p,false);await frames97(5)
func click97(b:Button)->void:
 var p:=b.get_global_rect().get_center();var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;get_viewport().push_input(e,true);await frames97(2)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;get_viewport().push_input(e,true);await frames97(4)
func open97()->void:
 assert(not map_ui.visible)
 if use_mobile_hud():await tap97(immersive_r2.icons.map)
 else:await key97(KEY_M)
 assert(map_ui.visible and not player.control_enabled and live_map97.observed_open)
func close97(use_escape:bool=false)->void:
 assert(map_ui.visible)
 if use_escape:await key97(KEY_ESCAPE)
 elif use_mobile_hud():await tap97(live_map97.buttons.close)
 else:await click97(live_map97.buttons.close)
 assert(not map_ui.visible and not live_map97.observed_open and live_map97.sub.render_target_update_mode==SubViewport.UPDATE_DISABLED and live_map97.modal_claims.is_empty())
 if not active_car() and not active_bike() and not tractor.has_driver():assert(player.control_enabled)
func samples97(tag:String)->void:
 await frames97(5);var info:Dictionary=live_map97.metrics();var s:Dictionary=live_map97.status
 assert(info.real_shared_world and info.main_camera_still_same and s.projection_error_px<.08)
 var a:Dictionary=live_map97.actor();var p:Vector3=a.position;var independent:=Vector2(p.x+200.,p.z+125.);assert(s.plan.distance_to(independent)<.0001 and s.world.distance_to(p)<.0001)
 assert(s.heading.distance_to(s.source_heading)<.001)
 var r:Rect2=live_map97.map_hit_rect();var screen:Vector2=r.position+Vector2(s.viewport_pixel)/Vector2(live_map97.sub.size)*r.size
 assert(live_map97.screen_to_plan(screen).distance_to(independent)<.005)
 if use_mobile_hud():
  var e:Dictionary=mobile84.safe_edges;var view:=get_viewport().get_visible_rect();var safe:=Rect2(view.position+Vector2(e.left,e.top),view.size-Vector2(e.left+e.right,e.top+e.bottom))
  assert(safe.encloses(r));for b:Button in live_map97.buttons.values():assert(safe.encloses(b.get_global_rect()) and b.size.y>=70.)
 if DisplayServer.get_name()!="headless":
  for i in range(4):await RenderingServer.frame_post_draw
  var img:Image=live_map97.sub.get_texture().get_image();assert(img.get_width()==live_map97.sub.size.x and img.get_height()==live_map97.sub.size.y)
  var colors:Dictionary={};for y in range(15,img.get_height(),31):
   for x in range(15,img.get_width(),31):colors[img.get_pixel(x,y).to_html(false)]=true
  assert(colors.size()>32,"actual aerial contains no varied rendered pixels")
  assert(img.save_png(out97.path_join(tag+"-aerial.png"))==OK);assert(get_viewport().get_texture().get_image().save_png(out97.path_join(tag+"-modal.png"))==OK);info["actual_aerial_color_samples"]=colors.size()
 info["tag"]=tag;info["independent_plan"]=[independent.x,independent.y];results97.append(info)
func profile97()->Dictionary:
 if DisplayServer.get_name()=="headless":return {"native":false}
 var times:Array[float]=[];var before:int=Time.get_ticks_usec()
 for i in range(30):
  await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();times.append(float(now-before)/1000.);before=now
 times.sort();return {"median_fps":1000./times[15],"p95_ms":times[28],"frames":30,"map_requests":live_map97.requests,"update_mode":live_map97.sub.render_target_update_mode}
func route97()->void:
 if use_mobile_hud():mobile84.allow_qa=true;mobile84.set_synthetic_safe_area(Rect2(0,0,2400,1080),Rect2(100,20,2220,1040));await frames97(8)
 assert(not map_ui.visible and live_map97.requests==0)
 # Fixed conditions ONLY for matched performance evidence. Production helper
 # itself never accesses or changes climate/LOD/player camera.
 lookdev_mode=true;climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var fixed_clock:float=climate.absolute_minute
 var before:Vector3=player.global_position;var main_cam:Camera3D=get_viewport().get_camera_3d();perf97.closed_before=await profile97()
 await open97();await samples97("01-home-spawn");perf97.open=await profile97();assert(player.global_position.distance_to(before)<.03 and get_viewport().get_camera_3d()==main_cam and climate.absolute_minute==fixed_clock)
 var update_count:int=live_map97.marker_updates;await frames97(5);assert(live_map97.marker_updates>update_count)
 # Real modal zoom/overview inputs, independent of actor controls.
 if use_mobile_hud():
  await tap97(live_map97.buttons.zoom_in);assert(live_map97.level==1 and live_map97.center_plan.distance_to(live_map97.world_to_plan(player.global_position))<.01);await samples97("02-zoom-real-location")
  var b:Button=live_map97.buttons.zoom_in;var p:=b.get_global_rect().get_center();touch97(5,p,true);await ticks97(2);var drag:=InputEventScreenDrag.new();drag.index=5;drag.position=live_map97.map_hit_rect().get_center();drag.relative=drag.position-p;get_viewport().push_input(drag,true);touch97(5,drag.position,false);await frames97();assert(live_map97.level==1 and live_map97.modal_claims.is_empty())
  await tap97(live_map97.buttons.overview);assert(live_map97.level==0 and live_map97.center_plan==Vector2(225,125))
 else:await click97(live_map97.buttons.zoom_in);assert(live_map97.level==1);await click97(live_map97.buttons.overview);assert(live_map97.level==0)
 await close97(true);var prior:int=live_map97.requests;perf97.closed_after=await profile97();assert(live_map97.requests==prior and live_map97.sub.render_target_update_mode==SubViewport.UPDATE_DISABLED)
 lookdev_mode=false
 await walk_a30(home_target(3.9,15.),"A97 actual lawn");await walk_a30(home_target(3.35,11.7),"A97 actual ramp");var ramp:=player.global_position;assert(ramp.distance_to(before)>.5)
 await open97();await samples97("03-ramp-walked");await close97()
 # Separate canonical main-gate segment begins at existing road approach;
 # stage is explicit, then genuine walk, E gate opening and public-road crossing.
 await staged_view(Vector2(395.,122.),geometry.v(401.,122.,1.5));await walk_a30(geometry.v(397.25,122.),"A97 actual gate approach");player.set_orientation(-PI*.5,-.16);await ticks97(8)
 if not geometry.main_gate.target_open:assert(player.focused_interactable==geometry.main_gate);await tap_a30("interact");await ticks97(90)
 assert(geometry.main_gate.target_open and not geometry.main_gate.moving);await walk_a30(geometry.v(403.,122.),"A97 actual open gate crossing");await walk_a30(geometry.v(418.,122.),"A97 actual public road")
 await open97();await samples97("04-public-road-walked");assert(live_map97.status.plan.x>417.5 and live_map97.status.heading.x>.8);await close97()
 # Real source-car seat raycast/mount, not mock actor position. Vehicle
 # drive direction is +basis.z per source (walking uses -basis.z).
 var car:PrivateCarA50=cars.values()[0];await mount_car_a50(car);assert(car.has_driver())
 await open97();await samples97("05-actual-mounted-vehicle");assert(live_map97.status.mode=="Car" and live_map97.status.world.distance_to(car.global_position)<.01);await close97();assert(car.has_driver() and not player.control_enabled)
 assert(results97.size()>=4 and live_map97.requests>0 if DisplayServer.get_name()!="headless" else results97.size()>=4)
 var f:=FileAccess.open(out97.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":DisplayServer.get_name()!="headless","fixed_performance":perf97,"samples":results97,"physical_route":route_a30,"closed_render_disabled":true,"live_marker_independent":true,"actual_vehicle_marker":true,"modal_touch_count":live_map97.modal_touch_count,"map_hud_preserved":true,"physical_android":false,"a55_unchanged":true,"diagnostic_only":true},"\t"));f.close()
 print("A97_ACTUAL_LIVE_MAP_PASS ",results97.size());get_tree().quit()
