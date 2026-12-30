extends Node3D
## Distinct tiny backend comparison; exact A151 bridge is NOT installed in the world.
const A=preload("res://terrain_a151_r5_native_adapter.gd")
const History=preload("res://sim_historical_climate_s1.gd")
const ROOT="res://assets/terrain-a151/"
const BIND="de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d"
const REF="f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d"
const GEN="f94ac2418646bcceba78adefa090cfd6ce0f0874b4a17500e374ccf5b42fc5b3"
const WET="cda26fc38422f5dafd21d62c87d517972c31794888521dc8a00c76d7e6979543"
var out:String
var a:A
var tile:MeshInstance3D
var a57:MeshInstance3D
var cam:Camera3D
var probe:ReflectionProbe
var before:Dictionary
var images:Dictionary={}
func reject(reason:String)->bool:
 print("A151_MOBILE_TINY_REJECTED ",reason);get_tree().quit(1);return false
func sha(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func write_json(path:String,d:Dictionary)->bool:
 var f:=FileAccess.open(out.path_join(path),FileAccess.WRITE)
 if not f:return false
 f.store_string(JSON.stringify(d,"  "));f.close();return true
func image_row(im:Image)->Dictionary:
 if not im or im.is_empty():return {}
 var m:Array=[]
 var data:=im.get_data()
 for level in range(im.get_mipmap_count()+1):
  var begin:int=im.get_mipmap_offset(level)
  var end:int=im.get_mipmap_offset(level+1) if level<im.get_mipmap_count() else im.get_data_size()
  m.append(sha(data.slice(begin,end)))
 return {"size":str(im.get_size()),"format":im.get_format(),"mips":im.get_mipmap_count(),"bytes":im.get_data_size(),"sha":sha(data),"mip_sha":m}
func raw_tile(path:String,offset:Vector2i)->PackedByteArray:
 var raw:=FileAccess.get_file_as_bytes(ROOT+path)
 if raw.size()!=256*256*4:return PackedByteArray()
 var result:=PackedByteArray()
 for y in range(128):
  var start:int=((offset.y+y)*256+offset.x)*4
  result.append_array(raw.slice(start,start+128*4))
 return result
# Exact reusable shader/atlas/read_layer/calibrate helper subset from c8030c66; SHA f172f3e9… of complete original.
func probe_shader()->Shader:
 var sh:=Shader.new()
 # Actual all-mip texelFetch, never RenderingServer.texture_2d_layer_get.
 # Opaque RGB plus opaque alpha-in-R/validity planes avoid framebuffer alpha
 # premultiplication ambiguity. Source equality compares all four channels.
 sh.code="""shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D original_tex:filter_nearest_mipmap,repeat_disable;
uniform sampler2DArray array_tex:filter_nearest_mipmap,repeat_disable;
uniform ivec2 base_size;
uniform int mip_count;
uniform int selected_layer;
uniform int expected_layers;
uniform bool compare_source;
void fragment(){
 ivec2 p=ivec2(floor(UV*vec2(float(base_size.x+base_size.x/2),float(base_size.y*2))));
 int plane=p.y/base_size.y;p.y=p.y-plane*base_size.y;
 bool valid=false;int lod=0;ivec2 q=ivec2(0);
 if(p.x<base_size.x){valid=true;q=p;}
 else{
  int off=0;
  for(int k=1;k<=mip_count;k++){
   ivec2 dim=max(ivec2(1),ivec2(base_size.x>>k,base_size.y>>k));
   if(p.x-base_size.x<dim.x && p.y>=off && p.y<off+dim.y){valid=true;lod=k;q=ivec2(p.x-base_size.x,p.y-off);break;}
   off+=dim.y;
  }
 }
 if(!valid){COLOR=vec4(0.,0.,1.,1.);}
 else{
  ivec2 dim=max(ivec2(1),ivec2(base_size.x>>lod,base_size.y>>lod));
  ivec3 actual_size=textureSize(array_tex,lod);
  bool size_ok=all(equal(actual_size.xy,dim))&&actual_size.z==expected_layers;
  vec4 v=vec4(0.);bool eq=size_ok;
  if(size_ok){
   v=texelFetch(array_tex,ivec3(q,selected_layer),lod);
   if(compare_source){
    eq=all(equal(textureSize(original_tex,lod),dim));
    if(eq){eq=all(equal(v,texelFetch(original_tex,q,lod)));}
   }
  }
  if(plane==0){COLOR=vec4(v.rgb,1.);}
  else{COLOR=vec4(v.a,eq?1.:0.,size_ok?1.:0.,1.);}
 }
}
"""
 return sh
func flush(context:Node)->void:
 await context.get_tree().process_frame
 await RenderingServer.frame_post_draw
func read_layer(context:Node,array_rid:RID,source:Texture2D,layer:int,expected_layers:int,base:Vector2i,mips:int,calibration_image:Image=null)->Dictionary:
 if not array_rid.is_valid() or layer<0 or layer>=expected_layers or base.x!=base.y or mips<1:return {"ok":false,"reason":"invalid GPU atlas source contract"}
 var vp:=SubViewport.new();vp.size=Vector2i(base.x+base.x/2,base.y*2);vp.disable_3d=true;vp.transparent_bg=false;vp.use_hdr_2d=false;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;context.add_child(vp)
 var rect:=ColorRect.new();rect.size=Vector2(vp.size);vp.add_child(rect)
 var mat:=ShaderMaterial.new();mat.shader=probe_shader();rect.material=mat
 mat.set_shader_parameter("base_size",base);mat.set_shader_parameter("mip_count",mips);mat.set_shader_parameter("selected_layer",layer);mat.set_shader_parameter("expected_layers",expected_layers);mat.set_shader_parameter("compare_source",source!=null)
 if source:mat.set_shader_parameter("original_tex",source)
 # Same RenderingServer-owned array RID actually sampled by Terrain3D.
 RenderingServer.material_set_param(mat.get_rid(),"array_tex",array_rid)
 vp.render_target_update_mode=SubViewport.UPDATE_ONCE
 await flush(context)
 var im:=vp.get_texture().get_image()
 if not im or im.get_size()!=vp.size:vp.queue_free();return {"ok":false,"reason":"actual GPU atlas capture unavailable"}
 im.convert(Image.FORMAT_RGBA8)
 var rows:Array=[];var total:int=0;var bad:int=0;var offset:int=0;var calibration_errors:int=0
 for lod in range(mips+1):
  var dim:=Vector2i(maxi(1,base.x>>lod),maxi(1,base.y>>lod))
  var at:=Vector2i.ZERO if lod==0 else Vector2i(base.x,offset)
  if lod>0:offset+=dim.y
  var rgb:=im.get_region(Rect2i(at,dim))
  var aux:=im.get_region(Rect2i(at+Vector2i(0,base.y),dim))
  var rb:=rgb.get_data();var ab:=aux.get_data()
  var n:int=dim.x*dim.y
  if rb.size()!=n*4 or ab.size()!=n*4:vp.queue_free();return {"ok":false,"reason":"GPU mip dimensions/byte count differ"}
  var j:int=0
  var expected:PackedByteArray=PackedByteArray()
  if calibration_image:
   var raw:=calibration_image.get_data()
   var off:int=calibration_image.get_mipmap_offset(lod) if lod>0 else 0
   expected=raw.slice(off,off+n*4)
  while j<ab.size():
   if ab[j+1]!=255 or ab[j+2]!=255 or ab[j+3]!=255 or rb[j+3]!=255:bad+=1
   if calibration_image and (rb[j]!=expected[j] or rb[j+1]!=expected[j+1] or rb[j+2]!=expected[j+2] or ab[j]!=expected[j+3]):calibration_errors+=1
   j+=4
  total+=n
  rows.append({"mip":lod,"size":[dim.x,dim.y],"texels":n,"gpu_rgb_opaque_sha256":sha(rb),"gpu_alpha_and_validity_opaque_sha256":sha(ab)})
 # The unused bottom-right corner is deliberately blue, never a valid witness.
 var sentinel:Color=im.get_pixel(vp.size.x-1,base.y-1)
 var invalid_ok:bool=sentinel==Color(0,0,1,1)
 vp.queue_free();await flush(context)
 return {"ok":bad==0 and calibration_errors==0 and invalid_ok,"layer":layer,"expected_layers":expected_layers,"actual_gpu_texels":total,"bad_or_mismatched_texels":bad,"calibration_errors":calibration_errors,"unused_sentinel_valid":invalid_ok,"mips":rows}
func calibrate(context:Node)->Dictionary:
 # Each channel spans all 256 raw byte values; every generated source mip is
 # independently checked against raw encoded GPU RGB and alpha values.
 var bytes:=PackedByteArray();bytes.resize(256*256*4)
 for y in range(256):
  for x in range(256):
   var k:int=(y*256+x)*4
   bytes[k]=x;bytes[k+1]=y;bytes[k+2]=(x+y)&255;bytes[k+3]=x^y
 var im:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,bytes)
 if im.generate_mipmaps()!=OK:return {"ok":false,"reason":"calibration mip generation"}
 var source:=ImageTexture.create_from_image(im)
 var arr:=Texture2DArray.new()
 var images:Array[Image]=[im]
 if arr.create_from_images(images)!=OK:return {"ok":false,"reason":"calibration GPU array allocation"}
 var result:=await read_layer(context,arr.get_rid(),source,0,1,Vector2i(256,256),im.get_mipmap_count(),im)
 return result
