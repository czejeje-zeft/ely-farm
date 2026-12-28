extends Node3D
const Solar=preload("res://solar_position_a109.gd")
const Bind=preload("res://solar_binding_a109_candidate.gd")
const Historical=preload("res://sim_historical_climate_s1.gd")
var sun:DirectionalLight3D
var camera:Camera3D
var pole:MeshInstance3D
var binding:Bind
var env:Environment
var history:Historical
var output:String
func nominal(y:int,m:int,d:int,h:int,minu:int=0)->float:
 return float(Time.get_unix_time_from_datetime_dict({"year":y,"month":m,"day":d,"hour":h,"minute":minu,"second":0}))
func make_sample(t:float,controlled:bool)->Dictionary:
 var s:=history.sample(t,149217)
 s["calendar"]=Time.get_datetime_dict_from_unix_time(int(t))
 s["daylight"]=1.;s["twilight"]=0.;s["elevation"]=0.
 if controlled:
  var d:Vector3=Solar.calculate(t).sun_direction_world
  s["solar_wm2"]=1000.*maxf(0.,d.y);s["cloud_cover_pct"]=0.;s["cloud"]=0.;s["rain"]=0.
 return s
func _ready()->void:
 history=Historical.new();assert(history.initialize())
 output=ProjectSettings.globalize_path("res://../qa/quality/M6/solar-a109/native-fixture");DirAccess.make_dir_recursive_absolute(output)
 env=Environment.new();env.background_mode=Environment.BG_SKY;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color.WHITE;env.ambient_light_energy=.12;env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 var sky:=Sky.new();sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL;sky.radiance_size=Sky.RADIANCE_SIZE_128
 var sm:=ShaderMaterial.new();sm.shader=load("res://climate_sky_a53.gdshader");sm.set_shader_parameter("clear_panorama",load("res://assets/generated/sky-a54/kloppenheim_03_puresky.hdr"));sm.set_shader_parameter("cloudy_panorama",load("res://assets/generated/sky-a54/overcast_soil_puresky.hdr"));sky.sky_material=sm;env.sky=sky
 var world:=WorldEnvironment.new();world.environment=env;add_child(world)
 sun=DirectionalLight3D.new();sun.name="OnlySolarLight";sun.shadow_enabled=true;sun.shadow_bias=.1;sun.shadow_normal_bias=.75;sun.directional_shadow_max_distance=60.;sun.shadow_blur=1.;add_child(sun)
 var plane:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(40,40);plane.mesh=mesh;var gm:=StandardMaterial3D.new();gm.albedo_color=Color(.68,.68,.68);gm.roughness=1.;plane.material_override=gm;plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(plane)
 pole=MeshInstance3D.new();var cm:=CylinderMesh.new();cm.top_radius=.12;cm.bottom_radius=.12;cm.height=2.;pole.mesh=cm;pole.position.y=1.;var pm:=StandardMaterial3D.new();pm.albedo_color=Color(.12,.12,.12);pm.roughness=1.;pole.material_override=pm;add_child(pole)
 camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=24.;camera.position=Vector3(0.,25.,0.);camera.far=70.;add_child(camera);camera.look_at(Vector3.ZERO,Vector3.FORWARD);camera.make_current()
 binding=Bind.new();binding.setup(sun,sm)
 call_deferred("run")
func image_after()->Image:
 for i in range(8):await RenderingServer.frame_post_draw
 return get_viewport().get_texture().get_image()
func measure_shadow(base:Image,with_pole:Image,dir:Vector3)->Dictionary:
 var endpoint:=Solar.pole_shadow(dir,2.)
 var ratio:=Vector2(with_pole.get_size())/get_viewport().get_visible_rect().size
 var origin:=camera.unproject_position(Vector3.ZERO)*ratio;var tip:=camera.unproject_position(Vector3(endpoint.x,0.,endpoint.y))*ratio
 var v:=tip-origin;var norm:=v.normalized()
 var best:float=0.;var count:=0;var sum:=Vector2.ZERO;var base_differences:=0;var perpendicular:=Vector2(-norm.y,norm.x)
 for y in range(maxi(0,floori(minf(origin.y,tip.y)-18)),mini(with_pole.get_height(),ceili(maxf(origin.y,tip.y)+18))):
  for x in range(maxi(0,floori(minf(origin.x,tip.x)-18)),mini(with_pole.get_width(),ceili(maxf(origin.x,tip.x)+18))):
   var p:=Vector2(x+.5,y+.5)-origin
   if p.length()<7. or p.dot(norm)<0. or absf(p.cross(norm))>10.:continue
   var lum:=with_pole.get_pixel(x,y).get_luminance()
   var side_a:=Vector2i((Vector2(x,y)+perpendicular*11.).round());var side_b:=Vector2i((Vector2(x,y)-perpendicular*11.).round())
   if side_a.x<0 or side_a.y<0 or side_b.x<0 or side_b.y<0 or side_a.x>=with_pole.get_width() or side_b.x>=with_pole.get_width() or side_a.y>=with_pole.get_height() or side_b.y>=with_pole.get_height():continue
   var side_lum:float=.5*(with_pole.get_pixelv(side_a).get_luminance()+with_pole.get_pixelv(side_b).get_luminance())
   if base.get_pixel(x,y).get_luminance()-lum>.035:base_differences+=1
   if side_lum-lum>.10:
    var along:=p.dot(norm)
    if along>best:best=along
    count+=1;sum+=p
 var pixels_per_m:=v.length()/endpoint.length()
 var measured:=best/maxf(.001,pixels_per_m)
 var centroid:=sum/maxi(1,count)
 return {"expected_shadow_m":endpoint.length(),"expected_world_xz":endpoint,"expected_screen_direction":norm,"observed_furthest_along_m":measured,"absolute_tip_error_m":absf(measured-endpoint.length()),"observed_dark_px":count,"same_pixel_reference_dark_px":base_differences,"centroid_alignment_dot":centroid.normalized().dot(norm) if count>0 else 0.}
