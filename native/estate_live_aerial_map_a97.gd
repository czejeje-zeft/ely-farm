extends Node
## A97 genuine live orthographic map: one shared estate World3D, isolated
## offscreen camera, north-up planar projection. Never move main camera/player
## or modify terrain, vegetation LOD, climate, collision or protected residence.
const OVERVIEW_CENTER:=Vector2(225.,125.)
const OVERVIEW_HEIGHT:=300.
const SNAPSHOT_PERIOD:=3.0
const DESKTOP_RES:=Vector2i(960,576)
const MOBILE_RES:=Vector2i(640,384)
const ZOOM_LEVELS:Array[float]=[300.,220.,140.,80.]
# Same canonical A97 overview footprint (-25,-25) to (475,275) m.
# Clamp the camera centre, not the whole zoom footprint: preserves exact
# player centering close to estate/river borders. Overview always fixed.
const MAP_CENTER_MIN:=Vector2(-25.,-25.)
const MAP_CENTER_MAX:=Vector2(475.,275.)
const PAN_PERIOD_DESKTOP:=.10
const PAN_PERIOD_MOBILE:=.16
const PINCH_RATIO:=1.22
var estate:Node
var map_panel:Control
var canvas:MapView
var sub:SubViewport
var camera:Camera3D
var root_camera_before:Camera3D
var level:int=0
var center_plan:=OVERVIEW_CENTER
var elapsed:float=0.
var requests:int=0
var marker_updates:int=0
var observed_open:bool=false
var actual_render:bool=false
var status:Dictionary={}
var mobile:bool=false
var request_reasons:Array[String]=[]
var buttons:Dictionary={}
var modal_claims:Dictionary={}
var modal_touch_count:int=0
var suppress_emulation_until:int=0
var map_touches:Dictionary={}
var mouse_dragging:=false
var mouse_last:=Vector2.ZERO
var pinch_reference:float=0.
var pending_pan:=Vector2.ZERO
var pan_elapsed:float=PAN_PERIOD_DESKTOP
var manual_navigation:=false
var app_focused:=true
var app_resumed:=true
var pan_updates:int=0
var gesture_zoom_updates:int=0
var locate_updates:int=0
var rejected_canceled_taps:int=0
func world_to_plan(p:Vector3)->Vector2:return Vector2(p.x+200.,p.z+125.)
func plan_to_world(p:Vector2,y:float=0.)->Vector3:return Vector3(p.x-200.,y,p.y-125.)
func aspect_fit(container:Vector2,texture_size:Vector2)->Rect2:
 var s:=minf(container.x/texture_size.x,container.y/texture_size.y);var fitted:=texture_size*s
 return Rect2((container-fitted)*.5,fitted)
func analytic_pixel(plan:Vector2,extent:float,center:Vector2,viewport_size:Vector2)->Vector2:
 # Orthographic camera KEEP_HEIGHT, world x east/right and z south/down.
 var mpp:=extent/viewport_size.y
 return viewport_size*.5+(plan-center)/mpp