# Explicit RD native byte transfer. Do not use GL texture_2d_layer_get: it regenerates mips.
var rd_transfer:Dictionary={}
var rd_request:int=0
func deliver_rd(ticket:int,result:Dictionary)->void:
 if ticket==rd_request:rd_transfer=result
func rd_bytes(rid:RID,layer:int,dims:Vector2i,layers:int,mips:int,expected_format:int)->PackedByteArray:
 var rd:=RenderingServer.get_rendering_device()
 var tex:=RenderingServer.texture_get_rd_texture(rid,false)
 if rd==null or not tex.is_valid():return PackedByteArray()
 rd_request+=1;var ticket:int=rd_request;rd_transfer={}
 RenderingServer.call_on_render_thread(func():
  var fmt:=rd.texture_get_format(tex)
  if not fmt or fmt.width!=dims.x or fmt.height!=dims.y or fmt.array_layers!=layers or fmt.mipmaps!=mips or fmt.format!=expected_format:
   call_deferred("deliver_rd",ticket,{"ok":false})
   return
  var bytes:=rd.texture_get_data(tex,layer)
  call_deferred("deliver_rd",ticket,{"ok":not bytes.is_empty(),"bytes":bytes})
 )
 var deadline:=Time.get_ticks_msec()+30000
 while rd_transfer.is_empty() and Time.get_ticks_msec()<deadline:await get_tree().process_frame
 if not rd_transfer.get("ok",false):return PackedByteArray()
 return rd_transfer.bytes
