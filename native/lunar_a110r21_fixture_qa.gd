extends Node3D
const Lunar=preload("res://lunar_position_a110.gd")
const Solar=preload("res://solar_position_a109.gd")
const Bind=preload("res://lunar_binding_a110r21_candidate.gd")
var sun:DirectionalLight3D
var sm:ShaderMaterial
var camera:Camera3D
var binding:Bind
var out:String
func sample(stamp:float,cloud:float=0.)->Dictionary:
 var solar:=Solar.calculate(stamp)
 return {"calendar":solar.calendar,"nominal_local_unix":stamp,"solar_wm2":1000.*maxf(0.,solar.sun_direction_world.y),"cloud_cover_pct":cloud*100.,"cloud":cloud,"rain":0.}
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M6/lunar-a110");var refs:Array=JSON.parse_string(FileAccess.get_file_as_string(out.path_join("jpl-reference.json")));assert(refs.size()==724)
 var errors:Dictionary={"direction_deg":0.,"altitude_deg":0.,"diam_arcsec":0.,"phase_fraction":0.}
 for r in refs:
  var solar:=Solar.calculate(r.local_unix);var m:=Lunar.calculate(r.local_unix,solar.sun_direction_world);var az:=deg_to_rad(float(r.az));var elev:=deg_to_rad(float(r.el));var ref:=Vector3(sin(az)*cos(elev),sin(elev),-cos(az)*cos(elev));var actual:Vector3=m.direction
  errors.direction_deg=maxf(errors.direction_deg,rad_to_deg(atan2(actual.cross(ref).length(),actual.dot(ref))));errors.altitude_deg=maxf(errors.altitude_deg,absf(m.elevation_deg-float(r.el)));errors.diam_arcsec=maxf(errors.diam_arcsec,absf(rad_to_deg(m.angular_radius_rad)*7200.-float(r.diam_arcsec)));errors.phase_fraction=maxf(errors.phase_fraction,absf(m.illumination_fraction-float(r.phase)))
 assert(errors.direction_deg<.04 and errors.altitude_deg<.04 and errors.diam_arcsec<1.0 and errors.phase_fraction<.004,str(errors))
 # USNO rise/set use standard upper limb + atmospheric refraction. Our
 # airless center crossings use approximate -0.833deg, explicitly not exact.
 var day:float=Time.get_unix_time_from_datetime_dict({"year":2027,"month":1,"day":22,"hour":0,"minute":0,"second":0});var crossing:Array=[];var prev:float=-999.
 for i in range(1440):
  var t:=day+float(i)*60.;var solar:=Solar.calculate(t);var m:=Lunar.calculate(t,solar.sun_direction_world);var e:float=m.elevation_deg+.5667+rad_to_deg(m.angular_radius_rad)
  if i>0 and e*prev<=0.:crossing.append(i)
  prev=e
 assert(crossing.size()==2 and absi(crossing[0]-320)<=3 and absi(crossing[1]-1074)<=3,str(crossing))
 var env:=Environment.new();env.background_mode=Environment.BG_SKY;env.ambient_light_energy=.105
 var sky:=Sky.new();sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL;sky.radiance_size=Sky.RADIANCE_SIZE_128
 sm=ShaderMaterial.new();sm.shader=load("res://climate_sky_a53.gdshader");sm.set_shader_parameter("clear_panorama",load("res://assets/generated/sky-a54/kloppenheim_03_puresky.hdr"));sm.set_shader_parameter("cloudy_panorama",load("res://assets/generated/sky-a54/overcast_soil_puresky.hdr"));sky.sky_material=sm;env.sky=sky
 var world:=WorldEnvironment.new();world.environment=env;add_child(world);sun=DirectionalLight3D.new();sun.name="SingleCelestialDirectional";sun.shadow_enabled=true;add_child(sun)
 camera=Camera3D.new();camera.fov=8.;camera.position=Vector3(0,3.,0.);camera.far=500.;add_child(camera);camera.make_current();binding=Bind.new();binding.setup(sun,sm)
 var checks:Array=[{"name":"full-night","t":1800651600.},{"name":"quarter-night","t":1800046800.},{"name":"day-crescent","t":1798794000.},{"name":"new-day","t":1799409600.},{"name":"below-horizon","t":1800446400.},{"name":"full-cloud","t":1800651600.,"cloud":1.}]
 var proof:Array=[]
 for c in checks:
  binding.apply(sample(c.t,c.get("cloud",0.)));var m:Dictionary=binding.last.lunar;var d:Dictionary=binding.last.lunar_display;var solar:Dictionary=binding.last.solar;var md:Vector3=m.direction;var sd:Vector3=solar.sun_direction_world
  assert(md.dot(binding.last.moon_sky_direction)>.99999 and sd.dot(binding.last.sky_disk_direction)>.99999)
  if c.name in ["full-night","quarter-night"]:assert(sun.global_basis.z.dot(md)>.99999 and sun.light_energy>0. and sun.light_energy<.002 and d.disk_visibility>.9)
  else:
   assert(d.energy==0.)
   if c.name in ["new-day","below-horizon","full-cloud"]:assert(d.disk_visibility==0.)
  if c.name=="day-crescent":assert(d.disk_visibility>.9 and sun.global_basis.z.dot(sd)>.99999 and d.energy==0.)
  var row:Dictionary={"name":c.name,"moon":m,"display":d,"solar":solar,"actual_primary":binding.last.primary_body,"actual_primary_energy":sun.light_energy,"single_light":find_children("*","DirectionalLight3D",true,false).size()==1}
  if DisplayServer.get_name()!="headless":
   var look:=md if m.elevation_deg>0. else Vector3(md.x,.2,md.z).normalized();camera.look_at(camera.position+look,Vector3.UP)
   var cases:Array=[8.,75.] if c.name=="full-night" else [8.]
   for fov in cases:
    camera.fov=fov;var show:bool=binding.moon_mesh.visible;binding.moon_mesh.visible=false
    for i in range(5):await RenderingServer.frame_post_draw
    var baseline:=get_viewport().get_texture().get_image();binding.moon_mesh.visible=show
    for i in range(5):await RenderingServer.frame_post_draw
    var img:=get_viewport().get_texture().get_image();var name:String=c.name+"-fov"+str(int(fov));assert(img.save_png(out.path_join("r21-"+name+".png"))==OK)
    var ratio:=Vector2(img.get_size())/get_viewport().get_visible_rect().size;var center:=camera.unproject_position(camera.position+look*100.)*ratio;var right:Vector3=md.cross(m.disk_north).normalized();var edge:=camera.unproject_position(camera.position+(md+right*tan(m.angular_radius_rad))*100.)*ratio;var radius:float=center.distance_to(edge) if m.elevation_deg>0. else 0.
    var found:=0;var sum:=Vector2.ZERO;var mn:=Vector2(INF,INF);var mx:=Vector2(-INF,-INF)
    for yy in range(maxi(0,int(center.y-radius*1.6-5)),mini(img.get_height(),int(center.y+radius*1.6+6))):
     for xx in range(maxi(0,int(center.x-radius*1.6-5)),mini(img.get_width(),int(center.x+radius*1.6+6))):
      var aa:=img.get_pixel(xx,yy);var bb:=baseline.get_pixel(xx,yy)
      if Vector3(aa.r-bb.r,aa.g-bb.g,aa.b-bb.b).length()>.035:
       var pt:=Vector2(xx+.5,yy+.5);found+=1;sum+=pt;mn=mn.min(pt);mx=mx.max(pt)
    var expected_disk_px:float=PI*radius*radius;var centroid:=sum/maxi(found,1)
    if c.name=="full-night":assert(found>maxf(2.,expected_disk_px*.55) and center.distance_to(centroid)<maxf(2.5,radius*.15),"actual full disk pixel projection "+str([found,expected_disk_px,centroid,center]))
    elif c.name in ["quarter-night","day-crescent"]:assert(found>maxf(3.,expected_disk_px*.12) and found<expected_disk_px*.80,"actual lit partial disk pixels "+str([found,expected_disk_px]))
    else:assert(not show and found==0,"no visible lunar pixels for hidden disk")
    if not row.has("actual_images"):row["actual_images"]=[]
    row.actual_images.append({"name":name,"fov_deg":fov,"image_size":str(img.get_size()),"expected_center_px":str(center),"expected_radius_px":radius,"delta_pixel_count":found,"centroid_px":str(centroid),"actual_bbox_px":str(mx-mn) if found>0 else "none","visible":show,"expected_full_disk_pixels":expected_disk_px})
    if c.name=="full-night" and fov<10.:
     var lums:Array[float]=[];var clipped:int=0
     for yy in range(int(center.y-radius*.75),int(center.y+radius*.75)+1):
      for xx in range(int(center.x-radius*.75),int(center.x+radius*.75)+1):
       if Vector2(xx+.5,yy+.5).distance_to(center)>radius*.72:continue
       var px:=img.get_pixel(xx,yy);lums.append(px.get_luminance());if maxf(px.r,maxf(px.g,px.b))>.995:clipped+=1
     lums.sort();var low:float=lums[floori(lums.size()*.1)];var high:float=lums[floori(lums.size()*.9)]
     assert(float(clipped)/float(lums.size())<.05 and high-low>.035,"actual NASA lunar surface remains clipped or has no contrast: "+str([clipped,lums.size(),low,high]))
     row["actual_surface_luma_p10"]=low;row["actual_surface_luma_p90"]=high;row["actual_clipped_fraction"]=float(clipped)/float(lums.size())
   row["actual_render"]=true
  proof.append(row)
 var f:=FileAccess.open(out.path_join("actual-engine-lunar-r21-proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_engine_samples":refs.size(),"max_errors":errors,"usno_reference_rise_set_wib":[320,1074],"approx_upper_limb_refraction_crossing_minutes":crossing,"single_directional_light":true,"actual_native":DisplayServer.get_name()!="headless","fixtures":proof},"\t"));f.close();print("A110R21_LUNAR_ACTUAL_ENGINE_AND_PIXELS_PASS ",refs.size()," ",errors," crossings=",crossing);get_tree().quit(0)