func install(world:Node)->void:
 estate=world;map_panel=estate.map_ui;mobile=estate.use_mobile_hud();actual_render=DisplayServer.get_name()!="headless"
 var old:TextureRect
 for node in map_panel.find_children("*","TextureRect",true,false):
  var rect:=node as TextureRect
  if rect.texture and rect.texture.resource_path.ends_with("denah.png"):
   assert(old==null);old=rect
 assert(old!=null,"exact original static map image")
 # Keep original close button, map modal, keyboard routing, pause and HUD.
 var parent:=old.get_parent();var at:=old.get_index();old.hide();parent.remove_child(old);old.queue_free()
 for node in map_panel.find_children("*","Label",true,false):
  if node.text.contains("canonical estate plan"):node.text="Estate / Live aerial"
 var header:HBoxContainer
 for node in map_panel.find_children("*","HBoxContainer",true,false):
  header=node;break
 assert(header!=null)
 var zoom_out:=Button.new();zoom_out.text="−";zoom_out.tooltip_text="Zoom out";zoom_out.custom_minimum_size=Vector2(46,38);zoom_out.focus_mode=Control.FOCUS_NONE;header.add_child(zoom_out);zoom_out.pressed.connect(func():change_zoom(-1))
 var zoom_in:=Button.new();zoom_in.text="+";zoom_in.tooltip_text="Zoom in";zoom_in.custom_minimum_size=Vector2(46,38);zoom_in.focus_mode=Control.FOCUS_NONE;header.add_child(zoom_in);zoom_in.pressed.connect(func():change_zoom(1))
 var overview:=Button.new();overview.text="All" if mobile else "Overview";overview.tooltip_text="Return to full estate";overview.custom_minimum_size=Vector2(88 if mobile else 100,38);overview.focus_mode=Control.FOCUS_NONE;header.add_child(overview);overview.pressed.connect(recenter)
 var locate:=Button.new();locate.text="Me" if mobile else "Locate";locate.tooltip_text="Center player at current zoom";locate.custom_minimum_size=Vector2(80 if mobile else 88,38);locate.focus_mode=Control.FOCUS_NONE;header.add_child(locate);locate.pressed.connect(locate_actor)
 # Retain the name where space allows; narrow landscape header must not
 # force the actual controls outside the safe area.
 for l in header.get_children():
  if l is Label:l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 if mobile and is_instance_valid(estate.mobile84):
  estate.mobile84.style_button(zoom_out,76.,72.,20);estate.mobile84.style_button(zoom_in,76.,72.,20);estate.mobile84.style_button(overview,88.,72.,20);estate.mobile84.style_button(locate,80.,72.,20)
 buttons={"zoom_out":zoom_out,"zoom_in":zoom_in,"overview":overview,"locate":locate}
 for b in header.get_children():
  if b is Button and b.text=="Close":buttons["close"]=b;header.move_child(b,header.get_child_count()-1);break
 assert(buttons.has("close"))
 sub=SubViewport.new();sub.name="ActualEstateMapViewport";sub.size=MOBILE_RES if mobile else DESKTOP_RES;sub.own_world_3d=false;sub.world_3d=estate.get_viewport().world_3d;sub.gui_disable_input=true;sub.audio_listener_enable_3d=false;sub.render_target_update_mode=SubViewport.UPDATE_DISABLED;sub.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS;sub.msaa_3d=Viewport.MSAA_DISABLED;add_child(sub)
 camera=Camera3D.new();camera.name="NorthUpAerialCamera";camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.keep_aspect=Camera3D.KEEP_HEIGHT;camera.near=.1;camera.far=600.;camera.size=OVERVIEW_HEIGHT;sub.add_child(camera);camera.make_current();update_camera()
 canvas=MapView.new();canvas.name="LiveAerialMapCanvas";canvas.controller=self;canvas.size_flags_vertical=Control.SIZE_EXPAND_FILL;canvas.size_flags_horizontal=Control.SIZE_EXPAND_FILL;canvas.custom_minimum_size=Vector2(120,100);canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(canvas);parent.move_child(canvas,at)
 map_panel.visibility_changed.connect(visibility_changed)
 if map_panel.visible:visibility_changed()
 else:sub.render_target_update_mode=SubViewport.UPDATE_DISABLED
 assert(estate.get_viewport().world_3d==sub.world_3d,"map must use same actual world")
func update_camera()->void:
 var where:=plan_to_world(center_plan,320.);camera.global_position=where;camera.look_at(plan_to_world(center_plan),Vector3.FORWARD);camera.size=ZOOM_LEVELS[level]
func visibility_changed()->void:
 observed_open=map_panel.is_visible_in_tree()
 if observed_open:
  root_camera_before=estate.get_viewport().get_camera_3d();elapsed=0.;request_snapshot("open");update_marker()
 else:sub.render_target_update_mode=SubViewport.UPDATE_DISABLED;elapsed=0.;clear_gestures()
