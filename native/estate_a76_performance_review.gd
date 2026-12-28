extends "res://estate_a71.gd"
## Diagnostic only. Fixed camera/time, live agents, no dynamic resolution.
## Device labels and timing availability explicitly recorded.
const P76=preload("res://mobile_quality_a76.gd")
var results76:Array=[]
var aspects76:Array=[]
var started76:int
func a33_path()->String:return "user://elyfarm-a76-profile-isolated.json"
func _ready()->void:
 GameState.quality=0
 await super._ready()
 assert(DisplayServer.get_name()!="headless")
 lookdev_mode=true;climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED
 Engine.max_fps=0
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/mobile-a76/compatibility")
 DirAccess.make_dir_recursive_absolute(out_a30)
 player.set_pov(false);call_deferred("run76")
func set_site76(s:Dictionary)->void:
 set_time_a55(float(s.get("minute",720.)));await staged_view(s.at,s.target)
 lawn_a54.refresh(true);stream_a54.refresh(true);gm66.refresh(true);gravel66.refresh(true)
 (geometry as EstateGeometryA47).source_crops.refresh();lights_a55.apply(climate.sample())
func percentile76(xs:Array,p:float)->float:
 if xs.is_empty():return 0.
 var sorted:Array=xs.duplicate();sorted.sort()
 return float(sorted[clampi(int(ceil(sorted.size()*p))-1,0,sorted.size()-1)])
func capture76(s:Dictionary,tag:String,scale:float,aa:int)->Dictionary:
 get_viewport().scaling_3d_scale=scale;get_viewport().msaa_3d=aa as Viewport.MSAA
 await set_site76(s)
 for i in range(12):await RenderingServer.frame_post_draw
 var times:Array[float]=[];var proc:Array[float]=[];var phys:Array[float]=[];var gpu:Array[float]=[];var rend:Array[float]=[];var setup:Array[float]=[];var draws:Array[int]=[];var triangles:Array[int]=[]
 var begin_anim:float=living.moved_distance;var begin_fish:float=fish_school.moved_m
 var start_scale:float=get_viewport().scaling_3d_scale;var last:=Time.get_ticks_usec();var rid:=get_viewport().get_viewport_rid()
 for i in range(60):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();times.append(float(now-last)/1000.);last=now
  proc.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
  phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.)
  var g:=RenderingServer.viewport_get_measured_render_time_gpu(rid)
  if g>0. and is_finite(g):gpu.append(g)
  var c:=RenderingServer.viewport_get_measured_render_time_cpu(rid)
  if c>0. and is_finite(c):rend.append(c)
  var cs:=RenderingServer.get_frame_setup_time_cpu()
  if cs>0. and is_finite(cs):setup.append(cs)
  draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
  triangles.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
 assert(is_equal_approx(start_scale,scale) and is_equal_approx(get_viewport().scaling_3d_scale,scale),"A76 strict fixed scale")
 var image:=get_viewport().get_texture().get_image();var fname:String=s.id+"-"+tag+".png"
 assert(image.save_png(out_a30.path_join(fname))==OK)
 var output_size:Vector2i=image.get_size();var nominal:Vector2i=P76.nominal_render_pixels(output_size,scale)
 var row:Dictionary={"site":s.id,"variant":tag,"minute":s.get("minute",720.),"scale":scale,"msaa":aa,"viewport":str(get_viewport().size),"window":str(get_window().size),"screenshot_size":str(output_size),"nominal_3d_pixels":[nominal.x,nominal.y],"effective_resolution_label":"%d%% 3D | ~%dx%d output %dx%d"%[roundi(scale*100.),nominal.x,nominal.y,output_size.x,output_size.y],"camera":str(get_viewport().get_camera_3d().global_position),"median_frame_ms":percentile76(times,.5),"median_fps":1000./percentile76(times,.5),"p95_frame_ms":percentile76(times,.95),"process_ms":percentile76(proc,.5),"physics_ms":percentile76(phys,.5),"renderer_cpu_ms":null if rend.is_empty() else percentile76(rend,.5),"renderer_setup_cpu_ms":null if setup.is_empty() else percentile76(setup,.5),"root_viewport_gpu_ms":null if gpu.is_empty() else percentile76(gpu,.5),"valid_gpu_samples":gpu.size(),"draw_calls":percentile76(draws,.5),"primitives":percentile76(triangles,.5),"animal_delta_m":living.moved_distance-begin_anim,"fish_delta_m":fish_school.moved_m-begin_fish,"file":fname}
 assert(row.animal_delta_m>0. and row.fish_delta_m>0.)
 results76.append(row);print("A76_SAMPLE ",s.id," ",tag," FPS ",row.median_fps," p95 ",row.p95_frame_ms," scale ",row.effective_resolution_label," gpu-ms ",row.root_viewport_gpu_ms)
 return row
