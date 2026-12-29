extends Node3D
class_name ClimateDirector
## M1 temporal lookdev: visual system only. WorldClimate is independently saved.
var climate:WorldClimate
var sun:DirectionalLight3D
var environment:Environment
var sky_shader:ShaderMaterial
var terrain_materials:Array[ShaderMaterial]=[]
var rain:CPUParticles3D
var subject:Node3D
var quality:int=0
var last_sample:Dictionary={}
var candidate:bool=false
var grass_layer:EstateGrass
var foliage:EstateFoliage
var practical_lights:Array[OmniLight3D]=[]
var rain_audio:AudioStreamPlayer
var weather_capture:AudioEffectCapture
var weather_bus_owned:bool=false
var audio_target_db:float=-80.0
var elapsed:float=0.0

func setup(world:EstateGeometry,who:Node3D,data:WorldClimate,preset:int,enabled:bool)->void:
	climate=data;subject=who;sun=world.sun;environment=world.world_environment;quality=preset;candidate=enabled
	terrain_materials=world.terrain_materials;foliage=world.foliage
	if not candidate:return
	var sky:=Sky.new()
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	sky_shader=ShaderMaterial.new();sky_shader.shader=preload("res://climate_sky.gdshader")
	sky_shader.set_shader_parameter("clear_panorama",load("res://assets/generated/world/sky.hdr"))
	sky_shader.set_shader_parameter("cloudy_panorama",load("res://assets/generated/lighting/overcast_soil.hdr"))
	sky.sky_material=sky_shader;environment.sky=sky
	build_rain()
	build_practical_lights(world)
	build_weather_audio()
	apply_sample()

func build_rain()->void:
	rain=CPUParticles3D.new()
	rain.amount=260 if quality==0 else 680
	rain.lifetime=.82;rain.preprocess=.82;rain.emitting=false;rain.local_coords=false
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(8,3,8)
	rain.direction=Vector3(.12,-1,0);rain.spread=3.0;rain.particle_flag_align_y=true
	rain.gravity=Vector3(0,-4.0,0)
	rain.initial_velocity_min=9.5;rain.initial_velocity_max=13.0
	var streak:=QuadMesh.new();streak.size=Vector2(.009,.22)
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.77,.85,.95,.22)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	streak.material=mat;rain.mesh=streak
	add_child(rain);rain.global_position=subject.global_position+Vector3(0,7.8,0)

func apply_solar_sky_sample(s:Dictionary)->void:
	# Virtual hook. Default retains the exact legacy source behavior.
	var daylight:float=s["daylight"]
	var cloud:float=s["cloud"]
	var rain_amount:float=s["rain"]
	var twilight:float=s["twilight"]
	sun.rotation_degrees=Vector3(-maxf(2.0,rad_to_deg(s["elevation"])),fposmod(float(s["minute"])/1440.0*360.0+40,360),0)
	sun.light_energy=daylight*lerpf(.82,.24,cloud)
	sun.light_color=Color("#f0f6f0").lerp(Color("#ffbb79"),twilight*.7*(1.0-cloud*.65))
	sky_shader.set_shader_parameter("cloud_mix",cloud)
	sky_shader.set_shader_parameter("daylight",daylight)
	sky_shader.set_shader_parameter("twilight",twilight)
	sky_shader.set_shader_parameter("rain_amount",rain_amount)

