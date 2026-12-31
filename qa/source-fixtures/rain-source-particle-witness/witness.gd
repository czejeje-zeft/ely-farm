extends SceneTree
const Replay=preload("res://source_replay.gd")
const HOME:=Vector3(-70.5,.04,-90.)
const SPAWN:=Vector3(-74.65,.21,-80.8)
const EYE:=Vector3(-69.44052,1.616868,-77.75)
const TARGET:=Vector3(-75.25,.116868,-77.75)
const HOME_EMITTER:=Vector3(-74.65,6.59,-84.)
const QA_SEED:=72159
const FOG:=.0008773894986104987
var view:SubViewport
var world:Node3D
var camera:Camera3D
var director:Variant
var rain:CPUParticles3D
var records:Array=[]
var start_ms:int
var actual_weather:Dictionary
func _initialize()->void:
 call_deferred("run")
func vec(v:Vector3)->Array:
 return [v.x,v.y,v.z]
func box(b:AABB)->Dictionary:
 return {"position":vec(b.position),"size":vec(b.size),"end":vec(b.end)}
func source_config()->Dictionary:
 var m:=rain.mesh as QuadMesh
 var mat:=m.material as StandardMaterial3D
 return {"amount":rain.amount,"lifetime":rain.lifetime,"preprocess":rain.preprocess,"local_coords":rain.local_coords,"shape":rain.emission_shape,"box_extents":vec(rain.emission_box_extents),"position":vec(rain.global_position),"direction":vec(rain.direction),"spread":rain.spread,"gravity":vec(rain.gravity),"velocity":[rain.initial_velocity_min,rain.initial_velocity_max],"quad_m":[m.size.x,m.size.y],"rgba":[mat.albedo_color.r,mat.albedo_color.g,mat.albedo_color.b,mat.albedo_color.a],"alpha_mode":mat.transparency,"shading":mat.shading_mode,"billboard":mat.billboard_mode,"align_y":rain.particle_flag_align_y,"emitting":rain.emitting,"visible":rain.visible,"visibility_aabb":box(rain.visibility_aabb),"qa_fixed_seed":rain.use_fixed_seed,"seed":rain.seed}
func stage_source()->void:
 # Exact source order: base may preprocess at initial subject field, then home override moves emitter.
 director.stage_base_source(float(actual_weather.rain_amount),float(actual_weather.daylight))
 director.stage_home_source(float(actual_weather.daylight))
func wait_seconds(t:float)->void:
 var begin:=Time.get_ticks_msec()
 await create_timer(t,true,false,true).timeout
 assert(Time.get_ticks_msec()-begin>=int((t-.03)*1000.0),"Native elapsed timer invalid")
func set_camera(p:Vector3)->void:
 camera.position=p
 camera.look_at(p+(TARGET-EYE),Vector3.UP)
func capture(label:String)->void:
 await RenderingServer.frame_post_draw
 var ts:=Time.get_ticks_msec()-start_ms
 var aabb:=rain.capture_aabb()
 var world_box:AABB=rain.global_transform*aabb
 var img:=view.get_texture().get_image()
 assert(img.get_size()==Vector2i(1280,700))
 var path:="res://out/"+label+".png"
 assert(img.save_png(path)==OK)
 var config:=source_config()
 records.append({"frame":label,"elapsed_ms":ts,"camera":vec(camera.global_position),"camera_transform":str(camera.global_transform),"camera_fov":camera.fov,"subject":vec(director.subject.global_position),"home":vec(director.home.global_position),"source_config":config,"world_particle_aabb":box(world_box),"particle_aabb_local":box(aabb),"can_process":rain.can_process(),"process_mode":rain.process_mode,"director_can_process":director.can_process(),"director_process_mode":director.process_mode,"source_weather":actual_weather,"frame_size":[img.get_width(),img.get_height()]})
 print("RAIN_NATIVE_CAPTURE ",label," ",ts," ms process=",rain.can_process()," worldAABB=",world_box)
