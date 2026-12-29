extends "res://lunar_binding_a110r21_candidate.gd"
## Narrow sky background only; actual A110R2.1 celestial and beam math retained.
const SKY121=preload("res://climate_sky_a121r2_photo_candidate.gdshader")
const PHOTO_CLEAR="res://assets/generated/sky-a121r2/qwantani_noon_diffuse_repaired.hdr"
const PHOTO_SPARSE="res://assets/generated/sky-a121r2/kloofendal_48d_partly_cloudy_puresky.hdr"
var photo_enabled:bool=false
var clear_photo:Texture2D
var sparse_photo:Texture2D
var solar_anchor_u:float=.6
var wind_time:float=-1.
var wind_azimuth:float=0.
func setup(light:DirectionalLight3D,material:ShaderMaterial)->void:
 super.setup(light,material)
 clear_photo=photo_asset121(PHOTO_CLEAR);sparse_photo=photo_asset121(PHOTO_SPARSE)
 assert(clear_photo and sparse_photo and clear_photo.get_size()==Vector2(2048,1024) and sparse_photo.get_size()==Vector2(2048,1024))
func photo_asset121(path:String)->Texture2D:
 if ResourceLoader.exists(path):return load(path) as Texture2D
 var im:=Image.load_from_file(path);assert(im and not im.is_empty());return ImageTexture.create_from_image(im)
func panoramas120()->Dictionary:
 return {"clear_panorama":sky_mat.get_shader_parameter("clear_panorama"),"cloudy_panorama":sky_mat.get_shader_parameter("cloudy_panorama")}
func restore_panoramas120(pair:Dictionary)->void:
 for key in pair:
  if pair[key]!=null:sky_mat.set_shader_parameter(key,pair[key])
func weather120(data:Dictionary,solar:Dictionary)->Dictionary:
 var h:float=maxf(0.,float(solar.sun_direction_world.y))
 # Haurwitz GHI: https://pvlib-python.readthedocs.io/en/stable/_modules/pvlib/clearsky.html
 var ref:float=1098.*h*exp(-.059/maxf(h,.001))
 var ghi:float=maxf(0.,float(data.get("solar_wm2",0.)))
 var ratio:float=clampf(ghi/maxf(60.,ref),0.,1.25) if h>.05 else 1.
 var now:float=float(data.nominal_local_unix);var east:float=float(data.get("wind_to_east_mps",0.));var south:float=float(data.get("wind_to_south_mps",0.))
 # One deterministic visual dome rotation. Zero drift at paused game time;
 # use actual zonal 10m wind as PROXY, no measured cloud height/motion claim.
 # Re-anchor to source bearing on large seeks; no state written into saves.
 if wind_time<0. or absf(now-wind_time)>300.:
  var sun_dir:Vector3=solar.sun_direction_world;solar_anchor_u=fposmod(atan2(sun_dir.x,-sun_dir.z)/TAU,1.)
  wind_azimuth=0.
 else:wind_azimuth=fposmod(wind_azimuth+east*(now-wind_time)/(TAU*2000.),1.)
 wind_time=now
 return {"cloud_fraction":clampf(float(data.get("cloud_cover_pct",0.))/100.,0.,1.),"ghi_wm2":ghi,"haurwitz_reference_wm2":ref,"ratio":ratio,"solar_anchor_u":solar_anchor_u,"azimuth_uv":wind_azimuth,"east_wind_proxy_mps":east,"south_wind_mps":south,"visual_only":true}
func apply(sample:Dictionary,enabled:bool=true)->Dictionary:
 if not enabled:
  if is_instance_valid(moon_mesh):moon_mesh.queue_free();moon_mesh=null
  return super.apply(sample,false)
 if not photo_enabled:
  var pair:=panoramas120();var original_data:Dictionary=super.apply(sample,true);restore_panoramas120(pair);return original_data
 assert(is_instance_valid(moon_mesh))
 var solar:Dictionary=sample.solar if sample.has("solar") else Solar.calculate(float(sample.nominal_local_unix));var data:Dictionary=sample.duplicate(true) if sample.has("solar") else Solar.decorate(sample)
 var beam:Dictionary=Solar.beam(data,solar);var dir:Vector3=solar.sun_direction_world
 sun.global_basis=Solar.light_basis(dir);sun.light_energy=beam.energy;sun.light_color=Color("#f0f6f0").lerp(Color("#ffbb79"),data.twilight*.7*(1.-beam.cloud_fraction*.65))
 if sky_mat.shader!=SKY121:
  var pair:=panoramas120();sky_mat.shader=SKY121;restore_panoramas120(pair)
  sky_mat.set_shader_parameter("photo_clear",clear_photo);sky_mat.set_shader_parameter("photo_sparse",sparse_photo)
 sky_mat.set_shader_parameter("cloud_mix",beam.cloud_fraction);sky_mat.set_shader_parameter("daylight",data.daylight);sky_mat.set_shader_parameter("twilight",data.twilight);sky_mat.set_shader_parameter("rain_amount",data.rain);sky_mat.set_shader_parameter("solar_direction",dir);sky_mat.set_shader_parameter("solar_disk_visibility",beam.disk_visibility)
 var wd:=weather120(data,solar)
 sky_mat.set_shader_parameter("sky_irradiance_ratio",wd.ratio)
 sky_mat.set_shader_parameter("solar_anchor_u",wd.solar_anchor_u)
 sky_mat.set_shader_parameter("cloud_drift_u",wd.azimuth_uv)

 var m:=Lunar.calculate(float(sample.nominal_local_unix),dir);var b:=Lunar.light_estimate(m,solar,sample)
 if solar.elevation_deg< -6.0:
  sun.global_basis=Solar.light_basis(m.direction);sun.light_energy=b.energy;sun.light_color=Color("#e3e9f1")
 var camera:=sun.get_viewport().get_camera_3d();var distance:=450. if not camera else minf(10000.,camera.far*.93)
 disk_material.set_shader_parameter("moon_direction",m.direction);disk_material.set_shader_parameter("moon_north",m.disk_north);disk_material.set_shader_parameter("moon_radius",m.angular_radius_rad);disk_material.set_shader_parameter("moon_visibility",b.disk_visibility);disk_material.set_shader_parameter("solar_direction",dir);disk_material.set_shader_parameter("daylight",data.daylight);disk_material.set_shader_parameter("sky_distance",distance)
 moon_mesh.visible=b.disk_visibility>.001
 last={"solar":solar,"beam":beam,"sky_disk_direction":sky_mat.get_shader_parameter("solar_direction"),"lunar":m,"lunar_display":b,"primary_body":"moon" if solar.elevation_deg< -6. else "sun","actual_primary_direction":sun.global_basis.z,"actual_primary_energy":sun.light_energy,"moon_sky_direction":disk_material.get_shader_parameter("moon_direction"),"actual_disk_visible":moon_mesh.visible,"actual_disk_distance":distance}
 last["photo_weather_calibration"]=wd;data["lunar"]=m;data["lunar_display"]=b;return data
