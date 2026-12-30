extends "res://fixture.gd"
const Solar=preload("res://solar_position_a109.gd")
const Lunar=preload("res://lunar_position_a110.gd")
const SOURCE_SUFFIX="COLOR=mix(night,day,daylight)+sunset+sun_component;"
const ADAPTER_SUFFIX="vec3 source_color_legacy=mix(night,day,daylight)+sunset+sun_component;\n    COLOR=source_color_legacy*(source_color_legacy*(source_color_legacy*.305306011+.682171111)+.012522878);"
var sky_ref:Dictionary
var original:ShaderMaterial
var rendered:Array=[]
var source_texture_receipts:Dictionary={}
var samples:Array=[]
var constants:Array=[]
var renderer:String
func device()->Dictionary:
 return {"method":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name(),"api_version":RenderingServer.get_video_adapter_api_version(),"cpu_software_only":true}
func sky_tex(t:Texture2D)->Dictionary:
 var im:=t.get_image();assert(im and not im.is_empty());var d:Dictionary={"path":t.resource_path,"raw_source_sha256":FileAccess.get_sha256(t.resource_path),"width":im.get_width(),"height":im.get_height(),"format":im.get_format(),"mips":im.get_mipmap_count(),"encoded_sha256":bytes_sha(im.get_data())}
 if im.is_compressed():im=im.duplicate() as Image;assert(im.decompress()==OK)
 d["decoded_sha256"]=bytes_sha(im.get_data());return d
func camera_for(species:String)->void:
 var sites:Array=JSON.parse_string(FileAccess.get_file_as_string("res://animal-sites.json"));var site:Dictionary={}
 for s in sites:
  if s.type==("cow" if species=="cow" else "sheep"):site=s;break
 assert(not site.is_empty())
 var home:=Vector2(float(site.x),float(site.z))-Vector2(245,185)
 var target:=Vector3(45.,.04,60.)+Vector3(home.x,0.,home.y)+Vector3.UP*(.78 if species=="cow" else .51)
 var distance:float=3.2 if species=="cow" else 2.4;var height:float=1.56 if species=="cow" else 1.1;var rise:float=height-target.y;var rad:=sqrt(distance*distance-rise*rise);var angle:float=float(site.rot)+1.2
 cam.global_position=target+Vector3(sin(angle)*rad,rise,cos(angle)*rad);cam.look_at(target,Vector3.UP)
 assert(str(cam.global_transform)==sky_ref.source_cameras[species])
func weather_uniforms(tag:String)->Dictionary:
 var sample:Dictionary=sky_ref.weather[tag];var solar:=Solar.calculate(float(sample.nominal_local_unix));var direction:Vector3=solar.sun_direction_world
 assert(str(direction)==str(sample.solar.sun_direction_world),"recorded real solar source differs")
 var beam:=Solar.beam(sample,solar)
 # Exact unchanged source weather120 calculation, extracted at pinned source stage.
 var wx=load("res://sky_weather_source.gd").new();var w:Dictionary=wx.weather120(sample,solar);var again:Dictionary=wx.weather120(sample,solar);assert(w==again and w.azimuth_uv==0.)
 sun.global_basis=Solar.light_basis(direction);sun.light_energy=beam.energy;sun.light_color=Color("#f0f6f0").lerp(Color("#ffbb79"),sample.twilight*.7*(1.-beam.cloud_fraction*.65))
 var moon:=Lunar.calculate(float(sample.nominal_local_unix),direction);var lunar:=Lunar.light_estimate(moon,solar,sample)
 if solar.elevation_deg< -6.0:
  sun.global_basis=Solar.light_basis(moon.direction);sun.light_energy=lunar.energy;sun.light_color=Color("#e3e9f1")
 var v:Dictionary={"cloud_mix":beam.cloud_fraction,"daylight":sample.daylight,"twilight":sample.twilight,"rain_amount":sample.rain,"solar_direction":direction,"solar_disk_visibility":beam.disk_visibility,"sky_irradiance_ratio":w.ratio,"solar_anchor_u":w.solar_anchor_u,"cloud_drift_u":w.azimuth_uv}
 if tag=="clear":
  for k in v:assert(same(v[k],sky_ref.source_clear_uniforms[k]),"exact prior clear source uniform differs "+str(k))
 return v
