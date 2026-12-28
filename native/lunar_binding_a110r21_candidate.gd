extends "res://lunar_binding_a110_candidate.gd"
## R2 rejects first sky-fragment lunar disk. Use real camera-relative geometry
## with depth test, angular scale and one A109 directional source. No sky fake.
const SKYR2=preload("res://climate_sky_a110r21_celestial_candidate.gdshader")
const DISK=preload("res://lunar_disk_a110r21_candidate.gdshader")
var moon_mesh:MeshInstance3D
var disk_material:ShaderMaterial
func setup(light:DirectionalLight3D,material:ShaderMaterial)->void:
 super.setup(light,material)
 moon_mesh=MeshInstance3D.new();moon_mesh.name="TrueAngularLunarDiskA110R2";var quad:=QuadMesh.new();quad.size=Vector2.ONE;moon_mesh.mesh=quad;disk_material=ShaderMaterial.new();disk_material.shader=DISK;disk_material.set_shader_parameter("lunar_albedo",LO);moon_mesh.material_override=disk_material
 moon_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;moon_mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED;moon_mesh.ignore_occlusion_culling=true;moon_mesh.custom_aabb=AABB(Vector3(-5000,-5000,-5000),Vector3(10000,10000,10000));sun.add_child(moon_mesh);moon_mesh.visible=false
func apply(sample:Dictionary,enabled:bool=true)->Dictionary:
 if not enabled:
  if is_instance_valid(moon_mesh):moon_mesh.queue_free();moon_mesh=null
  return super.apply(sample,false)
 assert(is_instance_valid(moon_mesh))
 var solar:Dictionary=sample.solar if sample.has("solar") else Solar.calculate(float(sample.nominal_local_unix));var data:Dictionary=sample.duplicate(true) if sample.has("solar") else Solar.decorate(sample)
 var beam:Dictionary=Solar.beam(data,solar);var dir:Vector3=solar.sun_direction_world
 sun.global_basis=Solar.light_basis(dir);sun.light_energy=beam.energy;sun.light_color=Color("#f0f6f0").lerp(Color("#ffbb79"),data.twilight*.7*(1.-beam.cloud_fraction*.65))
 if sky_mat.shader!=SKYR2:
  sky_mat.shader=SKYR2
  for k in source_values:
   if source_values[k]!=null:sky_mat.set_shader_parameter(k,source_values[k])
 sky_mat.set_shader_parameter("cloud_mix",beam.cloud_fraction);sky_mat.set_shader_parameter("daylight",data.daylight);sky_mat.set_shader_parameter("twilight",data.twilight);sky_mat.set_shader_parameter("rain_amount",data.rain);sky_mat.set_shader_parameter("solar_direction",dir);sky_mat.set_shader_parameter("solar_disk_visibility",beam.disk_visibility)
 var m:=Lunar.calculate(float(sample.nominal_local_unix),dir);var b:=Lunar.light_estimate(m,solar,sample)
 if solar.elevation_deg< -6.0:
  sun.global_basis=Solar.light_basis(m.direction);sun.light_energy=b.energy;sun.light_color=Color("#e3e9f1")
 var camera:=sun.get_viewport().get_camera_3d();var distance:=450. if not camera else minf(10000.,camera.far*.93)
 disk_material.set_shader_parameter("moon_direction",m.direction);disk_material.set_shader_parameter("moon_north",m.disk_north);disk_material.set_shader_parameter("moon_radius",m.angular_radius_rad);disk_material.set_shader_parameter("moon_visibility",b.disk_visibility);disk_material.set_shader_parameter("solar_direction",dir);disk_material.set_shader_parameter("daylight",data.daylight);disk_material.set_shader_parameter("sky_distance",distance)
 moon_mesh.visible=b.disk_visibility>.001
 last={"solar":solar,"beam":beam,"sky_disk_direction":sky_mat.get_shader_parameter("solar_direction"),"lunar":m,"lunar_display":b,"primary_body":"moon" if solar.elevation_deg< -6. else "sun","actual_primary_direction":sun.global_basis.z,"actual_primary_energy":sun.light_energy,"moon_sky_direction":disk_material.get_shader_parameter("moon_direction"),"actual_disk_visible":moon_mesh.visible,"actual_disk_distance":distance}
 data["lunar"]=m;data["lunar_display"]=b;return data