func map_hit_rect()->Rect2:
 var r:=canvas.image_rect();return Rect2(canvas.global_position+r.position,r.size)
func screen_to_plan(point:Vector2)->Vector2:
 var r:=map_hit_rect()
 if r.size.x<1. or r.size.y<1.:return center_plan
 var pixel:Vector2=(point-r.position)/r.size*Vector2(sub.size)
 return center_plan+(pixel-Vector2(sub.size)*.5)*(camera.size/float(sub.size.y))
func input_available()->bool:
 if not observed_open or not app_focused or not app_resumed:return false
 var p:Variant=estate.get("player")
 return not is_instance_valid(p) or not p.has_method("application_input_available") or bool(p.application_input_available())
func clear_gestures()->void:
 modal_claims.clear();map_touches.clear();mouse_dragging=false;pinch_reference=0.;pending_pan=Vector2.ZERO
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:app_focused=false;clear_gestures()
 elif what==NOTIFICATION_APPLICATION_FOCUS_IN:app_focused=true;clear_gestures()
 elif what==NOTIFICATION_APPLICATION_PAUSED:app_resumed=false;clear_gestures()
 elif what==NOTIFICATION_APPLICATION_RESUMED:app_resumed=true;clear_gestures()
func clamp_map_center(p:Vector2)->Vector2:
 return Vector2(clampf(p.x,MAP_CENTER_MIN.x,MAP_CENTER_MAX.x),clampf(p.y,MAP_CENTER_MIN.y,MAP_CENTER_MAX.y))
func commit_navigation(reason:String)->void:
 update_camera();update_marker();request_snapshot(reason);elapsed=0.;pan_elapsed=0.
func flush_pan()->void:
 if pending_pan.length_squared()<.0000001:return
 var next:=clamp_map_center(center_plan+pending_pan);pending_pan=Vector2.ZERO
 if level==0 or next.is_equal_approx(center_plan):return
 center_plan=next;manual_navigation=true;pan_updates+=1;commit_navigation("pan")
func queue_pan(delta:Vector2)->void:
 if not input_available() or level==0:return
 var r:=map_hit_rect()
 if r.size.y<1.:return
 pending_pan-=delta*camera.size/r.size.y
 # Coalesce visual camera/marker changes with snapshot requests instead
 # of moving the marker across an old unrendered aerial image every event.
 if pan_elapsed>=(PAN_PERIOD_MOBILE if mobile else PAN_PERIOD_DESKTOP):flush_pan()
func zoom_at(point:Vector2,delta:int)->void:
 if not input_available():return
 flush_pan()
 var new_level:=clampi(level+delta,0,ZOOM_LEVELS.size()-1)
 if new_level==level:return
 var r:=map_hit_rect()
 if r.size.x<1. or r.size.y<1.:return
 var anchor:=screen_to_plan(point);var ratio:Vector2=(point-r.position)/r.size-Vector2(.5,.5)
 level=new_level
 var extent:float=ZOOM_LEVELS[level]
 var aspect:float=float(sub.size.x)/float(sub.size.y)
 center_plan=OVERVIEW_CENTER if level==0 else clamp_map_center(anchor-Vector2(ratio.x*extent*aspect,ratio.y*extent))
 manual_navigation=level>0;gesture_zoom_updates+=1;commit_navigation("gesture-zoom")
