extends Node3D
## Actual A97 production helper, exact source modal structure/A84 style and
## actual S9 EstatePlayer input ownership. Tiny world fixture; headless only.
const Map=preload("res://estate_live_aerial_map_a97.gd")
const Actor=preload("res://estate_player.gd")
const Mobile=preload("res://mobile_hud_a84r2.gd")
var player:EstatePlayer
var map_ui:Control
var mobile84:Mobile
var tractor:Node3D
var map:Map
var mobile_mode:=false
var margin:MarginContainer
var car:Node3D
var assertions:=0
var layout_receipts:Array=[]
class TractorStub extends Node3D:
 func has_driver()->bool:return false
func use_mobile_hud()->bool:return mobile_mode
func active_car()->Node3D:return car
func active_bike()->Node3D:return null
func toggle_map()->void:
 map_ui.visible=not map_ui.visible;player.set_control(not map_ui.visible)
func frames(n:int=3)->void:
 for i in range(n):await get_tree().process_frame
func expect(ok:bool,label:String)->void:
 assert(ok,label);assertions+=1
func make_map()->void:
 map_ui=Control.new();add_child(map_ui);map_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var bg:=ColorRect.new();bg.color=Color(.03,.07,.05,.92);map_ui.add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 margin=MarginContainer.new();map_ui.add_child(margin);margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,18)
 var box:=VBoxContainer.new();margin.add_child(box);var row:=HBoxContainer.new();box.add_child(row)
 var title:=Label.new();title.text="Rev07 · 10 ha · canonical estate plan";title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(title)
 var close:=Button.new();close.text="Close";close.custom_minimum_size=Vector2(100,38);row.add_child(close);close.pressed.connect(toggle_map)
 var image:=TextureRect.new();image.texture=load("res://denah.png");image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(image)
 if mobile_mode:mobile84.style_button(close,126.,72.,20)
 map_ui.hide()
func mouse_button(code:int,point:Vector2,down:bool)->void:
 var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=code;e.pressed=down;get_viewport().push_input(e,true)
func mouse_motion(point:Vector2,delta:Vector2)->void:
 var e:=InputEventMouseMotion.new();e.position=point;e.global_position=point;e.relative=delta;get_viewport().push_input(e,true)
func click(b:Button)->void:
 var p:=b.get_global_rect().get_center();mouse_motion(p,Vector2.ZERO);mouse_button(MOUSE_BUTTON_LEFT,p,true);await frames(2);mouse_button(MOUSE_BUTTON_LEFT,p,false);await frames()
func touch(id:int,p:Vector2,down:bool,cancelled:bool=false)->void:
 var e:=InputEventScreenTouch.new();e.index=id;e.position=p;e.pressed=down;e.canceled=cancelled;get_viewport().push_input(e,true)
func drag(id:int,p:Vector2,delta:Vector2)->void:
 var e:=InputEventScreenDrag.new();e.index=id;e.position=p;e.relative=delta;get_viewport().push_input(e,true)
func tap(b:Button)->void:
 var p:=b.get_global_rect().get_center();touch(9,p,true);await frames(2);touch(9,p,false);await frames()
func app_notice(code:int)->void:
 player.notification(code);map.notification(code)
func unchanged(pos:Vector3,angle:float,cam:Camera3D)->void:
 expect(player.global_position.is_equal_approx(pos) and is_equal_approx(player.yaw,angle),"map moved actual player")
 expect(player.touch_move_id==-1 and player.touch_look_id==-1,"map leaked touch into actor")
 expect(get_viewport().get_camera_3d()==cam and map.metrics().real_shared_world,"main camera or World3D changed")
 expect(map.status.projection_error_px<.05 and map.status.heading.distance_to(map.status.source_heading)<.001,"marker projection or heading mismatch")
func check_bounds()->void:
 expect(map.center_plan.x>=map.MAP_CENTER_MIN.x and map.center_plan.x<=map.MAP_CENTER_MAX.x and map.center_plan.y>=map.MAP_CENTER_MIN.y and map.center_plan.y<=map.MAP_CENTER_MAX.y,"map centre outside canonical overview")
