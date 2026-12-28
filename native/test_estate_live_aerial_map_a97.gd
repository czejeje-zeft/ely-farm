extends SceneTree
const Map=preload("res://estate_live_aerial_map_a97.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var helper:=Map.new();root.add_child(helper);var sub:=SubViewport.new();sub.own_world_3d=false;sub.world_3d=root.world_3d;sub.render_target_update_mode=SubViewport.UPDATE_DISABLED;helper.add_child(sub)
 var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.keep_aspect=Camera3D.KEEP_HEIGHT;sub.add_child(camera);camera.make_current()
 var samples:int=0;var maximum:float=0.;var details:Array=[]
 for dims in [Vector2i(960,576),Vector2i(640,384)]:
  sub.size=dims;camera.global_position=helper.plan_to_world(Vector2(225,125),320.);camera.look_at(helper.plan_to_world(Vector2(225,125)),Vector3.FORWARD);camera.size=300.
  await process_frame
  var p:Vector2=camera.unproject_position(helper.plan_to_world(Vector2(0,0)));var q:Vector2=camera.unproject_position(helper.plan_to_world(Vector2(400,250)))
  assert(p.x>0. and p.y>0. and q.x<float(dims.x) and q.y<float(dims.y))
  for point in [Vector2(0,0),Vector2(400,0),Vector2(0,250),Vector2(400,250),Vector2(125,45),Vector2(397,122),Vector2(418,122),Vector2(427,122),Vector2(447,122),Vector2(474,275)]:
   var actual:=camera.unproject_position(helper.plan_to_world(point,3.2));var expected:Vector2=helper.analytic_pixel(point,300.,Vector2(225,125),Vector2(dims));var e:=actual.distance_to(expected);maximum=maxf(maximum,e);assert(e<.05);samples+=1
  var river:=camera.unproject_position(helper.plan_to_world(Vector2(447,122))).x-camera.unproject_position(helper.plan_to_world(Vector2(427,122))).x
  var road:=camera.unproject_position(helper.plan_to_world(Vector2(422,122))).x-camera.unproject_position(helper.plan_to_world(Vector2(416,122))).x
  assert(absf(river-20.*float(dims.y)/300.)<.05 and absf(road-6.*float(dims.y)/300.)<.05)
  var r:Rect2=helper.aspect_fit(Vector2(1600,620),Vector2(dims));assert(r.size.x/r.size.y>1.66 and r.size.x/r.size.y<1.67 and r.position.x>=0. and r.position.y>=0.)
  var north:=camera.unproject_position(helper.plan_to_world(Vector2(225,115)))-camera.unproject_position(helper.plan_to_world(Vector2(225,125)))
  var east:=camera.unproject_position(helper.plan_to_world(Vector2(235,125)))-camera.unproject_position(helper.plan_to_world(Vector2(225,125)))
  assert(north.y<0. and absf(north.x)<.05 and east.x>0. and absf(east.y)<.05)
  details.append({"resolution":[dims.x,dims.y],"river_width_px":river,"road_width_px":road,"m_per_pixel":300./float(dims.y),"north":str(north),"east":str(east),"wide_canvas_image_rect":str(r)})
 assert(sub.render_target_update_mode==SubViewport.UPDATE_DISABLED)
 print("A97_LIVE_MAP_PROJECTION_HEADLESS_PASS ",JSON.stringify({"samples":samples,"max_error_px":maximum,"details":details}));quit(0)