func bind_weather(mat:ShaderMaterial,v:Dictionary)->Dictionary:
 var rows:Dictionary={}
 for k in v:
  mat.set_shader_parameter(k,v[k]);var rv:Variant=mat.get_shader_parameter(k)
  if rv is Vector3:assert(rv.is_equal_approx(v[k]));rows[k]=[rv.x,rv.y,rv.z]
  else:assert(is_equal_approx(float(rv),float(v[k])));rows[k]=rv
 for k in source_texture_receipts:
  var t:Texture2D=mat.get_shader_parameter(k);assert(t and sky_tex(t)==source_texture_receipts[k])
 return rows
func sample_list(t:Texture2D)->Array:
 var im:=t.get_image();if im.is_compressed():im=im.duplicate() as Image;assert(im.decompress()==OK)
 var found:Array=[]
 # Predeclared source CPU value screening; no raster-driven selection.
 for y in [.12,.24,.36,.48,.60]:
  for x in [.10,.22,.34,.46,.58,.70,.82,.94]:
   var px:=Vector2i(int(float(im.get_width())*float(x)),int(float(im.get_height())*float(y)))
   var c:=im.get_pixelv(px)
   if minf(c.r,minf(c.g,c.b))<.025 or maxf(c.r,maxf(c.g,c.b))>100.:continue
   found.append({"pixel":[px.x,px.y],"uv":[(float(px.x)+.5)/float(im.get_width()),(float(px.y)+.5)/float(im.get_height())],"source_cpu_rgb":[c.r,c.g,c.b],"scale":minf(1.,.8/maxf(c.r,maxf(c.g,c.b)))})
   if found.size()==2:return found
 assert(found.size()==2,"no two meaningful nonclipped source CPU HDR samples");return found
func probe()->void:
 var p:=ShaderMaterial.new();p.shader=load("res://sky_probe.gdshader");env.sky.sky_material=p
 camera_for("cow")
 var cs:Array=[Vector3(.02,.03,.05),Vector3(.18,.18,.18),Vector3(.31,.40,.43),Vector3(.5,.5,.5),Vector3(.75,.75,.75)]
 for i in range(cs.size()):
  var c:Vector3=cs[i]
  p.set_shader_parameter("use_texture",false);p.set_shader_parameter("constant_color",c);p.set_shader_parameter("legacy_output_decode",false)
  await snap("constant-%d-original"%i)
  if renderer=="mobile":
   p.set_shader_parameter("legacy_output_decode",true);await snap("constant-%d-decoded"%i)
  constants.append({"i":i,"source_rgb":[c.x,c.y,c.z]})
 for key in ["clear_panorama","cloudy_panorama","photo_clear","photo_sparse"]:
  var t:Texture2D=original.get_shader_parameter(key);assert(t)
  p.set_shader_parameter("use_texture",true);p.set_shader_parameter("donor",t);p.set_shader_parameter("donor_raw",t)
  var rows:=sample_list(t)
  for i in range(rows.size()):
   p.set_shader_parameter("sample_uv",Vector2(rows[i].uv[0],rows[i].uv[1]));p.set_shader_parameter("sample_scale",rows[i].scale)
   for managed in [true,false]:
    p.set_shader_parameter("use_raw",not managed);p.set_shader_parameter("legacy_output_decode",false)
    await snap("%s-%d-%s-original"%[key,i,"managed" if managed else "raw"])
    if renderer=="mobile":
     p.set_shader_parameter("legacy_output_decode",true);await snap("%s-%d-%s-decoded"%[key,i,"managed" if managed else "raw"])
  samples.append({"key":key,"samples":rows})
 env.sky.sky_material=original