func run()->void:
 var entries:Array=[]
 var checks=[{"name":"march-morning","t":nominal(2027,3,21,7,30)},{"name":"march-noon","t":nominal(2027,3,21,11,25)},{"name":"march-afternoon","t":nominal(2027,3,21,16,30)},{"name":"june-noon","t":nominal(2027,6,21,11,30)},{"name":"december-noon","t":nominal(2027,12,21,11,30)}]
 for x in checks:
  var s:=make_sample(x.t,true);binding.apply(s)
  var solar:Dictionary=binding.last.solar;var dir:Vector3=solar.sun_direction_world
  assert(sun.global_basis.z.dot(dir)>.99999 and sun.global_basis.determinant()>.999)
  var sky_direction:Vector3=binding.last.sky_disk_direction
  assert(sky_direction.dot(dir)>.99999)
  pole.visible=false;var raw_base:Image=await image_after();var base:Image=raw_base.duplicate() as Image
  base.save_png(output.path_join(x.name+"-pole-hidden.png"))
  pole.visible=true;var img:Image=await image_after()
  img.save_png(output.path_join(x.name+".png"))
  var m:Dictionary=measure_shadow(base,img,dir)
  # Near overhead pole can occlude tiny shadow; angular/basis proof remains.
  var visible_test:bool=m.expected_shadow_m>.30
  var pass_shadow:bool=not visible_test or (m.observed_dark_px>4 and m.absolute_tip_error_m<.35 and m.centroid_alignment_dot>.85)
  entries.append({"name":x.name,"controlled_clear_photometric_fixture":true,"solar":solar,"actual_light_basis_z":sun.global_basis.z,"actual_sky_disk":binding.last.sky_disk_direction,"shadow":m,"visible_shadow_test":visible_test,"pass":pass_shadow})
  print("A109_POLE_SHADOW ",x.name," ",m," PASS=",pass_shadow)
 # Actual visual sky disk view at computed morning direction. The pane is
 # outside the camera frustum; no fake sun mesh or second light.
 var solar_morning:=make_sample(nominal(2027,3,21,7,30),true);binding.apply(solar_morning)
 var solar_dir:Vector3=binding.last.solar.sun_direction_world
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE;camera.fov=32.;camera.position=Vector3(0.,3.,0.);camera.look_at(camera.position+solar_dir,Vector3.UP)
 var disk_img:Image=await image_after();disk_img.save_png(output.path_join("actual-sky-disk.png"))
 var mid:=disk_img.get_size()/2;var center_l:=disk_img.get_pixelv(mid).get_luminance()
 var surrounding:float=.25*(disk_img.get_pixelv(mid+Vector2i(30,0)).get_luminance()+disk_img.get_pixelv(mid-Vector2i(30,0)).get_luminance()+disk_img.get_pixelv(mid+Vector2i(0,30)).get_luminance()+disk_img.get_pixelv(mid-Vector2i(0,30)).get_luminance())
 var disk_proof:Dictionary={"expected_screen_center_px":camera.unproject_position(camera.position+solar_dir*100.)*Vector2(disk_img.get_size())/get_viewport().get_visible_rect().size,"image_size":disk_img.get_size(),"center_luminance":center_l,"surrounding_luminance":surrounding,"same_vector":sun.global_basis.z.dot(solar_dir)>.99999}
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=24.;camera.position=Vector3(0.,25.,0.);camera.look_at(Vector3.ZERO,Vector3.FORWARD)
 # Actual historical weather, not synthetic; demonstrate same nominal time
 # direction independent of source weather and natural attenuation/night.
 var weather:Array=[]
 for t in [nominal(2027,1,1,10),nominal(2027,1,4,13,45),nominal(2027,1,4,21)]:
  var s:=make_sample(t,false);binding.apply(s)
  weather.append({"actual_source":s,"solar":binding.last.solar,"beam":binding.last.beam,"light_energy":sun.light_energy})
  var img:Image=await image_after();img.save_png(output.path_join("actual-source-"+str(weather.size())+".png"))
 assert(weather[-1].light_energy==0.)
 var passed:=true
 for e in entries:passed=passed and e.pass
 var f:=FileAccess.open(output.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"single_directional_light":true,"entries":entries,"actual_weather":weather,"disk_visual":disk_proof,"shadow_pass":passed},"\t"));f.close()
 print("A109_FIXTURE_DONE shadow_pass=",passed);get_tree().quit(0 if passed else 1)