func aspect76(s:Dictionary,requested:Vector2i)->void:
 if OS.has_feature("mobile"):return
 get_window().size=requested
 for i in range(15):await RenderingServer.frame_post_draw
 await set_site76(s)
 for i in range(10):await RenderingServer.frame_post_draw
 var image:=get_viewport().get_texture().get_image();var filename:="aspect-"+str(requested.x)+"x"+str(requested.y)+".png";assert(image.save_png(out_a30.path_join(filename))==OK)
 var limits:=get_viewport().get_visible_rect();var buttons:Array=[];var outside:Array=[]
 for n in overlay_root.find_children("*","Button",true,false):
  if not n.is_visible_in_tree():continue
  var b:Button=n;var r:=b.get_global_rect();buttons.append({"text":b.text,"rect":str(r)})
  if not limits.grow(1.).encloses(r):outside.append(b.text)
 var row:Dictionary={"requested_window":str(requested),"actual_window":str(get_window().size),"logical_viewport":str(limits),"screenshot_size":str(image.get_size()),"overlay_bounds":str(overlay_root.get_global_rect()),"visible_buttons":buttons,"outside_buttons":outside,"physical_android":false,"file":filename}
 aspects76.append(row);print("A76_ASPECT ",row)
func run76()->void:
 var sites=[{"id":"courtyard-day","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3),"minute":720.},{"id":"path-low","at":Vector2(126.,43.),"target":geometry.v(125.5,40.5,.02),"minute":720.},{"id":"farm-road","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.),"minute":720.},{"id":"courtyard-night","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3),"minute":1260.}]
 for s in [sites[0],sites[2]]:
  await capture76(s,"eco-a",.8,0);await capture76(s,"native-1x",1.,0);await capture76(s,"native-msaa2",1.,1);await capture76(s,"eco-repeat",.8,0)
 # Fixed materials and same lighting. Probe realistic compromise without a full preset switch.
 await capture76(sites[1],"path-eco",.8,0);await capture76(sites[1],"path-msaa2",.8,1)
 await capture76(sites[3],"night-eco",.8,0)
 get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 if "--a76-aspect" in OS.get_cmdline_user_args():
  for size in [Vector2i(1280,720),Vector2i(1280,576),Vector2i(1200,600)]:await aspect76(sites[0],size)
 assert(living.process_mode!=Node.PROCESS_MODE_DISABLED and fish_school.process_mode!=Node.PROCESS_MODE_DISABLED and lights_a55.fixture_count==45 and not use_a56_facade())
 var proof:Dictionary={"actual_native":true,"physical_android":OS.has_feature("android"),"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),"display":DisplayServer.get_name(),"vsync":DisplayServer.window_get_vsync_mode(),"frame_cap":Engine.max_fps,"actors_active":true,"fixed_resolution":true,"facade":"A55 unchanged","samples":results76,"aspect_samples":aspects76,"gpu_note":"Root viewport timing only; null if engine/driver did not provide positive timing. Frame intervals include all work. No GPU total claim from root only."}
 var f:=FileAccess.open(out_a30.path_join("profile.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),false);print("A76_NATIVE_MEASURE_PASS ",results76.size()," aspect ",aspects76.size());get_tree().quit()
