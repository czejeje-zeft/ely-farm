extends "res://solar_binding_a109_candidate.gd"
## Reuse independently reviewed A109 solar calculation and one primary light.
## No additional shadow light, no fixed decorative moon, no real-time API.
const Lunar=preload("res://lunar_position_a110.gd")
const SKYLUNAR=preload("res://climate_sky_a110_lunar_candidate.gdshader")
const LO=preload("res://assets/generated/lunar-a110/nasa-lroc-color-2k.jpg")
func apply(sample:Dictionary,enabled:bool=true)->Dictionary:
 if not enabled:return super.apply(sample,false)
 # Exact A109 solar beam, palette and sky params; choose lunar shader once,
 # never switch shader variants every weather tick.
 var solar:Dictionary=sample.solar if sample.has("solar") else Solar.calculate(float(sample.nominal_local_unix))
 var data:Dictionary=sample.duplicate(true) if sample.has("solar") else Solar.decorate(sample)
 var beam:Dictionary=Solar.beam(data,solar);var dir:Vector3=solar.sun_direction_world
 sun.global_basis=Solar.light_basis(dir);sun.light_energy=beam.energy
 sun.light_color=Color("#f0f6f0").lerp(Color("#ffbb79"),data.twilight*.7*(1.-beam.cloud_fraction*.65))
 if sky_mat.shader!=SKYLUNAR:
  sky_mat.shader=SKYLUNAR
  for k in source_values:
   if source_values[k]!=null:sky_mat.set_shader_parameter(k,source_values[k])
 sky_mat.set_shader_parameter("cloud_mix",beam.cloud_fraction);sky_mat.set_shader_parameter("daylight",data.daylight);sky_mat.set_shader_parameter("twilight",data.twilight);sky_mat.set_shader_parameter("rain_amount",data.rain);sky_mat.set_shader_parameter("solar_direction",dir);sky_mat.set_shader_parameter("solar_disk_visibility",beam.disk_visibility)
 last={"solar":solar,"beam":beam,"actual_light_to_sun":sun.global_basis.z,"actual_emitted_ray":-sun.global_basis.z,"sky_disk_direction":sky_mat.get_shader_parameter("solar_direction")}
 var m:=Lunar.calculate(float(sample.nominal_local_unix),dir);var b:=Lunar.light_estimate(m,solar,sample)
 sky_mat.set_shader_parameter("lunar_albedo",LO);sky_mat.set_shader_parameter("moon_direction",m.direction);sky_mat.set_shader_parameter("moon_north",m.disk_north);sky_mat.set_shader_parameter("moon_radius",m.angular_radius_rad);sky_mat.set_shader_parameter("moon_disk_visibility",b.disk_visibility)
 # Sun beam is already zero beneath horizon. Switch only at -6 degrees
 # when moon energy starts from zero; no visible direction discontinuity.
 if solar.elevation_deg< -6.0:
  sun.global_basis=Solar.light_basis(m.direction);sun.light_energy=b.energy;sun.light_color=Color("#e3e9f1")
 last["lunar"]=m;last["lunar_display"]=b;last["primary_body"]="moon" if solar.elevation_deg< -6.0 else "sun";last["actual_primary_direction"]=sun.global_basis.z;last["actual_primary_energy"]=sun.light_energy;last["moon_sky_direction"]=sky_mat.get_shader_parameter("moon_direction")
 data["lunar"]=m;data["lunar_display"]=b
 return data