func _input(event:InputEvent)->void:
 # Suppress generated mouse input from a previously owned touch even when
 # the map has just closed, preserving the underlying S9 gameplay router.
 if mobile and event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION and (observed_open or Time.get_ticks_msec()<suppress_emulation_until):
  get_viewport().set_input_as_handled();return
 if not observed_open:return
 if not input_available():
  if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse:get_viewport().set_input_as_handled()
  return
 if mobile:
  if event is InputEventScreenTouch:
   suppress_emulation_until=Time.get_ticks_msec()+180
   if event.canceled:
    if modal_claims.has(event.index):rejected_canceled_taps+=1
    modal_claims.erase(event.index);map_touches.erase(event.index);pinch_reference=0.;pending_pan=Vector2.ZERO
    get_viewport().set_input_as_handled();return
   if event.pressed:
    var selected:Button
    for b:Button in buttons.values():
     if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(event.position):selected=b;break
    if selected!=null:modal_claims[event.index]=selected
    elif map_hit_rect().has_point(event.position) and map_touches.size()<2:
     map_touches[event.index]=event.position
     if map_touches.size()==2:
      flush_pan();var points:=map_touches.values();pinch_reference=Vector2(points[0]).distance_to(Vector2(points[1]))
   else:
    if modal_claims.has(event.index):
     var b:Button=modal_claims[event.index];modal_claims.erase(event.index)
     if is_instance_valid(b) and not b.disabled and b.is_visible_in_tree() and b.get_global_rect().has_point(event.position):modal_touch_count+=1;b.pressed.emit()
    elif map_touches.has(event.index):
     map_touches.erase(event.index);pinch_reference=0.;flush_pan()
   get_viewport().set_input_as_handled()
  elif event is InputEventScreenDrag:
   if modal_claims.has(event.index):
    var b:Button=modal_claims[event.index]
    if is_instance_valid(b) and not b.get_global_rect().has_point(event.position):modal_claims[event.index]=null
   elif map_touches.has(event.index):
    var last:Vector2=map_touches[event.index];map_touches[event.index]=event.position
    if map_touches.size()==1:queue_pan(event.position-last)
    elif map_touches.size()==2:
     var points:=map_touches.values();var distance:float=Vector2(points[0]).distance_to(Vector2(points[1]))
     if pinch_reference<4.:pinch_reference=distance
     elif distance>=pinch_reference*PINCH_RATIO or distance<=pinch_reference/PINCH_RATIO:
      var midpoint:Vector2=(Vector2(points[0])+Vector2(points[1]))*.5
      zoom_at(midpoint,1 if distance>pinch_reference else -1);pinch_reference=distance
   get_viewport().set_input_as_handled()
  return
 # Desktop: consume only map-canvas drag/wheel; leave header native GUI,
 # M/Escape routing and normal gameplay shortcuts to original owner.
 if event is InputEventMouseButton:
  if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and map_hit_rect().has_point(event.position):
   if event.pressed:zoom_at(event.position,1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
   get_viewport().set_input_as_handled()
  elif event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed and map_hit_rect().has_point(event.position):
    mouse_dragging=true;mouse_last=event.position;get_viewport().set_input_as_handled()
   elif not event.pressed and mouse_dragging:
    mouse_dragging=false;flush_pan();get_viewport().set_input_as_handled()
 elif event is InputEventMouseMotion and mouse_dragging:
  var d:Vector2=event.position-mouse_last;mouse_last=event.position;queue_pan(d);get_viewport().set_input_as_handled()
func request_snapshot(reason:String)->void:
 if not observed_open or not actual_render:return
 sub.render_target_update_mode=SubViewport.UPDATE_ONCE;requests+=1;request_reasons.append(reason)
 if request_reasons.size()>32:request_reasons.pop_front()
func actor()->Dictionary:
 var a:Node3D=estate.player;var mode:String="Walking";var vehicle:bool=false
 var car:Node3D=estate.active_car();var bike:Node3D=estate.active_bike()
 if is_instance_valid(car):a=car;mode="Car";vehicle=true
 elif is_instance_valid(bike):a=bike;mode="Motorcycle";vehicle=true
 elif estate.tractor.has_driver():a=estate.tractor;mode="Tractor";vehicle=true
 var direction:=a.global_transform.basis.z*(1. if vehicle else -1.)
 direction.y=0.;direction=direction.normalized()
 return {"node":a,"position":a.global_position,"heading":direction,"mode":mode}
func update_marker()->void:
 if not observed_open:return
 var p:=actor();var world:Vector3=p.position;var head:Vector3=p.heading
 var uv:=camera.unproject_position(world);var arrow:=camera.unproject_position(world+head*6.)-uv
 var expected:=analytic_pixel(world_to_plan(world),camera.size,center_plan,Vector2(sub.size));var error:=uv.distance_to(expected)
 status={"plan":world_to_plan(world),"world":world,"viewport_pixel":uv,"analytic_pixel":expected,"projection_error_px":error,"heading":arrow.normalized(),"source_heading":Vector2(head.x,head.z),"mode":p.mode,"node":str(p.node.get_path()),"extent_m":camera.size,"meters_per_pixel":camera.size/float(sub.size.y),"center_plan":center_plan,"resolution":sub.size,"same_world":sub.world_3d==estate.get_viewport().world_3d}
 marker_updates+=1;canvas.queue_redraw()
func _process(dt:float)->void:
 if not observed_open:return
 pan_elapsed+=dt
 if pending_pan.length_squared()>.0000001 and pan_elapsed>=(PAN_PERIOD_MOBILE if mobile else PAN_PERIOD_DESKTOP) and input_available():flush_pan()
 update_marker();elapsed+=dt
 if elapsed>=SNAPSHOT_PERIOD:elapsed=0.;request_snapshot("cadence")
func change_zoom(delta:int)->void:
 if not input_available():return
 flush_pan()
 var next:=clampi(level+delta,0,ZOOM_LEVELS.size()-1)
 if next==level:return
 level=next
 if level==0:center_plan=OVERVIEW_CENTER;manual_navigation=false
 elif not manual_navigation:center_plan=clamp_map_center(world_to_plan(actor().position))
 commit_navigation("zoom")
func recenter()->void:
 if not input_available():return
 pending_pan=Vector2.ZERO;level=0;center_plan=OVERVIEW_CENTER;manual_navigation=false;commit_navigation("overview")
func locate_actor()->void:
 if not input_available():return
 pending_pan=Vector2.ZERO;center_plan=OVERVIEW_CENTER if level==0 else clamp_map_center(world_to_plan(actor().position))
 manual_navigation=false;locate_updates+=1;commit_navigation("locate")
func metrics()->Dictionary:
 return {"map_open":observed_open,"update_mode":sub.render_target_update_mode,"render_requests":requests,"marker_updates":marker_updates,"snapshot_period_s":SNAPSHOT_PERIOD,"camera_position":str(camera.global_position),"real_shared_world":sub.world_3d==estate.get_viewport().world_3d,"main_camera_still_same":estate.get_viewport().get_camera_3d()==root_camera_before,"viewport_resolution":[sub.size.x,sub.size.y],"extent_m":[camera.size*float(sub.size.x)/float(sub.size.y),camera.size],"map_status":status.duplicate(true),"plan_numeric":[status.plan.x,status.plan.y] if not status.is_empty() else [],"pixel_numeric":[status.viewport_pixel.x,status.viewport_pixel.y] if not status.is_empty() else [],"heading_numeric":[status.heading.x,status.heading.y] if not status.is_empty() else [],"request_reasons":request_reasons.duplicate(),"modal_touch_count":modal_touch_count,"modal_claim_count":modal_claims.size(),"map_touch_count":map_touches.size(),"mouse_dragging":mouse_dragging,"pending_pan":str(pending_pan),"pan_updates":pan_updates,"gesture_zoom_updates":gesture_zoom_updates,"locate_updates":locate_updates,"rejected_canceled_taps":rejected_canceled_taps,"map_center_bounds":[MAP_CENTER_MIN,MAP_CENTER_MAX],"visible_rect":canvas.get_global_rect(),"image_rect":canvas.image_rect()}
class MapView extends Control:
 var controller:Node
 var ink:=Color("#e7f1e9")
 var dark:=Color("#10251e")
 var accent:=Color("#63eac0")
 func image_rect()->Rect2:
  return controller.aspect_fit(size,Vector2(controller.sub.size)) if is_instance_valid(controller) and is_instance_valid(controller.sub) else Rect2()
 func ui_point(pixel:Vector2,rect:Rect2)->Vector2:return rect.position+pixel/Vector2(controller.sub.size)*rect.size
 func label_line(pos:Vector2,t:String,size_px:int=14)->void:
  var font:=ThemeDB.fallback_font;draw_string(font,pos+Vector2(1,2),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,Color(0,0,0,.9));draw_string(font,pos,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,ink)
 func _draw()->void:
  if not is_instance_valid(controller) or not is_instance_valid(controller.sub):return
  var area:=image_rect()
  if area.size.x<1. or area.size.y<1.:return
  draw_rect(Rect2(Vector2.ZERO,size),Color("#102018"))
  if controller.actual_render:draw_texture_rect(controller.sub.get_texture(),area,false)
  else:draw_rect(area,Color("#35493d"))
  draw_rect(area,Color("#9baea4"),false,1.)
  if controller.status.is_empty():return
  var d:Dictionary=controller.status;var raw:=ui_point(d.viewport_pixel,area);var p:=Vector2(clampf(raw.x,area.position.x+12,area.end.x-12),clampf(raw.y,area.position.y+12,area.end.y-12));var vec:Vector2=d.heading
  if vec.length()<.1:vec=Vector2.UP
  var off_map:bool=not area.has_point(raw)
  if off_map:vec=(raw-p).normalized()
  draw_circle(p,13.5,Color(0.025,.10,.075,.90));draw_arc(p,12.5,0.,TAU,32,ink,1.4,true)
  var tip:=p+vec*12.;var base:=p-vec*7.;var side:=Vector2(-vec.y,vec.x)*6.
  draw_colored_polygon(PackedVector2Array([tip,base+side,p-vec*3.,base-side]),accent);draw_polyline(PackedVector2Array([tip,base+side,p-vec*3.,base-side,tip]),Color("#123d31"),1.1,true)
  var coords:Vector2=d.plan;var text:="%s  |  X %.1f m  Z %.1f m"%[d.mode,coords.x,coords.y]
  if off_map:text+="  /  off map"
  var font_px:int=13 if area.size.x<440. else 15
  var box_width:float=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px).x+20.
  var start:=area.position+Vector2(12.,12.);draw_rect(Rect2(start,Vector2(box_width,32)),Color(.025,.07,.05,.84));label_line(start+Vector2(10,21),text,font_px)
  # Map compass N is fixed upward because camera up vector is world -Z.
  var compass:=Vector2(area.end.x-27,area.position.y+32);draw_circle(compass,20.,Color(.025,.07,.05,.84));draw_colored_polygon(PackedVector2Array([compass+Vector2(0,-13),compass+Vector2(-6,5),compass+Vector2(0,2),compass+Vector2(6,5)]),ink);label_line(compass+Vector2(-5,15),"N",11)
  var meter:float=50. if d.extent_m>=140. else 20.;var length:=meter/float(d.meters_per_pixel)*area.size.y/float(controller.sub.size.y)
  var line_start:=Vector2(area.position.x+14,area.end.y-24);draw_rect(Rect2(line_start-Vector2(8,24),Vector2(length+30.,40.)),Color(.025,.07,.05,.80));draw_line(line_start,line_start+Vector2(length,0),ink,3.,true)
  for t in [0.,length]:draw_line(line_start+Vector2(t,-5),line_start+Vector2(t,5),ink,1.5,true)
  label_line(line_start+Vector2(0,-9),"%d m"%int(meter),13)
