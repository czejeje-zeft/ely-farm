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
 var overview:=Button.new();overview.text="Overview";overview.tooltip_text="Return to full estate";overview.custom_minimum_size=Vector2(100,38);overview.focus_mode=Control.FOCUS_NONE;header.add_child(overview);overview.pressed.connect(recenter)
 if mobile and is_instance_valid(estate.mobile84):
  estate.mobile84.style_button(zoom_out,76.,72.,20);estate.mobile84.style_button(zoom_in,76.,72.,20);estate.mobile84.style_button(overview,126.,72.,20)
 buttons={"zoom_out":zoom_out,"zoom_in":zoom_in,"overview":overview}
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
 else:sub.render_target_update_mode=SubViewport.UPDATE_DISABLED;elapsed=0.;modal_claims.clear()
func map_hit_rect()->Rect2:
 var r:=canvas.image_rect();return Rect2(canvas.global_position+r.position,r.size)
func screen_to_plan(point:Vector2)->Vector2:
 var r:=map_hit_rect();var pixel:Vector2=(point-r.position)/r.size*Vector2(sub.size)
 return center_plan+(pixel-Vector2(sub.size)*.5)*(camera.size/float(sub.size.y))
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:modal_claims.clear()
func _input(event:InputEvent)->void:
 if not mobile:return
 if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION and (observed_open or Time.get_ticks_msec()<suppress_emulation_until):get_viewport().set_input_as_handled();return
 if not observed_open:return
 if event is InputEventScreenTouch:
  suppress_emulation_until=Time.get_ticks_msec()+180
  if event.pressed:
   var selected:Button
   for b:Button in buttons.values():
    if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(event.position):selected=b;break
   modal_claims[event.index]=selected
  elif modal_claims.has(event.index):
   var b:Button=modal_claims[event.index];modal_claims.erase(event.index)
   if is_instance_valid(b) and not b.disabled and b.is_visible_in_tree() and b.get_global_rect().has_point(event.position):modal_touch_count+=1;b.pressed.emit()
  get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag:
  if modal_claims.has(event.index):
   var b:Button=modal_claims[event.index]
   if is_instance_valid(b) and not b.get_global_rect().has_point(event.position):modal_claims[event.index]=null
  get_viewport().set_input_as_handled()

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
 update_marker();elapsed+=dt
 if elapsed>=SNAPSHOT_PERIOD:elapsed=0.;request_snapshot("cadence")
func change_zoom(delta:int)->void:
 level=clampi(level+delta,0,ZOOM_LEVELS.size()-1)
 center_plan=OVERVIEW_CENTER if level==0 else world_to_plan(actor().position)
 update_camera();update_marker();request_snapshot("zoom");elapsed=0.
func recenter()->void:
 level=0;center_plan=OVERVIEW_CENTER;update_camera();update_marker();request_snapshot("overview");elapsed=0.
func metrics()->Dictionary:
 return {"map_open":observed_open,"update_mode":sub.render_target_update_mode,"render_requests":requests,"marker_updates":marker_updates,"snapshot_period_s":SNAPSHOT_PERIOD,"camera_position":str(camera.global_position),"real_shared_world":sub.world_3d==estate.get_viewport().world_3d,"main_camera_still_same":estate.get_viewport().get_camera_3d()==root_camera_before,"viewport_resolution":[sub.size.x,sub.size.y],"extent_m":[camera.size*float(sub.size.x)/float(sub.size.y),camera.size],"map_status":status.duplicate(true),"plan_numeric":[status.plan.x,status.plan.y] if not status.is_empty() else [],"pixel_numeric":[status.viewport_pixel.x,status.viewport_pixel.y] if not status.is_empty() else [],"heading_numeric":[status.heading.x,status.heading.y] if not status.is_empty() else [],"request_reasons":request_reasons.duplicate(),"modal_touch_count":modal_touch_count,"modal_claim_count":modal_claims.size(),"visible_rect":canvas.get_global_rect(),"image_rect":canvas.image_rect()}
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
  if raw!=p:vec=(raw-p).normalized()
  draw_circle(p,13.5,Color(0.025,.10,.075,.90));draw_arc(p,12.5,0.,TAU,32,ink,1.4,true)
  var tip:=p+vec*12.;var base:=p-vec*7.;var side:=Vector2(-vec.y,vec.x)*6.
  draw_colored_polygon(PackedVector2Array([tip,base+side,p-vec*3.,base-side]),accent);draw_polyline(PackedVector2Array([tip,base+side,p-vec*3.,base-side,tip]),Color("#123d31"),1.1,true)
  var coords:Vector2=d.plan;var text:="%s  |  X %.1f m  Z %.1f m"%[d.mode,coords.x,coords.y]
  if raw!=p:text+="  /  off map"
  var box_width:float=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20.
  var start:=area.position+Vector2(12.,12.);draw_rect(Rect2(start,Vector2(box_width,32)),Color(.025,.07,.05,.84));label_line(start+Vector2(10,21),text,15)
  # Map compass N is fixed upward because camera up vector is world -Z.
  var compass:=Vector2(area.end.x-27,area.position.y+32);draw_circle(compass,20.,Color(.025,.07,.05,.84));draw_colored_polygon(PackedVector2Array([compass+Vector2(0,-13),compass+Vector2(-6,5),compass+Vector2(0,2),compass+Vector2(6,5)]),ink);label_line(compass+Vector2(-5,15),"N",11)
  var meter:float=50. if d.extent_m>=140. else 20.;var length:=meter/float(d.meters_per_pixel)*area.size.y/float(controller.sub.size.y)
  var line_start:=Vector2(area.position.x+14,area.end.y-24);draw_rect(Rect2(line_start-Vector2(8,24),Vector2(length+30.,40.)),Color(.025,.07,.05,.80));draw_line(line_start,line_start+Vector2(length,0),ink,3.,true)
  for t in [0.,length]:draw_line(line_start+Vector2(t,-5),line_start+Vector2(t,5),ink,1.5,true)
  label_line(line_start+Vector2(0,-9),"%d m"%int(meter),13)
