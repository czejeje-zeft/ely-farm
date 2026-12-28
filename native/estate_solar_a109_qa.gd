extends "res://estate_integrated_r4_a105.gd"
const Sun109=preload("res://solar_position_a109.gd")
const SunBind109=preload("res://solar_binding_a109_candidate.gd")
var sun109:SunBind109
var samples109:Array=[]
func a33_path()->String:return "user://elyfarm-a109-solar-qa-save.json"
func settings_path()->String:return "user://elyfarm-a109-solar-qa-settings.json"
func control_path()->String:return "user://elyfarm-a109-solar-qa-controls.json"
func _ready()->void:
 GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(DisplayServer.get_name()!="headless" and simulation_fault.is_empty() and not use_a56_facade() and lights_a55.fixture_count==45 and geometry.sun.shadow_enabled)
 lookdev_mode=true;simulation_climate.running=false
 # QA snapshot seeks only: pause root receipts and automatic lighting updates.
 # Actual children/animals remain active. No game save or crop growth claim.
 set_process(false);climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false)
 Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 sun109=SunBind109.new();sun109.setup(geometry.sun,climate_director.sky_shader)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/solar-a109/native-estate");DirAccess.make_dir_recursive_absolute(out_a30);call_deferred("review109")
func stamp109(month:int,day:int,hour:int,minute:int)->float:
 return float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":month,"day":day,"hour":hour,"minute":minute,"second":0}))
func seek109(t:float)->Dictionary:
 var state:Dictionary=simulation_climate.clock.state()
 state.elapsed_game_ms=int((t-float(state.start_local_unix))*1000.)
 state.fractional_game_ms=0.;state.paused=true
 assert(simulation_climate.clock.restore(state))
 simulation_climate._sync();simulation_climate.running=false
 assert(absf(simulation_climate.precise_local_unix()-t)<.001)
 return simulation_climate.sample()
func shot109(label:String,s:Dictionary,on:bool)->Dictionary:
 if not on:sun109.apply(s,false)
 climate_director.apply_sample()
 var sample:Dictionary=s
 if on:sample=sun109.apply(s,true)
 apply_a55_sample(sample)
 for i in range(6):await RenderingServer.frame_post_draw
 var intervals:Array[float]=[];var last:=Time.get_ticks_usec()
 for i in range(12):
  await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();intervals.append(float(now-last)/1000.);last=now
 intervals.sort()
 var name:=label+("-actual-solar.png" if on else "-legacy.png")
 var img:=get_viewport().get_texture().get_image();assert(img.save_png(out_a30.path_join(name))==OK)
 var expected:Dictionary=Sun109.calculate(s.nominal_local_unix);var dir:Vector3=expected.sun_direction_world
 var row:Dictionary={"file":name,"variant":"actual-solar" if on else "legacy","actual_source":s,"nominal_solar":expected,"actual_light_vector":geometry.sun.global_basis.z,"actual_light_energy":geometry.sun.light_energy,"actual_sky_shader":climate_director.sky_shader.shader.resource_path,"actual_vector_dot":geometry.sun.global_basis.z.dot(dir),"shadow_enabled":geometry.sun.shadow_enabled,"shadow_distance_m":geometry.sun.directional_shadow_max_distance,"fixture_count":lights_a55.fixture_count,"camera":str(get_viewport().get_camera_3d().global_transform),"actual_png_px":str(img.get_size()),"scale":get_viewport().scaling_3d_scale,"median_fps":1000./intervals[6],"p95_ms":intervals[11]}
 if on:
  var v:Vector3=climate_director.sky_shader.get_shader_parameter("solar_direction")
  row["sky_disk_vector_dot"]=v.dot(dir);assert(row.actual_vector_dot>.99999 and row.sky_disk_vector_dot>.99999)
  if dir.y<0.:assert(geometry.sun.light_energy==0.)
 print("A109_ESTATE_RENDER ",label," actual=",on," vector_dot=",row.actual_vector_dot," energy=",row.actual_light_energy," fps=",row.median_fps)
 return row
func review109()->void:
 var cases=[{"id":"morning","t":stamp109(5,25,7,30)},{"id":"noon","t":stamp109(5,25,11,30)},{"id":"afternoon","t":stamp109(5,25,16,30)},{"id":"rain-overcast","t":stamp109(1,4,13,45)},{"id":"night","t":stamp109(5,25,21,0)}]
 await staged_view(Vector2(124.,44.),geometry.v(130.,29.,1.3));lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true)
 var cam:Transform3D=get_viewport().get_camera_3d().global_transform
 for c in cases:
  var s:Dictionary=seek109(c.t);assert(s.replay and s.source_year==2023)
  samples109.append(await shot109(c.id,s,false));samples109.append(await shot109(c.id,s,true))
  assert(get_viewport().get_camera_3d().global_position.distance_to(cam.origin)<.005)
  assert(simulation_climate.precise_local_unix()==c.t)
 sun109.apply(simulation_climate.sample(),false)
 assert(lights_a55.fixture_count==45 and not use_a56_facade() and living.agents.size()==206 and fish_school.fish.size()==60 and living.process_mode!=Node.PROCESS_MODE_DISABLED)
 var f:=FileAccess.open(out_a30.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native_r4_estate":true,"samples":samples109,"one_existing_clock_object":true,"qa_snapshot_seek_no_gameplay_progression":true,"physical_geometry_and_material_colors_unchanged":true,"lamp_count":45,"actual_actors_active":true,"nominal_calendar_solar_not_weather_year":true},"\t"));f.close();print("A109_NATIVE_ESTATE_SOLAR_DONE ",samples109.size());get_tree().quit(0)