func apply_sample()->void:
	if not candidate:return
	last_sample=climate.sample()
	var daylight:float=last_sample["daylight"]
	var rain_amount:float=last_sample["rain"]
	apply_solar_sky_sample(last_sample)
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy=lerpf(.11,.56,daylight)*lerpf(1.0,.88,rain_amount)
	environment.ambient_light_color=Color("#91a6d1").lerp(Color("#dbe6df"),daylight)
	environment.fog_enabled=true
	environment.fog_density=lerpf(.00016,.00175,rain_amount)
	environment.fog_light_color=Color("#24394d").lerp(Color("#c1d0d0"),daylight)
	for mat in terrain_materials:
		mat.set_shader_parameter("wetness",float(last_sample["wetness"]))
	var light:=lerpf(.10,1.0,daylight)*lerpf(1.0,.72,rain_amount)
	if is_instance_valid(grass_layer):grass_layer.set_wind_force(.75+float(last_sample["wind"])*1.65,light)
	if is_instance_valid(foliage):foliage.set_climate_lighting(light)
	var lamps:=1.0-smoothstep(.1,.65,daylight)
	for lamp in practical_lights:lamp.light_energy=lamps*.85
	audio_target_db=-80.0 if rain_amount<.02 else -9.0+linear_to_db(maxf(.0001,rain_amount))
	if rain_audio and not rain_audio.playing:rain_audio.play()
	if is_instance_valid(rain):
		var desired:=maxi(1,roundi((260 if quality==0 else 680)*roundf(rain_amount*5.0)/5.0))
		if rain_amount>.08 and rain.amount!=desired:rain.amount=desired
		rain.emitting=rain_amount>.08
		rain.visible=rain_amount>.08
		rain.global_position=subject.global_position+Vector3(0,7.8,0)
		var drop_mat:StandardMaterial3D=rain.mesh.material
		drop_mat.albedo_color=Color(.65,.76,.87,.08+.14*daylight)

func _process(delta:float)->void:
	if not candidate:return
	if rain_audio:rain_audio.volume_db=lerpf(rain_audio.volume_db,audio_target_db,1.0-exp(-delta*3.0))
	elapsed+=delta
	if elapsed>=.45:
		elapsed=0;apply_sample()

func build_practical_lights(world:EstateGeometry)->void:
	# Exact original pendant positions from arch_v5.py, rather than invented floating lights.
	for p in [[122.9,32.0],[126.7,31.8],[132.3,37.2]]:
		var light:=OmniLight3D.new()
		light.position=world.v(p[0],p[1],2.95)
		light.omni_range=5.2;light.omni_attenuation=1.3
		light.light_color=Color("#ffd6a2");light.light_energy=0.0
		light.shadow_enabled=false;add_child(light);practical_lights.append(light)

func build_weather_audio()->void:
	if DisplayServer.get_name()=="headless" and not "--headless-weather-audio-qa" in OS.get_cmdline_user_args():return
	if is_instance_valid(rain_audio):return
	var path:="res://assets/generated/audio-candidate/forest-rain-loop.ogg"
	if not ResourceLoader.exists(path):return
	var bus:=AudioServer.get_bus_index("Weather")
	if bus<0:
		AudioServer.add_bus();bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Weather");weather_bus_owned=true
	weather_capture=AudioEffectCapture.new();weather_capture.buffer_length=4.0
	AudioServer.add_bus_effect(bus,weather_capture)
	var stream:=ResourceLoader.load(path,"AudioStreamOggVorbis",ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
	if stream==null:
		release_weather_audio();return
	stream.loop=true
	rain_audio=AudioStreamPlayer.new()
	rain_audio.bus="Weather";rain_audio.stream=stream;rain_audio.volume_db=-80.0
	add_child(rain_audio);rain_audio.play()

func release_weather_audio()->void:
	if is_instance_valid(rain_audio):
		rain_audio.stop()
		rain_audio.stream=null
	var bus:=AudioServer.get_bus_index("Weather")
	if bus>=0 and weather_capture:
		for i in range(AudioServer.get_bus_effect_count(bus)-1,-1,-1):
			if AudioServer.get_bus_effect(bus,i)==weather_capture:
				AudioServer.remove_bus_effect(bus,i)
	weather_capture=null
	if bus>=0 and weather_bus_owned and AudioServer.get_bus_effect_count(bus)==0:
		AudioServer.remove_bus(bus)
	weather_bus_owned=false

func _exit_tree()->void:
	release_weather_audio()

func audio_evidence()->Dictionary:
	if not weather_capture:return {"capture_available":false}
	var n:=weather_capture.get_frames_available()
	if n<1:return {"capture_available":false}
	var samples:=weather_capture.get_buffer(n)
	var sum:=0.0;var peak:=0.0
	for v in samples:
		sum+=v.x*v.x+v.y*v.y;peak=maxf(peak,maxf(absf(v.x),absf(v.y)))
	return {"capture_available":true,"frames":samples.size(),"mix_rate":AudioServer.get_mix_rate(),"rms_db":linear_to_db(maxf(.0000001,sqrt(sum/maxi(1,samples.size()*2)))),"peak_db":linear_to_db(maxf(.0000001,peak)),"audio_player_playing":rain_audio.playing}
