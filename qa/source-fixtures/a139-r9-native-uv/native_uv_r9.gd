extends Node3D
## R9 data-only UV fixture; exact R5 six packed scan bytes, synthetic pure earth.
## No estate migration, no shader override, no displacement, no separate surface.
const ROOT:Vector3=Vector3(-128.,0.,-128.)
const CENTER:=Vector2(-81.,-74.25)
const PACKED:Dictionary={
 "a139-pilot-r2/grass-albedo-height.png":"19662d3f19b5231bc52b09df690f822658b694c36c1ebe4003ec92db7bc77b74",
 "a139-pilot-r2/earth-albedo-height.png":"e03a18ccd072c1f378e2d67ff1b5dcc19e233c6a42ced91dfa6d95e2cbf601f1",
 "a139-pilot-r2/road-albedo-height.png":"ef20b7a9715e631d5eab484d1397258c267bf1867da8f3c0904ac1aee0255377",
 "a139-pilot/grass-normal-roughness.png":"9dfb68a1d1a40dd0338e2645ab74290aa0dee6d6fd3f0214f3e68c2a7b6593bd",
 "a139-pilot/earth-normal-roughness.png":"d604924a3dca0203ce4c528f8b058d1375a045d4ce729d5a975ff0d79aa1ef02",
 "a139-pilot/road-normal-roughness.png":"0ca648b4c75877118bb93b68409d17c4a4403b2621656ac97e8d8998d93236ee"
}
const TILE:=Rect2(-92.,-109.,38.,50.)
const EARTH:=Rect2(-88.,-88.,19.,26.)
const ROAD:=Rect2(-68.,-90.,4.,30.)
var terrain:Terrain3D
var cam:Camera3D
var probe:ReflectionProbe
var assets:Array[Terrain3DTextureAsset]=[]
var out:String
var source:PackedByteArray
var candidate:PackedByteArray
var heights:PackedByteArray
var shots:Array=[]
var shader_sha:String
var native_uv_scales:Array=[]
func die(reason:String)->void:
 push_error("A139_R9_REJECTED "+reason);get_tree().quit(2)
func sha(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func write_json(name:String,data:Variant)->void:
 var f:=FileAccess.open(out.path_join(name),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify(data,"\t"));f.close()
func write_bin(name:String,data:PackedByteArray)->void:
 var f:=FileAccess.open(out.path_join(name),FileAccess.WRITE);assert(f);f.store_buffer(data);f.close()
func closed(rect:Rect2,p:Vector2)->bool:return p.x>=rect.position.x and p.y>=rect.position.y and p.x<=rect.end.x and p.y<=rect.end.y
func asset_receipt()->Array:
 var rows:Array=[]
 for a:Terrain3DTextureAsset in assets:rows.append({"id":a.id,"name":a.name,"uv_scale":a.uv_scale,"albedo_instance":a.albedo_texture.get_instance_id(),"normal_instance":a.normal_texture.get_instance_id(),"normal_depth":a.normal_depth,"displacement_scale":a.displacement_scale,"detiling_rotation":a.detiling_rotation,"detiling_shift":a.detiling_shift})
 return rows
func source_map()->Dictionary:
 source.resize(256*256*4);candidate.resize(source.size());heights.resize(source.size())
 var changed:int=0;var core:int=0;var feather:int=0;var all_earth:int=0
 for z:int in range(256):
  for x:int in range(256):
   var i:int=(z*256+x)*4;var p:=Vector2(ROOT.x,ROOT.z)+Vector2(x,z)*.5
   var cv:int=4 if not closed(TILE,p) else (2<<27 if closed(ROAD,p) else (1<<27 if closed(EARTH,p) else 0))
   var next:int=cv
   if cv==(1<<27):
    all_earth+=1
    var gate:float=1.-smoothstep(3.,4.5,p.distance_to(CENTER))
    var weight:int=roundi(gate*255.)
    if weight>0:
     next=cv|(3<<22)|(weight<<14);changed+=1;core+=int(weight==255);feather+=int(weight<255)
   source.encode_u32(i,cv);candidate.encode_u32(i,next);heights.encode_float(i,.04)
 assert(changed>100 and core>50 and feather>30)
 write_bin("control-original.rf",source);write_bin("control-uv.rf",candidate);write_bin("height.rf",heights)
 return {"changed":changed,"core":core,"feather":feather,"pure_earth_total":all_earth,"source_sha256":sha(source),"candidate_sha256":sha(candidate),"height_sha256":sha(heights)}
func apply_control(raw:PackedByteArray)->Dictionary:
 var h:=Image.create_from_data(256,256,false,Image.FORMAT_RF,heights)
 var c:=Image.create_from_data(256,256,false,Image.FORMAT_RF,raw)
 var color:=Image.create(256,256,false,Image.FORMAT_RGBA8);color.fill(Color(1.,1.,1.,128./255.))
 var maps:Array[Image]=[h,c,color];terrain.data.import_images(maps,ROOT)
 await get_tree().process_frame;await get_tree().physics_frame
 var bad:int=0;var visible:int=0;var max_err:float=0.;var mixed:int=0
 var observed:=PackedByteArray();observed.resize(raw.size())
 for z in range(256):
  for x in range(256):
   var i:int=(z*256+x)*4;var p:=ROOT+Vector3(float(x)*.5,0.,float(z)*.5)
   var expected:int=raw.decode_u32(i);var got:int=terrain.data.get_control(p);observed.encode_u32(i,got)
   if got!=expected:bad+=1
   if (expected&4)==0:
    visible+=1;var y:float=terrain.data.get_height(p)
    if not is_finite(y):bad+=1
    else:max_err=maxf(max_err,absf(y-.04))
   if ((got>>22)&31)==3:mixed+=1
 var current_shader:String=RenderingServer.shader_get_code(terrain.material.get_shader_rid()).sha256_text()
 return {"ok":bad==0 and max_err<1e-6 and current_shader==shader_sha and terrain.collision_mode==0 and terrain.tessellation_level==0 and terrain.data.get_regions_active().size()==4 and terrain.assets.get_texture_count()==4,"bad":bad,"visible":visible,"max_height_error_m":max_err,"overlay3_points":mixed,"expected_sha256":sha(raw),"native_control_sha256":sha(observed),"shader_sha256":current_shader,"collision_disabled":terrain.collision_mode==0,"tessellation_level":terrain.tessellation_level}
func point_to_raster(point:Vector3,size:Vector2i)->Array:
 var q:Vector3=cam.get_camera_transform().affine_inverse()*point;var clip:Vector4=cam.get_camera_projection()*Vector4(q.x,q.y,q.z,1.)
 return [(clip.x/clip.w+1.)*.5*size.x,(1.-clip.y/clip.w)*.5*size.y]
func polygon(x0:float,z0:float,x1:float,z1:float,size:Vector2i)->Array:
 var a:Array=[]
 for p:Vector2 in [Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z1)]:a.append(point_to_raster(Vector3(p.x,.04,p.y),size))
 return a
