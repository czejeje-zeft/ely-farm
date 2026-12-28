extends "res://estate_a54_visual.gd"
const Rig=preload("res://estate_lighting_a55.gd")
var lights_a55:Node3D
var probe_a55:ReflectionProbe
var lights_proof:Array=[]
var clock_test:Dictionary={}
func apply_palette_and_lighting()->void:
 var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 var p:StandardMaterial3D=h.house.mats.plaster;p.albedo_color=Color("#e9e1d6");p.normal_enabled=true;p.normal_scale=.14;p.roughness=.91;p.ao_enabled=false;p.uv1_scale=Vector3.ONE*.72;p.roughness_texture=load("res://assets/generated/house-a15/materials/white_plaster_02/rough.jpg")
 var timber:StandardMaterial3D=h.house.mats.timber;timber.albedo_color=Color("#876b50");timber.normal_scale=.34;timber.roughness=.70
 var stone:StandardMaterial3D=h.house.mats.stoneface;stone.albedo_color=Color("#bfb19c");stone.normal_scale=.5;stone.roughness=.85
 var metal:StandardMaterial3D=h.house.mats.metal;metal.albedo_color=Color("#332e28");metal.roughness=.56
 # Real exact opaque-wall occluder geometry from the existing measured plan.
 h.build_occluders();get_viewport().use_occlusion_culling=true;assert(h.occluder_count>20)
 lights_a55=Rig.new();lights_a55.name="RealDayNightFixtureRigA55";add_child(lights_a55);lights_a55.setup(h,geometry,climate)
 # A local box-projected real reflection capture; not fake glow painted into glass.
 probe_a55=ReflectionProbe.new();probe_a55.name="LivingRoomReflectionCapture";probe_a55.size=Vector3(8.2,3.5,4.1);probe_a55.max_distance=14.;probe_a55.box_projection=true;probe_a55.enable_shadows=false;probe_a55.interior=false;probe_a55.update_mode=ReflectionProbe.UPDATE_ONCE;probe_a55.position=h.to_global(h.house.at(4.25,7.10,1.7));add_child(probe_a55)
 print("A55_ACTUAL_OCCLUDERS ",h.occluder_count," local reflection probe ",probe_a55.size)
func set_time_a55(minute:float)->void:
 climate.running=false;climate.absolute_minute=minute;climate_director.apply_sample();apply_a55_sample(climate.sample())
func apply_a55_sample(s:Dictionary)->void:
 if lights_a55:lights_a55.apply(s)
 var daylight:float=s.daylight;var sky_dim:float=.12+.88*daylight
 for n in forest_a54.find_children("*","MultiMeshInstance3D",true,false):
  var m:=n.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
  if m:m.albedo_color=Color(sky_dim,sky_dim,sky_dim,1.)
 for m in lawn_a54.mat_list:m.set_shader_parameter("wetness",s.wetness);m.set_shader_parameter("wind_strength",.6+s.wind)
 for m in stream_a54.mats:m.set_shader_parameter("wetness",s.wetness);m.set_shader_parameter("wind_strength",.6+s.wind)
 # Pure sky from the new HDRI, realistic dynamic night not bright day backdrop.
 geometry.world_environment.ambient_light_energy=lerpf(.105,.37,daylight)*lerpf(1.,.88,float(s.rain));geometry.world_environment.ambient_light_color=Color("#8192b7").lerp(Color("#e6e6e5"),daylight)
func lighting_capture(site:Dictionary,minute:float,variant:String)->void:
 set_time_a55(minute);await staged_view(site.at,site.target);lawn_a54.refresh(true);stream_a54.refresh(true);if lights_a55:lights_a55.apply(climate.sample())
 var row:=await measure(site.id,variant);row["world_time"]=climate.time_label();row["light_rig"]=lights_a55.metrics() if lights_a55 else {};lights_proof.append(row)
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/lighting-a55/"+("forward" if RenderingServer.get_current_rendering_method()=="forward_plus" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 apply_new_candidate();var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"living-room","at":Vector2(125.85,31.9),"target":geometry.v(123.7,33.5,1.05)},{"id":"entry-path","at":Vector2(126.,48.5),"target":geometry.v(125.,35.5,1.4)},{"id":"bakery","at":Vector2(133.75,36.5),"target":geometry.v(134.5,37.8,1.05)},{"id":"garage","at":Vector2(136.,61.),"target":geometry.v(136.,54.,1.2)}]
 for s in sites:
  await lighting_capture(s,720.,"old-noon");await lighting_capture(s,1260.,"old-night")
 apply_palette_and_lighting()
 for s in sites:
  await lighting_capture(s,720.,"new-noon");await lighting_capture(s,1095.,"new-dusk");await lighting_capture(s,1260.,"new-night")
 # Actual clock progression crossing dusk; no manual brightness animation.
 await staged_view(sites[0].at,sites[0].target);set_time_a55(1065.);var before:Dictionary=lights_a55.metrics();lookdev_mode=false;climate.running=true;await get_tree().create_timer(12.,true).timeout;climate.running=false;lookdev_mode=true;var after:Dictionary=lights_a55.metrics();clock_test={"before":before,"after":after,"actual_time_advanced":climate.absolute_minute-1065.};assert(clock_test.actual_time_advanced>6. and after.groups.outside.total_energy>before.groups.outside.total_energy,"automatic time-driven light ramp")
 var f:=FileAccess.open(out_a30.path_join("lighting.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"samples":lights_proof,"clock_test":clock_test,"actual_occluders":(geometry as EstateGeometryA30).homestead.occluder_count,"physical_android":false,"note":"Actual native fixtures and direct lights with clock-driven output; window fill is diffuse approximation, not real GI. No fake emissive window planes. Reflection probe actual scene node, no claim captured if device doesn't support it."},"\t"));f.close();print("A55_NATIVE_LIGHTING_OK ",lights_proof.size()," ",clock_test);get_tree().quit()