func data_and_texture_readback()->Dictionary:
 var t:Variant=a.terrain
 var gl:bool=RenderingServer.get_current_rendering_method()=="gl_compatibility"
 var asset_rows:Dictionary={}
 var names:Array=["grass","earth","road"]
 var mm:Variant=t.material
 var binding_rid:RID=mm.get_material_rid()
 for kind in ["albedo","normal"]:
  var rid:RID=t.assets.get_albedo_array_rid() if kind=="albedo" else t.assets.get_normal_array_rid()
  if not rid.is_valid() or RenderingServer.material_get_param(binding_rid,"_texture_array_"+kind)!=rid:return {}
  for i in range(3):
   var stem:String=names[i]+("-albedo-height.png.bin" if kind=="albedo" else "-normal-roughness.png.bin")
   var expected:=Image.new()
   if expected.load_png_from_buffer(FileAccess.get_file_as_bytes(ROOT+stem))!=OK:return {}
   expected.convert(Image.FORMAT_RGBA8)
   if expected.generate_mipmaps()!=OK:return {}
   var asset:Resource=t.assets.get_texture_asset(i)
   if not asset or asset.get("id")!=i or str(asset.get("name"))!=names[i]:return {}
   var source:Texture2D=asset.get(kind+"_texture") as Texture2D
   if not source or not source.get_rid().is_valid():return {}
   var exp:Dictionary=image_row(expected)
   if image_row(source.get_image())!=exp:return {}
   var evidence:Dictionary={}
   if gl:
    # Full actual opaque RGB/alpha proof, calibrated RGBA byte-for-byte.
    var gpu:=await read_layer(self,rid,source,i,3,Vector2i(2048,2048),11,expected)
    if not gpu.ok:
     write_json("texture-mismatch.json",{"role":stem,"expected":exp,"gpu":gpu})
     return {}
    evidence={"method":"actual_gl_texelFetch_full_mips_calibrated","gpu":gpu}
   else:
    var actual:=await rd_bytes(rid,i,Vector2i(2048,2048),3,12,RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM)
    if actual!=expected.get_data():
     write_json("texture-mismatch.json",{"role":stem,"expected":exp,"actual_rd_sha":sha(actual),"actual_rd_bytes":actual.size()})
     return {}
    evidence={"method":"actual_rd_texture_get_data","gpu_sha":sha(actual),"gpu_bytes":actual.size()}
   asset_rows[stem]={"source":exp,"gpu_evidence":evidence}
   print("A151_MOBILE_NATIVE_ARRAY_MIPS_EXACT ",kind," ",i," ",evidence.method)
 var region_rows:Dictionary={}
 var locs:Variant=t.data.get_region_locations()
 if locs.size()!=4:return {}
 for kind in ["height","control","color"]:
  var rid:RID=t.data.get_height_maps_rid() if kind=="height" else (t.data.get_control_maps_rid() if kind=="control" else t.data.get_color_maps_rid())
  if not rid.is_valid() or RenderingServer.material_get_param(binding_rid,"_"+kind+"_maps")!=rid:return {}
  var slot:int=["height","control","color"].find(kind)
  for i in range(4):
   var loc:Vector2i=locs[i]
   if loc.x not in [-2,-1] or loc.y not in [-2,-1]:return {}
   var expected:=raw_tile(kind+".rf.bin" if kind!="color" else "color-dry.rgba.bin",(loc+Vector2i(2,2))*128)
   var region:Variant=t.data.get_region(loc)
   if region==null:return {}
   var im:Image=region.get_maps()[slot]
   if not im or im.is_empty() or im.get_size()!=Vector2i(128,128):return {}
   var row:=image_row(im)
   var fmt:int=Image.FORMAT_RGBA8 if kind=="color" else Image.FORMAT_RF
   if im.get_format()!=fmt or im.get_data().slice(0,128*128*4)!=expected:
    write_json("region-source-mismatch.json",{"kind":kind,"location":str(loc),"expected_base_sha":sha(expected),"actual":row})
    return {}
   var evidence:Dictionary={"method":"gl_region_source_image_only_not_gpu_readback"}
   if not gl:
    var rdfmt:int=RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM if kind=="color" else RenderingDevice.DATA_FORMAT_R32_SFLOAT
    var raw:=await rd_bytes(rid,i,Vector2i(128,128),4,im.get_mipmap_count()+1,rdfmt)
    if raw.is_empty() or raw!=im.get_data() or raw.slice(0,128*128*4)!=expected:
     write_json("region-rd-mismatch.json",{"kind":kind,"location":str(loc),"expected_base_sha":sha(expected),"actual_rd_bytes":raw.size(),"actual_rd_sha":sha(raw),"region_image":row})
     return {}
    evidence={"method":"actual_rd_texture_get_data","gpu_sha":sha(raw),"gpu_bytes":raw.size()}
   region_rows[kind+":"+str(loc)]={"base_sha":sha(expected),"source":row,"gpu_evidence":evidence}
 return {"assets":asset_rows,"regions":region_rows,"locations":str(locs),"collision_mode":t.collision_mode,"layers":t.render_layers,"uv_scales":[.7142857,1./2.3,.5],"normal_depths":[.9,.9,.9],"six_material_gpu_mips_exact":true,"region_source_base_bytes_exact":true,"region_gpu_bytes_exact":not gl,"gl_region_source_only":gl}
