extends "res://estate_a62.gd"
# Live simulation, actual player camera. Fixed time only for matched render conditions.
var live_rows:Array=[]
func a33_path()->String:return "user://elyfarm-a64-fixed-live-profile.json"
func _ready()->void:
 await super._ready()
 assert(living.process_mode!=Node.PROCESS_MODE_DISABLED and fish_school.process_mode!=Node.PROCESS_MODE_DISABLED)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/live-a64-fixed/compatibility");DirAccess.make_dir_recursive_absolute(out_a30)
 lookdev_mode=true;climate.running=false;climate.absolute_minute=720.;climate_director.apply_sample();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;get_viewport().scaling_3d_scale=.8;Engine.max_fps=60;player.set_pov(false);call_deferred("live_profile")
func capture_live(s:Dictionary,tag:String,optimized:bool)->void:
 living.optimized_visuals=optimized;fish_school.optimized_visuals=optimized;stream_a54.optimized_visuals=optimized
 player.position=geometry.v(s.at.x,s.at.y,.13);player.velocity=Vector3.ZERO;await aim_a30(s.target);geometry.foliage.update_near(true);stream_a54.refresh(true);await wait_ticks(20)
 var start_anim:float=living.moved_distance;var start_fish:float=fish_school.moved_m;var start_grass:int=stream_a54.drawn;var times:Array[float]=[];var processes:Array[float]=[];var last:=Time.get_ticks_usec()
 for i in range(60):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();times.append(float(now-last)/1000.);last=now;processes.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
 times.sort();processes.sort();var file:String=s.id+"-"+tag+".png";assert(get_viewport().get_texture().get_image().save_png(out_a30.path_join(file))==OK)
 assert(is_equal_approx(get_viewport().scaling_3d_scale,.8))
 var row:Dictionary={"fixed_scale":get_viewport().scaling_3d_scale,"site":s.id,"variant":tag,"median_fps":1000./times[30],"p95_frame_ms":times[57],"median_process_ms":processes[30],"animal_delta_m":living.moved_distance-start_anim,"fish_delta_m":fish_school.moved_m-start_fish,"animal":living.summary(),"fish":fish_school.metrics(),"grass_drawn":start_grass,"animal_earlyouts":living.out_of_range_fast_frames,"fish_earlyouts":fish_school.out_of_range_fast_frames,"file":file}
 assert(row.animal_delta_m>0. and row.fish_delta_m>0. and row.animal.individuals==206 and row.fish.simulation_count==60 and row.fish.mass_conserved)
 live_rows.append(row);print("A64_LIVE_SAMPLE ",s.id," ",tag," FPS ",row.median_fps," animal m ",row.animal_delta_m," fish m ",row.fish_delta_m)
func live_profile()->void:
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"animal-pond","at":Vector2(296.,213.6),"target":geometry.v(296.,205.,.05)},{"id":"farm-road","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.)},{"id":"fish-cell","at":fish_school.fish[0].position+Vector2(1.7,0.),"target":geometry.v(fish_school.fish[0].position.x,fish_school.fish[0].position.y,-.45)}]
 for s in sites:
  await capture_live(s,"baseline",false);await capture_live(s,"optimized",true);await capture_live(s,"baseline-repeat",false)
 assert(lights_a55.fixture_count==45 and not use_a56_facade());var f:=FileAccess.open(out_a30.path_join("live.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"actors_simulated":true,"fixed_time_only":true,"samples":live_rows,"physical_android":false,"facade":"A55 unchanged"},"\t"));f.close();print("A64_FIXED_SCALE_LIVE_PROFILE_PASS ",live_rows.size());get_tree().quit()