func run_desktop()->void:
 var origin:=player.global_position;var angle:=player.yaw;var cam:=get_viewport().get_camera_3d()
 toggle_map();await frames()
 expect(map.level==0 and map.center_plan==Vector2(225,125) and map.requests==0,"initial overview or headless render claim")
 await click(map.buttons.zoom_in);expect(map.level==1 and map.center_plan.distance_to(map.world_to_plan(origin))<.001,"legacy actor-centered zoom")
 var r:=map.map_hit_rect();var start:=r.get_center();var delta:=Vector2(42.,-26.);var before:=map.center_plan
 mouse_button(MOUSE_BUTTON_LEFT,start,true);mouse_motion(start+delta,delta);mouse_button(MOUSE_BUTTON_LEFT,start+delta,false);await frames()
 expect(map.center_plan.distance_to(before-delta*220./r.size.y)<.01 and map.pan_updates==1,"mouse drag pan geometry")
 var point:=r.get_center()+Vector2(35.,18.);var anchor:=map.screen_to_plan(point)
 mouse_button(MOUSE_BUTTON_WHEEL_UP,point,true);mouse_button(MOUSE_BUTTON_WHEEL_UP,point,false);await frames()
 expect(map.level==2 and map.screen_to_plan(point).distance_to(anchor)<.01,"wheel pointer anchored zoom")
 await click(map.buttons.locate);expect(map.level==2 and map.center_plan.distance_to(map.world_to_plan(origin))<.001,"locate retained zoom")
 # Force huge gesture outside canvas; release still belongs to map and
 # clamped centre stays within source overview coordinates.
 r=map.map_hit_rect();start=r.get_center();mouse_button(MOUSE_BUTTON_LEFT,start,true);mouse_motion(start+Vector2(5000.,5000.),Vector2(5000.,5000.));mouse_button(MOUSE_BUTTON_LEFT,start+Vector2(5000.,5000.),false);await frames();check_bounds()
 before=map.center_plan;mouse_button(MOUSE_BUTTON_LEFT,start,true);app_notice(NOTIFICATION_APPLICATION_FOCUS_OUT)
 mouse_motion(start+Vector2(60,20),Vector2(60,20));mouse_button(MOUSE_BUTTON_LEFT,start+Vector2(60,20),false);await frames()
 expect(map.center_plan==before and not map.mouse_dragging,"focus-out stale mouse moved map")
 app_notice(NOTIFICATION_APPLICATION_PAUSED);app_notice(NOTIFICATION_APPLICATION_FOCUS_IN)
 mouse_button(MOUSE_BUTTON_WHEEL_DOWN,start,true);await frames()
 expect(map.level==2,"focus-in while still suspended accepted wheel")
 app_notice(NOTIFICATION_APPLICATION_RESUMED);await click(map.buttons.overview);expect(map.level==0 and map.center_plan==Vector2(225,125),"overview reset")
 unchanged(origin,angle,cam)
 await click(map.buttons.close);expect(not map_ui.visible and not map.observed_open and map.sub.render_target_update_mode==SubViewport.UPDATE_DISABLED and map.modal_claims.is_empty(),"desktop close state")
