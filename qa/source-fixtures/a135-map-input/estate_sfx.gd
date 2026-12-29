extends Node3D
class_name EstateSFX
## Nonmusical CC0 Foley. Pooled world-space emitters, deterministic variation,
## distance-attenuated streams and actual engine PCM capture for QA.
const BASE:String="res://assets/generated/sfx-a14/"
const BUS:String="WorldSFX"
var clips:Dictionary={}
var emitters:Array[AudioStreamPlayer3D]=[]
var rng:=RandomNumberGenerator.new()
var events:Array=[]
var event_counts:Dictionary={}
var index:int=0
var capture:AudioEffectCapture
var energy:float=0.0
var peak:float=0.0
var frames:int=0
var available:bool=false
var _audio_enabled:bool=false
var _owns_bus:bool=false

func _ready()->void:
	if not FileAccess.file_exists(BASE+"manifest.json"):return
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE+"manifest.json"))
	for entry in manifest["files"]:
		var group:String=entry["group"]
		if group=="grass-extra":group="grass"
		if group=="wood-extra":group="wood"
		var audio:=load(BASE+str(entry["file"])) as AudioStream
		assert(audio!=null)
		if not clips.has(group):clips[group]=[]
		clips[group].append(audio)
	rng.seed=14067
	# The dummy mixer is not an audible target. Keep logical positional events in
	# ordinary headless regression runs; opt in explicitly to exercise ownership.
	_audio_enabled=DisplayServer.get_name()!="headless" or "--headless-world-sfx-qa" in OS.get_cmdline_user_args()
	if _audio_enabled:
		var bus_index:=AudioServer.get_bus_index(BUS)
		if bus_index<0:
			AudioServer.add_bus();bus_index=AudioServer.bus_count-1;AudioServer.set_bus_name(bus_index,BUS)
			AudioServer.set_bus_volume_db(bus_index,-4)
			_owns_bus=true
		# Capture only during test, never alter user system sound/mute.
		for arg in OS.get_cmdline_user_args():
			if str(arg).ends_with("-qa") or str(arg)=="--audio-smoke":
				capture=AudioEffectCapture.new();capture.buffer_length=4.0;AudioServer.add_bus_effect(bus_index,capture)
				break
	for i in range(8):
		var a:=AudioStreamPlayer3D.new();a.bus=BUS if _audio_enabled else "Master";a.unit_size=2.5;a.max_distance=24.0;a.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		a.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED;add_child(a);a.top_level=true;emitters.append(a)
	available=true
	print("SFX_SOURCE_READY ",clips.keys())

func play_at(group:String,pos:Vector3,volume:float=-11.0)->bool:
	if not available or not clips.has(group) or clips[group].is_empty():return false
	var a:=emitters[index%emitters.size()];index+=1
	a.stop();a.global_position=pos
	var bank:Array=clips[group]
	var selected:int=rng.randi_range(0,bank.size()-1)
	a.volume_db=volume;a.pitch_scale=rng.randf_range(.95,1.05)
	if _audio_enabled:
		a.stream=bank[selected]
		a.play()
	event_counts[group]=int(event_counts.get(group,0))+1
	events.append({"group":group,"position":[pos.x,pos.y,pos.z],"pitch":a.pitch_scale,"time_ms":Time.get_ticks_msec()})
	if events.size()>300:events.pop_front()
	return true

func _process(_delta:float)->void:
	poll_capture()

func poll_capture()->void:
	if not capture:return
	var available_frames:=capture.get_frames_available()
	if available_frames<=0:return
	var pcm:=capture.get_buffer(available_frames)
	for f in pcm:
		energy+=f.x*f.x+f.y*f.y
		peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
	frames+=pcm.size()

func reset_capture()->void:
	if capture:capture.clear_buffer()
	energy=0;peak=0;frames=0

func evidence()->Dictionary:
	poll_capture()
	return {"events":event_counts.duplicate(),"captured_frames":frames,"rms_dbfs":linear_to_db(maxf(sqrt(energy/maxf(1.0,float(frames)*2.0)),.000001)),"peak_dbfs":linear_to_db(maxf(peak,.000001)),"positional_emitters":emitters.size(),"max_distance_m":24.0,"capture_active":capture!=null}


func _exit_tree()->void:
	available=false
	set_process(false)
	for emitter in emitters:
		if is_instance_valid(emitter):
			emitter.stop()
			emitter.stream=null
	emitters.clear()
	clips.clear()
	var bus_index:=AudioServer.get_bus_index(BUS)
	if bus_index>=0 and capture!=null:
		for effect_index in range(AudioServer.get_bus_effect_count(bus_index)-1,-1,-1):
			if AudioServer.get_bus_effect(bus_index,effect_index)==capture:
				AudioServer.remove_bus_effect(bus_index,effect_index)
				break
		capture.clear_buffer()
	capture=null
	if _owns_bus and bus_index>0 and AudioServer.get_bus_effect_count(bus_index)==0:
		AudioServer.remove_bus(bus_index)
	_owns_bus=false
	_audio_enabled=false
