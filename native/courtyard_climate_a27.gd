extends Node3D
class_name CourtyardClimateA27
# Deterministic native climate, using already licensed project ambience and actual precipitation.
var clock:=WorldClimate.new()
var subject:EstatePlayer
var house:HouseA23Builder
var sun:DirectionalLight3D
var environment:Environment
var sky_shader:ShaderMaterial
var rain_audio:AudioStreamPlayer
var weather_capture:AudioEffectCapture
var rain_regions:Array[CPUParticles3D]=[]
var practical:Array[OmniLight3D]=[]
var practical_base:Array[float]=[]
var field:GrassA24Field
var scene:Node3D
var last_sample:Dictionary={}
var tick:float=0.
var indoor:bool=false
var capture_weather:bool=false
var target_volume:float=-80.
var rain_alpha_scale:float=1.
func setup(world:Node3D,who:EstatePlayer,building:HouseA23Builder,grass:GrassA24Field,qa:bool)->void:
 scene=world;subject=who;house=building;field=grass;capture_weather=qa
 for node in world.get_children():
  if node is DirectionalLight3D:sun=node
  if node is WorldEnvironment:environment=node.environment
 assert(sun!=null and environment!=null)
 var sky:=Sky.new();sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL;sky.radiance_size=Sky.RADIANCE_SIZE_128
 sky_shader=ShaderMaterial.new();sky_shader.shader=load("res://climate_sky.gdshader")
 sky_shader.set_shader_parameter("clear_panorama",load("res://assets/generated/courtyard-a23/courtyard-sky.hdr"));sky_shader.set_shader_parameter("cloudy_panorama",load("res://assets/generated/lighting/overcast_soil.hdr"));sky.sky_material=sky_shader;environment.sky=sky
 # Rain is emitted outside the measured house footprint; no droplets inside bedrooms.
 for area in [[3.35,15.0,3.0,3.15],[-4.0,8.1,3.2,9.3],[4.5,23.1,8.0,3.4],[7.5,-3.8,8.2,3.2],[18.4,8.9,2.9,9.4]]:
  var p:=CPUParticles3D.new();p.amount=400;p.lifetime=.81;p.preprocess=.81;p.emitting=false;p.local_coords=false;p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;p.emission_box_extents=Vector3(area[2],.55,area[3]);p.position=house.at(area[0],area[1],6.55);p.direction=Vector3(.12,-1,0);p.spread=3.;p.particle_flag_align_y=true;p.gravity=Vector3(0,-4.,0.);p.initial_velocity_min=9.5;p.initial_velocity_max=12.7
  var streak:=QuadMesh.new();streak.size=Vector2(.012,.30);var material:=StandardMaterial3D.new();material.albedo_color=Color(.72,.83,.91,.20);material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;streak.material=material;p.mesh=streak;add_child(p);rain_regions.append(p)
 for o in house.interior.find_children("*","OmniLight3D",true,false):practical.append(o);practical_base.append(o.light_energy)
 for p in [[.6,10.0],[6.3,10.0],[6.65,13.7]]:
  var light:=OmniLight3D.new();light.position=house.at(p[0],p[1],2.42);light.omni_range=4.6;light.light_color=Color("#ffd5a0");light.light_energy=0.;light.shadow_enabled=false;add_child(light);practical.append(light);practical_base.append(.45)
 var path:="res://assets/generated/audio-candidate/forest-rain-loop.ogg"
 if ResourceLoader.exists(path):
  var bus:=AudioServer.get_bus_index("CourtyardWeatherA27")
  if bus<0:AudioServer.add_bus();bus=AudioServer.bus_count-1;AudioServer.set_bus_name(bus,"CourtyardWeatherA27")
  if capture_weather:weather_capture=AudioEffectCapture.new();weather_capture.buffer_length=6.;AudioServer.add_bus_effect(bus,weather_capture)
  var audio:=load(path) as AudioStreamOggVorbis;audio.loop=true;rain_audio=AudioStreamPlayer.new();rain_audio.bus="CourtyardWeatherA27";rain_audio.stream=audio;rain_audio.volume_db=-80.;add_child(rain_audio);rain_audio.play()
 clock.absolute_minute=600.;clock.running=false;apply_sample()
func inside_at(pos:Vector3)->bool:
 var x:float=pos.x+7.5;var z:float=pos.z+9.
 return pos.y<2.9 and ((x>=0. and x<=15. and z>=0. and z<=9.) or (x>=7. and x<=15. and z>=9. and z<=18.))
func apply_sample()->void:
 if sun==null:return
 last_sample=clock.sample();var day:float=last_sample.daylight;var cloud:float=last_sample.cloud;var rain_amount:float=last_sample.rain;var twilight:float=last_sample.twilight
 indoor=inside_at(subject.global_position)
 sun.rotation_degrees=Vector3(-maxf(2.,rad_to_deg(last_sample.elevation)),fposmod(last_sample.minute/1440.*360.+40.,360.),0)
 sun.light_energy=day*lerpf(.78,.22,cloud);sun.light_color=Color("#f4f4e6").lerp(Color("#ffbd82"),twilight*.68*(1.-cloud*.65));sun.light_angular_distance=1.2+cloud*1.9
 environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_energy=lerpf(.12,.53,day)*lerpf(1.,.88,rain_amount);environment.ambient_light_color=Color("#8ca4d2").lerp(Color("#d5dfd1"),day)
 environment.fog_enabled=true;environment.fog_density=lerpf(.00045,.00115,rain_amount);environment.fog_light_color=Color("#243b52").lerp(Color("#b8c9c3"),day)
 for a in [["cloud_mix",cloud],["daylight",day],["twilight",twilight],["rain_amount",rain_amount]]:sky_shader.set_shader_parameter(a[0],a[1])
 for p in rain_regions:
  p.emitting=rain_amount>.08;p.visible=rain_amount>.08;var q:StandardMaterial3D=p.mesh.material;q.albedo_color=Color(.70,.82,.89,(.12+.20*day)*rain_alpha_scale)
 target_volume=-80. if rain_amount<.02 else -10.+linear_to_db(maxf(.0001,rain_amount))-(14. if indoor else 0.)
 for i in range(practical.size()):practical[i].light_energy=practical_base[i]*(.30+.70*(1.-smoothstep(.1,.65,day)))
 if field!=null:
  for key in field.batches:
   var m:ShaderMaterial=field.batches[key].mesh.surface_get_material(0)
   if m:m.set_shader_parameter("wind_strength",.50+last_sample.wind*.95)
 for o in scene.find_children("*","Node3D",true,false):
  if o is TreeFarA26:o.set_daylight(day*lerpf(1.,.70,rain_amount))
func _process(delta:float)->void:
 if sun==null:return
 clock.advance(delta)
 if rain_audio:rain_audio.volume_db=lerpf(rain_audio.volume_db,target_volume,1.-exp(-delta*3.0))
 tick+=delta
 if tick>.5:tick=0.;apply_sample()
func audio_evidence()->Dictionary:
 if weather_capture==null:return {"capture_available":false}
 var count:int=weather_capture.get_frames_available();if count<1:return {"capture_available":true,"frames":0}
 var pcm:=weather_capture.get_buffer(count);var energy:float=0.
 for v in pcm:energy+=v.x*v.x+v.y*v.y
 return {"capture_available":true,"frames":count,"rms_db":linear_to_db(maxf(.0000001,sqrt(energy/maxi(1,pcm.size()*2)))),"indoor":indoor,"target_volume_db":target_volume,"player_playing":rain_audio.playing if rain_audio else false}