func capture(tag:String)->Dictionary:
 var start:int=Time.get_ticks_usec();var times:Array=[]
 for i in range(5):
  await RenderingServer.frame_post_draw
  var now:int=Time.get_ticks_usec();times.append(float(now-start)/1000.);start=now
 var image:Image=get_viewport().get_texture().get_image()
 if not image or image.is_empty() or image.get_size()!=Vector2i(1280,700) or image.save_png(out.path_join(tag+".png"))!=OK:return {}
 var s:Vector2i=image.get_size()
 var row:Dictionary={"tag":tag,"camera":str(cam.global_transform),"projection":str(cam.get_camera_projection()),"raster":[s.x,s.y],"frame_ms":times,"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"shader_sha256":RenderingServer.shader_get_code(terrain.material.get_shader_rid()).sha256_text()}
 if cam.projection==Camera3D.PROJECTION_ORTHOGONAL:
  row["core"]=polygon(CENTER.x-1.8,CENTER.y-1.8,CENTER.x+1.8,CENTER.y+1.8,s)
  row["core_wide_x"]=polygon(CENTER.x-2.7,CENTER.y-.6,CENTER.x+2.7,CENTER.y+.6,s)
  row["grass"]=polygon(-91.,-77.,-89.,-72.,s)
  row["road"]=polygon(-67.5,-77.,-64.5,-72.,s)
  row["unchanged_earth"]=polygon(-87.5,-81.5,-85.,-80.,s)
  row["fade_extent"]=polygon(CENTER.x-5.5,CENTER.y-5.5,CENTER.x+5.5,CENTER.y+5.5,s)
 shots.append(row);write_json("interim-shots.json",shots);return row
func view(distance:float)->void:
 if distance==0.:
  cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=16.;cam.position=Vector3(CENTER.x+2.,24.,CENTER.y);cam.look_at(Vector3(CENTER.x+2.,.04,CENTER.y),Vector3.FORWARD)
 else:
  cam.projection=Camera3D.PROJECTION_PERSPECTIVE;cam.fov=72.
  var height:float=1.1 if distance==2. else 1.6;var direction:=Vector2(.882935,-.469496)
  cam.position=Vector3(CENTER.x,.06,CENTER.y)+Vector3(direction.x,0.,direction.y)*sqrt(distance*distance-height*height)+Vector3.UP*height;cam.look_at(Vector3(CENTER.x,.06,CENTER.y),Vector3.UP)
 cam.reset_physics_interpolation()
func _ready()->void:
 if DisplayServer.get_name()=="headless":die("native renderer required");return
 out=OS.get_environment("ELY_A139_R9_OUT");if out.is_empty():die("no output destination");return
 DirAccess.make_dir_recursive_absolute(out)
 for path in PACKED:
  if FileAccess.get_sha256("res://"+str(path))!=PACKED[path]:die("exact R5 matched scan "+str(path));return
 var env:=WorldEnvironment.new();add_child(env);env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.23,.36,.57);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.37
 var sun:=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-65.,-30.,0.);sun.light_energy=1.2;sun.shadow_enabled=true
 probe=ReflectionProbe.new();probe.size=Vector3(8.2,3.5,4.1);probe.position=Vector3(CENTER.x,1.,CENTER.y);probe.update_mode=ReflectionProbe.UPDATE_ALWAYS;add_child(probe)
 cam=Camera3D.new();add_child(cam);cam.current=true;view(0.)
 terrain=Terrain3D.new();terrain.free_editor_textures=false;add_child(terrain);terrain.set_camera(cam);terrain.region_size=128;terrain.vertex_spacing=.5;terrain.collision_mode=0;terrain.material.world_background=0;terrain.material.auto_shader_enabled=false;terrain.material.show_checkered=false;terrain.material.macro_variation_enabled=false
 for i in range(3):
  var a:=Terrain3DTextureAsset.new();a.id=i;a.name=["grass","earth","road"][i];a.uv_scale=[.7142857,1./2.3,.5][i];a.detiling_rotation=0.;a.detiling_shift=0.;a.normal_depth=.9
  var al:=Image.load_from_file("res://a139-pilot-r2/"+a.name+"-albedo-height.png");var nr:=Image.load_from_file("res://a139-pilot/"+a.name+"-normal-roughness.png")
  assert(al and nr and al.get_size()==Vector2i(2048,2048) and nr.get_size()==al.get_size());al.convert(Image.FORMAT_RGBA8);nr.convert(Image.FORMAT_RGBA8);assert(al.generate_mipmaps()==OK and nr.generate_mipmaps()==OK)
  a.albedo_texture=ImageTexture.create_from_image(al);a.normal_texture=ImageTexture.create_from_image(nr);assets.append(a)
 # Add the exact same earth scan resource at native ID3, only UV scalar differs.
 # It is already present in ORIGINAL state but unused by any control.
 var alt:=Terrain3DTextureAsset.new();alt.id=3;alt.name="earth_true_2p3m";alt.uv_scale=2./2.3;alt.detiling_rotation=0.;alt.detiling_shift=0.;alt.normal_depth=.9;alt.albedo_texture=assets[1].albedo_texture;alt.normal_texture=assets[1].normal_texture;assets.append(alt)
 terrain.assets.set_texture_list(assets);terrain.material.set_shader_param("blend_sharpness",.12)
 var map_receipt:=source_map();var native_code:String=RenderingServer.shader_get_code(terrain.material.get_shader_rid());shader_sha=native_code.sha256_text()
 if native_code.is_empty():die("native active shader code readback missing");return
 var code_file:=FileAccess.open(out.path_join("native-active-shader.gdshader"),FileAccess.WRITE);if not code_file:die("native shader evidence write");return
 code_file.store_string(native_code);code_file.close()
 var actual_uv:Variant=RenderingServer.material_get_param(terrain.material.get_material_rid(),"_texture_uv_scale_array")
 if not (actual_uv is PackedFloat32Array or actual_uv is PackedFloat64Array or actual_uv is Array) or actual_uv.size()<4:die("native uv scale array missing");return
 for i in range(4):
  if not is_equal_approx(float(actual_uv[i]),assets[i].uv_scale):die("native UV scale mismatch");return
  native_uv_scales.append(float(actual_uv[i]))
 var asset_ini:=asset_receipt();assert(asset_ini.size()==4 and assets[1].albedo_texture==alt.albedo_texture and assets[1].normal_texture==alt.normal_texture and shader_sha.length()==64 and not terrain.material.shader_override_enabled)
 var initial:=await apply_control(source)
 if not initial.ok or initial.native_control_sha256!=map_receipt.source_sha256 or initial.overlay3_points!=0:write_json("reject-original.json",initial);die("exact original controls");return
 var states:Array=[initial]
 for variant in ["original","native-uv","restored"]:
  if variant!="original":
   var r:=await apply_control(candidate if variant=="native-uv" else source);states.append(r)
   if not r.ok or r.expected_sha256!=r.native_control_sha256 or r.overlay3_points!=(map_receipt.changed if variant=="native-uv" else 0) or asset_receipt()!=asset_ini:write_json("reject-"+variant+".json",r);die("exact native data-only control");return
  for distance in ([0.,2.,6.] if variant!="restored" else [0.]):
   view(distance);await get_tree().physics_frame
   if (await capture(variant+("-top" if distance==0. else "-%dm"%int(distance)))).is_empty():die("native capture");return
 write_json("proof.json",{"actual_native":true,"fixture_not_world":true,"photo_acceptance":false,"source_scope":"synthetic flat owner with exact R5 matched 6 packed scan bytes","scan_hashes":PACKED,"same_owner_no_extra_geometry":true,"collision_disabled":true,"tessellation_not_tested":true,"shader_unmodified":true,"shader_sha256":shader_sha,"native_source_effective_earth_width_m":4.6,"corrected_effective_earth_width_m":2.3,"assets":asset_ini,"native_uv_scales":native_uv_scales,"mapping":map_receipt,"states":states,"shots":shots,"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name()})
 print("A139_R9_NATIVE_UV_ACTUAL_REVIEW_REQUIRED");get_tree().quit(0)
