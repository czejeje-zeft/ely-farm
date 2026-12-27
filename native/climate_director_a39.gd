extends ClimateDirectorA30
class_name ClimateDirectorA39
var cinematic_enabled:bool=false
func setup(world:EstateGeometry,who:Node3D,data:WorldClimate,preset:int,enabled:bool)->void:
 cinematic_enabled=RenderingServer.get_current_rendering_method()=="forward_plus"
 super.setup(world,who,data,preset,enabled)
func apply_sample()->void:
 super.apply_sample()
 if not cinematic_enabled or not candidate:return
 # Actual native Forward+ features, no painted AO/fog claims.
 environment.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 environment.ambient_light_energy=lerpf(.12,.73,float(last_sample.daylight))
 environment.ssao_enabled=true;environment.ssao_radius=1.35;environment.ssao_intensity=1.8
 environment.ssil_enabled=true;environment.ssil_radius=1.6;environment.ssil_intensity=.65
 environment.glow_enabled=true;environment.glow_bloom=.045;environment.glow_intensity=.42
 environment.volumetric_fog_enabled=true;environment.volumetric_fog_density=lerpf(.002,.018,float(last_sample.rain))
 environment.volumetric_fog_albedo=Color("#bfcfd0");environment.volumetric_fog_length=72.
 sun.light_angular_distance=.48
 sun.directional_shadow_max_distance=68.