func run_mobile()->void:
 var origin:=player.global_position;var angle:=player.yaw;var cam:=get_viewport().get_camera_3d()
 toggle_map();await frames()
 for dims in [Vector2i(1280,576),Vector2i(960,540),Vector2i(720,360)]:
  get_window().size=dims;await frames(6)
  var pads={"left":24.,"right":22.,"top":12.,"bottom":16.};mobile84.apply_margin(margin,pads);await frames(5)
  var view:=get_viewport().get_visible_rect();var safe:=Rect2(view.position+Vector2(24,12),view.size-Vector2(46,28))
  expect(safe.grow(1.).encloses(map.map_hit_rect()),"map canvas outside safe area")
  for b:Button in map.buttons.values():expect(safe.grow(1.).encloses(b.get_global_rect()) and b.size.x>=70. and b.size.y>=70.,"unsafe or small map control "+b.text)
  layout_receipts.append({"view":str(view),"image_rect":str(map.map_hit_rect()),"controls":map.buttons.size(),"safe":true})
 get_window().size=Vector2i(1280,576);await frames(5)
 await tap(map.buttons.zoom_in);expect(map.level==1,"mobile actual zoom")
 var r:=map.map_hit_rect();var start:=r.get_center();var delta:=Vector2(-52.,22.);var before:=map.center_plan
 touch(1,start,true);drag(1,start+delta,delta);touch(1,start+delta,false);await frames()
 expect(map.center_plan.distance_to(before-delta*220./r.size.y)<.01,"finger pan geometry")
 var left:=r.get_center()-Vector2(50,0);var right:=r.get_center()+Vector2(50,0)
 touch(2,left,true);touch(3,right,true)
 var new_right:=right+Vector2(45,0);var midpoint:Vector2=(left+new_right)*.5;var anchor:=map.screen_to_plan(midpoint)
 drag(3,new_right,new_right-right);await frames()
 expect(map.level==2 and map.screen_to_plan(midpoint).distance_to(anchor)<.02,"pinch zoom anchored midpoint")
 touch(2,left,false);touch(3,new_right,false);await frames()
 expect(map.map_touches.is_empty(),"pinch stale ids")
 var b:=map.buttons.zoom_in as Button;var point:=b.get_global_rect().get_center();var level:=map.level
 touch(4,point,true);touch(4,point,false,true);await frames()
 expect(map.level==level and map.rejected_canceled_taps==1,"system-canceled zoom executed")
 touch(4,point,true);drag(4,r.get_center(),r.get_center()-point);touch(4,r.get_center(),false);await frames()
 expect(map.level==level and map.modal_claims.is_empty(),"button drag-out executed zoom")
 var locate_point:Vector2=map.buttons.locate.get_global_rect().get_center();var locates:=map.locate_updates
 touch(5,locate_point,true);app_notice(NOTIFICATION_APPLICATION_FOCUS_OUT);app_notice(NOTIFICATION_APPLICATION_PAUSED);app_notice(NOTIFICATION_APPLICATION_FOCUS_IN)
 touch(5,locate_point,false);await frames()
 expect(map.locate_updates==locates and map.modal_claims.is_empty() and map.map_touches.is_empty(),"stale mobile release during suspend")
 app_notice(NOTIFICATION_APPLICATION_RESUMED);await tap(map.buttons.locate)
 expect(map.locate_updates==locates+1 and map.level==level and map.center_plan.distance_to(map.world_to_plan(origin))<.001,"fresh resumed locate")
 # Live actor marker comes from the actual transform, independent of the
 # aerial camera; staged scene fixture location, not a GPS or real walk claim.
 player.global_position+=Vector3(5,0,-7);player.set_orientation(-PI*.5,0.);await frames()
 expect(map.status.plan.distance_to(map.world_to_plan(player.global_position))<.001 and map.status.heading.x>.99,"live position/orientation did not update")
 car=Node3D.new();add_child(car);car.global_position=Vector3(210,0,5);car.rotation.y=PI*.5;await frames()
 expect(map.status.mode=="Car" and map.status.world==car.global_position and map.status.heading.x>.99,"vehicle source position/heading")
 car.free();car=null;player.global_position=origin;player.set_orientation(angle,0.);await frames();unchanged(origin,angle,cam)
 await tap(map.buttons.overview);expect(map.level==0 and map.center_plan==Vector2(225,125),"mobile overview reset")
 await tap(map.buttons.close);expect(not map_ui.visible and not map.observed_open and player.control_enabled and map.sub.render_target_update_mode==SubViewport.UPDATE_DISABLED,"actual modal close")
func _ready()->void:call_deferred("run")
func run()->void:
 # Run separately per platform mode to avoid two map controllers owning input.
 mobile_mode="--s16-mobile" in OS.get_cmdline_user_args()
 get_window().size=Vector2i(1280,576);await frames(4)
 player=Actor.new();add_child(player);player.set_physics_process(false);player.global_position=Vector3(-75,0,-80);player.set_orientation(-.6,0.)
 tractor=TractorStub.new();add_child(tractor)
 mobile84=Mobile.new();add_child(mobile84);make_map()
 map=Map.new();add_child(map);map.install(self);await frames(5)
 expect(not map.actual_render and map.sub.world_3d==get_viewport().world_3d and map.sub.render_target_update_mode==SubViewport.UPDATE_DISABLED,"shared world and no headless render claim")
 if mobile_mode:await run_mobile()
 else:await run_desktop()
 expect(map.requests==0,"headless render request claim")
 print("S16_ACTUAL_MAP_NAV_INPUT_STATE_PASS ",JSON.stringify({"mobile":mobile_mode,"assertions":assertions,"pan_updates":map.pan_updates,"gesture_zoom_updates":map.gesture_zoom_updates,"locate_updates":map.locate_updates,"safe_layouts":layout_receipts,"headless_no_pixel_claim":true,"physical_android":false}))
 get_tree().quit(0)