func run()->void:
 actual_weather=JSON.parse_string(FileAccess.get_file_as_string("res://weather.json"))
 assert(actual_weather.source_data_verified==true,"Parser-only source stage cannot render")
 assert(DisplayServer.get_name()!="headless","Actual native raster required")
 Engine.max_fps=60
 view=SubViewport.new()
 view.size=Vector2i(1280,700)
 view.own_world_3d=true
 view.msaa_3d=Viewport.MSAA_DISABLED
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 world=Node3D.new()
 view.add_child(world)
 var e:=WorldEnvironment.new()
 e.environment=Environment.new()
 e.environment.background_mode=Environment.BG_COLOR
 e.environment.background_color=Color("#4c535b")
 e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 e.environment.ambient_light_color=Color("#e6e6e5")
 e.environment.ambient_light_energy=.349967
 e.environment.fog_enabled=true
 e.environment.fog_density=FOG
 e.environment.fog_light_color=Color("#c1d0d0")
 e.environment.fog_sky_affect=0.
 e.environment.volumetric_fog_enabled=false
 world.add_child(e)
 # Diagnostic ground plane ONLY. No game surfaces, no real roof model.
 var floor_mesh:=PlaneMesh.new()
 floor_mesh.size=Vector2(200,200)
 var floor_mat:=StandardMaterial3D.new()
 floor_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 floor_mat.disable_fog=true
 floor_mat.albedo_color=Color("#333936")
 floor_mesh.material=floor_mat
 var plane:=MeshInstance3D.new()
 plane.mesh=floor_mesh
 plane.position=Vector3(-70.,0.,-90.)
 world.add_child(plane)
 camera=Camera3D.new()
 camera.fov=72.
 camera.near=.05
 camera.far=1000.
 world.add_child(camera)
 set_camera(EYE)
 camera.current=true
 director=Replay.new()
 director.process_mode=Node.PROCESS_MODE_DISABLED
 world.add_child(director)
 director.configure_coordinates(world,SPAWN,HOME)
 director.build_rain()
 rain=director.rain
 rain.use_fixed_seed=true
 rain.seed=QA_SEED
 assert(rain.process_mode==Node.PROCESS_MODE_INHERIT and not rain.can_process())
 stage_source()
 assert(rain.amount==104 and rain.global_position.distance_to(HOME_EMITTER)<.0001 and rain.emission_box_extents.is_equal_approx(Vector3(3.,.7,3.15)))
 var baseline:=source_config()
 var camera_baseline:=camera.global_transform
 start_ms=Time.get_ticks_msec()
 await capture("01-frozen-home")
 await wait_seconds(.45)
 await capture("02-frozen-home-later")
 rain.process_mode=Node.PROCESS_MODE_ALWAYS
 assert(rain.can_process() and not director.can_process())
 # More than two original lifetimes: remove any first-stage stale generic field drops.
 var active_start:=Time.get_ticks_msec()-start_ms
 await wait_seconds(1.72)
 await capture("03-live-home-steady")
 await wait_seconds(.45)
 await capture("04-live-home-later")
 # Same actual source emitter and camera pitch, diagnostic viewpoint at source footprint center.
 set_camera(Vector3(HOME_EMITTER.x,EYE.y,HOME_EMITTER.z))
 await capture("05-live-home-centered")
 # Exact source outside-home branch, subject moved >16m from the house.
 director.subject.global_position=HOME+Vector3(25.,.17,0.)
 set_camera(director.subject.global_position+Vector3.UP*(EYE.y-director.subject.global_position.y))
 stage_source()
 assert(rain.emission_box_extents.is_equal_approx(Vector3(8.,3.,8.)) and rain.global_position.distance_to(director.subject.global_position+Vector3(0,7.8,0))<.0001)
 var field_start:=Time.get_ticks_msec()-start_ms
 await wait_seconds(1.72)
 await capture("06-live-moving-exterior")
 # Restore source configuration, process mode and camera. Temporal particles advanced;
 # exact saved particle positions are not claimed/restored (native source has no position API).
 director.subject.global_position=SPAWN
 camera.global_transform=camera_baseline
 stage_source()
 rain.process_mode=Node.PROCESS_MODE_INHERIT
 assert(not rain.can_process() and source_config()==baseline and camera.global_transform==camera_baseline)
 var proof={"source_only":true,"actual_estate":false,"original_source_replay":true,"actual_native":true,"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),"actual_historical_weather":actual_weather,"diagnostic_ground_only":true,"diagnostic_sky_not_actual_estate":true,"source_fog_density":e.environment.fog_density,"same_source_fog_all_frames":true,"quality":0,"msaa":view.msaa_3d,"frame_records":records,"active_enable_ms":active_start,"moving_field_enable_ms":field_start,"source_config_restored":source_config()==baseline,"process_mode_restored":rain.process_mode==Node.PROCESS_MODE_INHERIT and not rain.can_process(),"camera_restored":camera.global_transform==camera_baseline,"temporal_particles_restored":false,"actual_source_velocity_measured_per_drop":false,"note":"Actual capture_aabb and source params; no API exposes individual native CPUParticles3D transforms. Native raster + AABB distinguishes inherited frozen vs advancing source; drift value analytically derived from source direction, not per-drop tracking."}
 var f:=FileAccess.open("res://out/proof.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(proof,"  "))
 f.close()
 print("RAIN_SOURCE_NATIVE_COMPLETE")
 quit()