func run()->void:
 out=OS.get_environment("ELY_LIVESTOCK_FACTORIAL_OUT");mode=OS.get_environment("ELY_SKY_WITNESS_MODE");renderer=OS.get_environment("ELY_EXPECT_RENDERER")
 assert(mode in ["diagnose","candidate"] and renderer in ["gl_compatibility","mobile"] and not out.is_empty() and DisplayServer.get_name()!="headless")
 assert(device().method==renderer and (("llvmpipe" in str(device().adapter).to_lower()) or ("lavapipe" in str(device().adapter).to_lower())))
 assert((renderer=="mobile" and device().driver=="vulkan") or (renderer=="gl_compatibility" and str(device().driver).begins_with("opengl3")))
 assert(mode!="candidate" or renderer=="mobile")
 DirAccess.make_dir_recursive_absolute(out)
 receipt=JSON.parse_string(FileAccess.get_file_as_string("res://source-receipt.json"))
 sky_ref=JSON.parse_string(FileAccess.get_file_as_string("res://sky-source-receipt.json"))
 setup_lighting()
 cam=Camera3D.new();cam.fov=60.;add_child(cam);cam.current=true;get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 original=env.sky.sky_material as ShaderMaterial;assert(original.shader.code.sha256_text()==receipt.sky_shader_sha256)
 for k in ["clear_panorama","cloudy_panorama","photo_clear","photo_sparse"]:source_texture_receipts[k]=sky_tex(original.get_shader_parameter(k))
 get_tree().paused=true
 # Nothing other than sky/camera/sun exists. Sun remains present with original
 # source values; shader output stage itself is being isolated, not animal lighting.
 var active:=original
 if mode=="diagnose":await probe()
 else:
  var code:=original.shader.code;assert(code.count(SOURCE_SUFFIX)==1)
  var sh:=Shader.new();sh.code=code.replace(SOURCE_SUFFIX,ADAPTER_SUFFIX)
  active=ShaderMaterial.new();active.shader=sh
  for k in source_texture_receipts:active.set_shader_parameter(k,original.get_shader_parameter(k))
  assert(active.shader.code!=original.shader.code and original.shader.code.sha256_text()==receipt.sky_shader_sha256)
  env.sky.sky_material=active
 for tag in ["clear","overcast_wet","night"]:
  var uniforms:=weather_uniforms(tag);var readbacks:=bind_weather(active,uniforms)
  for species in ["cow","dorper"]:
   camera_for(species);await snap(tag+"-"+species)
   rendered.append({"weather":tag,"camera":species,"camera_transform":str(cam.global_transform),"uniforms":readbacks,"nominal_local_unix":sky_ref.weather[tag].nominal_local_unix,"primary_direction":str(sun.global_basis.z),"primary_energy":sun.light_energy,"primary_color":[sun.light_color.r,sun.light_color.g,sun.light_color.b]})
 assert(original.shader.code.sha256_text()==receipt.sky_shader_sha256)
 var active_hash:=active.shader.code.sha256_text();env.sky.sky_material=original
 assert(env.sky.sky_material==original)
 var f:=FileAccess.open(out.path_join("sky-proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"renderer":renderer,"device":device(),"mode":mode,"source_shader_sha256":receipt.sky_shader_sha256,"active_shader_sha256":active_hash,"source_texture_receipts":source_texture_receipts,"environment":{"tonemap_mode":env.tonemap_mode,"tonemap_exposure":env.tonemap_exposure,"tonemap_white":env.tonemap_white,"adjustment_brightness":env.adjustment_brightness,"adjustment_contrast":env.adjustment_contrast,"adjustment_saturation":env.adjustment_saturation,"background_energy_multiplier":env.background_energy_multiplier,"fog_sky_affect":env.fog_sky_affect},"rendered":rendered,"constants":constants,"samples":samples,"original_shader_untouched":true,"source_sky_resource_restored":true,"isolated_sky_not_moon_or_reflection_approval":true},"  "));f.close()
 print("A121R2_SKY_TRANSFER_NATIVE ",renderer," ",mode);get_tree().quit(0)