func owner_state()->Dictionary:
 return {"tile_mesh":tile.mesh.get_instance_id(),"tile_transform":str(tile.global_transform),"tile_visible":tile.visible,"protected_mesh":a57.mesh.get_instance_id(),"protected_transform":str(a57.global_transform),"protected_visible":a57.visible,"camera":str(cam.global_transform),"probe":str(probe.global_transform),"probe_size":str(probe.size),"probe_update":probe.update_mode,"regions":a.terrain.data.get_regions_active().size(),"collisions":a.terrain.collision_mode,"layers":a.terrain.render_layers}
func frames()->void:
 for i in range(6):await RenderingServer.frame_post_draw
func snap(tag:String)->bool:
 await frames()
 if owner_state()!=before:return reject("owner state drift "+tag)
 var im:=get_viewport().get_texture().get_image()
 if not im or im.is_empty() or im.get_size()!=Vector2i(1280,700):return reject("native readback size "+tag)
 if im.save_png(out.path_join(tag+".png"))!=OK:return reject("PNG "+tag)
 images[tag]=sha(im.get_data());return true
func _ready()->void:
 out=OS.get_environment("ELY_A151_MOBILE_TINY_OUT")
 var requested:=OS.get_environment("ELY_A151_MOBILE_TINY_RENDERER")
 var method:=RenderingServer.get_current_rendering_method()
 var driver:=RenderingServer.get_current_rendering_driver_name()
 if out.is_empty() or "--a151-mobile-tiny-source" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless" or requested not in ["mobile","gl_compatibility"] or method!=requested:
  reject("explicit native renderer/output required, fallback forbidden");return
 if method=="mobile" and (driver!="vulkan" or RenderingServer.get_rendering_device()==null):
  reject("actual Mobile Vulkan RenderingDevice unavailable");return
 if method=="gl_compatibility" and RenderingServer.get_rendering_device()!=null:
  reject("GL control renderer unexpected RenderingDevice");return
 if Engine.get_version_info().get("hash","")!="6b1d9928daae3867beddb1110a99468b4b09cf34" or not ClassDB.class_exists("Terrain3D"):reject("pinned engine/extension");return
 if DirAccess.make_dir_recursive_absolute(out)!=OK:reject("output directory");return
 if FileAccess.get_sha256(ROOT+"accepted-binding.json")!=BIND or FileAccess.get_sha256(ROOT+"prior-day-source.json")!=REF:reject("accepted source receipt");return
 var binding:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"accepted-binding.json"))
 if binding.outputs.size()!=9:reject("nine exact payloads");return
 for rel in binding.outputs:
  if FileAccess.get_sha256(ROOT+str(rel).get_file()+".bin")!=binding.outputs[rel]:reject("raw SHA "+str(rel));return
 var h:=History.new()
 if not h.initialize():reject("history bank");return
 var dry:Dictionary=h.sample(1811244600.,149217)
 var wet:Dictionary=h.sample(1809183600.,149217)
 if dry.source_index!=29771 or wet.source_index!=29199 or dry.wetness!=0. or absf(float(wet.rain_mm_per_hr)-1.5)>.000001 or absf(float(wet.wetness)-.393469340287367)>.000001:reject("actual ERA5 sample parity");return
 # Match original tiny fixture; fixed specimen lighting isolates material rather than staging real estate weather.
 var env:=WorldEnvironment.new();add_child(env);env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.23,.36,.57);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.37
 var sun:=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-65.,-30.,0.);sun.light_energy=1.2;sun.shadow_enabled=true
 cam=Camera3D.new();add_child(cam);cam.position=Vector3(-90.5,1.8,-102.8);cam.look_at(Vector3(-90.5,.04,-91.));cam.current=true
 probe=ReflectionProbe.new();probe.size=Vector3(6.,3.5,15.);probe.position=Vector3(-90.5,1.,-96.);probe.update_mode=ReflectionProbe.UPDATE_ALWAYS;add_child(probe)
 tile=MeshInstance3D.new();var pm:=PlaneMesh.new();pm.size=Vector2(38.,50.);tile.mesh=pm;tile.position=Vector3(-73.,.04,-84.);add_child(tile)
 a57=MeshInstance3D.new();var bx:=BoxMesh.new();bx.size=Vector3(31.,.0765726715326309-.040999997407198,31.5);a57.mesh=bx;a57.position=Vector3(-72.5,(.040999997407198+.0765726715326309)*.5,-91.25);add_child(a57)
 a=A.new();add_child(a)
 var grid:Dictionary=await a.install(cam,tile,binding,Rect2(-92.,-109.,38.,50.),Rect2(-88.,-107.,31.,31.5),a57)
 if not grid.ok or not a.commit_visible():reject("exact grid "+str(grid));return
 before=owner_state()
 await frames()
 var calibration:Dictionary={"method":"rd_exact_native_bytes_no_pixel_packing"}
 if method=="gl_compatibility":
  calibration=await calibrate(self)
  if not calibration.ok:reject("GL opaque RGBA/mip calibration");return
 var data_before:=await data_and_texture_readback()
 if data_before.is_empty():reject("actual GPU array bytes/mips or region source parity");return
 if not await snap("original-dry"):return
 var shader:Dictionary=a.prepare_live_wetness()
 if not shader.ok or shader.generated_sha256!=GEN or shader.wet_shader_sha256!=WET:reject("exact shader code "+str(shader));return
 if a.wet_shader.code.count("NORMAL_MAP = normal_map;")!=1 or a.wet_shader.code.count("NORMAL_MAP_DEPTH = mat.normal_map_depth;")!=1:reject("normal output parity");return
 if not await snap("override-zero-dry"):return
 var m:Variant=a.terrain.material
 m.set_shader_param("a151_live_wetness",float(wet.wetness))
 if not is_equal_approx(float(m.get_shader_param("a151_live_wetness")),float(wet.wetness)):reject("historical visual wetness readback");return
 if not await snap("historical-wet"):return
 m.set_shader_param("a151_live_wetness",0.)
 if m.get_shader_param("a151_live_wetness")!=0.:reject("dry restore scalar");return
 if not await snap("restored-dry"):return
 # Diagnostic owner mask: exact vertex/holes remain; material output only changed, immediately restored.
 var code:String=a.wet_shader.code
 var render_line:String="render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx, skip_vertex_transform;"
 var albedo_line:String="ALBEDO = mat.albedo_height.rgb * color_map.rgb * mix(1.0,.72,a151_live_wetness);"
 if code.count(render_line)!=1 or code.count(albedo_line)!=1:reject("owner mask exact anchor");return
 var mask:=Shader.new();mask.code=code.replace(render_line,render_line.replace("skip_vertex_transform;","skip_vertex_transform, unshaded;")).replace(albedo_line,"ALBEDO = vec3(1.0,0.0,1.0);")
 m.set_shader_override(mask);m.set_shader_param("blend_sharpness",.12);m.set_shader_param("a151_live_wetness",0.)
 if not await snap("owner-mask"):return
 m.set_shader_override(a.wet_shader);m.set_shader_param("blend_sharpness",.12);m.set_shader_param("a151_live_wetness",0.)
 if m.get_shader_override()!=a.wet_shader or not is_equal_approx(float(m.get_shader_param("blend_sharpness")),.12) or m.get_shader_param("a151_live_wetness")!=0.:reject("mask restoration");return
 if not await snap("post-mask-restored-dry"):return
 var data_after:=await data_and_texture_readback()
 if data_before!=data_after or owner_state()!=before:reject("texture/geometry restore");return
 if not write_json("proof.json",{"actual_native":true,"fixture_not_world":true,"no_android_claim":true,"renderer":method,"driver":driver,"adapter":RenderingServer.get_video_adapter_name(),"shader":shader,"grid":grid,"gpu_data":data_before,"gl_calibration":calibration,"exact_data_and_owner_restored":true,"owner":before,"captures":images,"dry":dry,"wet":wet,"synthetic_protected_geometry":true,"fixed_specimen_lighting":true,"no_extra_probe":true,"no_source_appearance_edits":true,"gpu_texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),"video_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)}):reject("proof write");return
 print("A151_MOBILE_TINY_NATIVE_CAPTURED ",method," ",driver);get_tree().quit(0)

