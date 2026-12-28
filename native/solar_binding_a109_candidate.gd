extends RefCounted
const Solar=preload("res://solar_position_a109.gd")
const SKY=preload("res://climate_sky_a109_solar_candidate.gdshader")
var sun:DirectionalLight3D
var sky_mat:ShaderMaterial
var original:Shader
var source_values:Dictionary={}
var last:Dictionary={}
func setup(light:DirectionalLight3D,material:ShaderMaterial)->void:
 sun=light;sky_mat=material;original=material.shader
 for u in original.get_shader_uniform_list():source_values[u.name]=material.get_shader_parameter(u.name)
func apply(sample:Dictionary,enabled:bool=true)->Dictionary:
 assert(sun and sky_mat)
 if not enabled:
  if sky_mat.shader!=original:sky_mat.shader=original
  for n in source_values:
   if source_values[n]!=null:sky_mat.set_shader_parameter(n,source_values[n])
  return {}
 var data:Dictionary=sample if sample.has("solar") else Solar.decorate(sample)
 var solar:Dictionary=data.solar
 var beam:Dictionary=Solar.beam(data,solar)
 var dir:Vector3=solar.sun_direction_world
 # Directional light's local -Z emits away from the solar disk. Near zenith
 # choose robust orthogonal basis; never division by horizontal magnitude.
 sun.global_basis=Solar.light_basis(dir)
 sun.light_energy=beam.energy
 sun.light_color=Color("#f0f6f0").lerp(Color("#ffbb79"),data.twilight*.7*(1.-beam.cloud_fraction*.65))
 if sky_mat.shader!=SKY:
  sky_mat.shader=SKY
  for n in source_values:
   if source_values[n]!=null:sky_mat.set_shader_parameter(n,source_values[n])
 sky_mat.set_shader_parameter("cloud_mix",beam.cloud_fraction)
 sky_mat.set_shader_parameter("daylight",data.daylight)
 sky_mat.set_shader_parameter("twilight",data.twilight)
 sky_mat.set_shader_parameter("rain_amount",data.rain)
 sky_mat.set_shader_parameter("solar_direction",dir)
 sky_mat.set_shader_parameter("solar_disk_visibility",beam.disk_visibility)
 last={"solar":solar,"beam":beam,"actual_light_to_sun":sun.global_basis.z,"actual_emitted_ray":-sun.global_basis.z,"sky_disk_direction":sky_mat.get_shader_parameter("solar_direction")}
 return data
