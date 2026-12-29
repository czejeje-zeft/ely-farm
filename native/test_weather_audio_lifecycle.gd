extends SceneTree
## Headless ownership only. Native optional PCM verifies actual mixer output.
func _initialize()->void:
	call_deferred("review")

func review()->void:
	var explicit:bool="--headless-weather-audio-qa" in OS.get_cmdline_user_args()
	var native:bool=DisplayServer.get_name()!="headless"
	var pcm:bool="--native-weather-audio-qa" in OS.get_cmdline_user_args()
	assert(not pcm or native)
	var before_count:int=AudioServer.bus_count
	var before_bus:int=AudioServer.get_bus_index("Weather")
	var before_effects:int=AudioServer.get_bus_effect_count(before_bus) if before_bus>=0 else 0
	for cycle in range(3):
		var c:Variant=load("res://climate_director.gd").new()
		root.add_child(c)
		c.build_weather_audio()
		if explicit or native:
			assert(is_instance_valid(c.rain_audio) and c.rain_audio.playing)
			assert(c.rain_audio.stream is AudioStreamOggVorbis and c.rain_audio.stream.loop)
			var bus:int=AudioServer.get_bus_index("Weather")
			assert(bus>=0 and AudioServer.get_bus_effect_count(bus)==before_effects+1)
			c.rain_audio.volume_db=-9.0
		else:
			assert(c.rain_audio==null and c.weather_capture==null and AudioServer.bus_count==before_count)
		await create_timer(.20).timeout
		if pcm:
			var evidence:Dictionary=c.audio_evidence()
			assert(evidence.capture_available and evidence.frames>0 and float(evidence.peak_db)>-75.0)
		c.free()
		await process_frame
		assert(AudioServer.bus_count==before_count and AudioServer.get_bus_index("Weather")==before_bus)
		if before_bus>=0:assert(AudioServer.get_bus_effect_count(before_bus)==before_effects)
		await create_timer(.12).timeout
	print("WEATHER_AUDIO_LIFECYCLE_PASS explicit=",explicit," cycles=3 bus_restored=true")
	quit(0)
