extends SceneTree
## Headless default preserves events. Explicit dummy mixer exercises ownership, not PCM.
func _initialize()->void:
	call_deferred("review")

func review()->void:
	var active:bool=DisplayServer.get_name()!="headless" or "--headless-world-sfx-qa" in OS.get_cmdline_user_args()
	var borrowed:bool="--borrowed-world-sfx-bus" in OS.get_cmdline_user_args()
	if borrowed:
		assert(AudioServer.get_bus_index("WorldSFX")<0)
		AudioServer.add_bus()
		var borrowed_index:int=AudioServer.bus_count-1
		AudioServer.set_bus_name(borrowed_index,"WorldSFX")
		AudioServer.add_bus_effect(borrowed_index,AudioEffectLimiter.new())
	var before_count:int=AudioServer.bus_count
	var before_bus:int=AudioServer.get_bus_index("WorldSFX")
	var before_effects:int=AudioServer.get_bus_effect_count(before_bus) if before_bus>=0 else 0
	for cycle in range(3):
		var s:Node3D=load("res://estate_sfx.gd").new()
		root.add_child(s)
		assert(s.available and s.emitters.size()==8)
		assert(s.play_at("gate",Vector3(1,0,0)))
		assert(s.play_at("metal",Vector3(2,0,0)))
		assert(s.evidence().events=={"gate":1,"metal":1})
		if active:
			assert(s.emitters[0].stream is AudioStreamWAV and s.emitters[1].stream is AudioStreamWAV)
			var index:int=AudioServer.get_bus_index("WorldSFX")
			assert(index>0 and AudioServer.get_bus_effect_count(index)==before_effects+1)
		else:
			assert(s.emitters[0].stream==null and s.emitters[1].stream==null and s.capture==null)
			assert(AudioServer.bus_count==before_count)
		await create_timer(.015).timeout
		s.free()
		await process_frame
		assert(AudioServer.bus_count==before_count and AudioServer.get_bus_index("WorldSFX")==before_bus)
		if before_bus>=0:assert(AudioServer.get_bus_effect_count(before_bus)==before_effects)
		await create_timer(.12).timeout
	if borrowed:AudioServer.remove_bus(before_bus)
	print("WORLD_SFX_LIFECYCLE_PASS active=",active," cycles=3 bus_restored=true borrowed=",borrowed)
	quit(0)
