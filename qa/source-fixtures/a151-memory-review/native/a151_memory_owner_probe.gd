extends RefCounted
## Review-only lossless Terrain3D authoring ownership test. Never rebuild arrays.
const RAW="res://assets/terrain-a151/"
const BIND_SHA="de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d"
const EXPECTED_BYTES:int=134217720
const MIN_RELEASE_BYTES:int=125829120 # 120 MiB actual texture memory
var last_capture:Dictionary={}
func sha(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func mip_receipt(im:Image)->Array:
 var data:=im.get_data();var rows:Array=[]
 for k in range(im.get_mipmap_count()+1):
  var dim:=Vector2i(maxi(1,im.get_width()>>k),maxi(1,im.get_height()>>k))
  var off:int=im.get_mipmap_offset(k) if k>0 else 0
  var n:int=dim.x*dim.y*4
  rows.append({"mip":k,"size":[dim.x,dim.y],"bytes":n,"sha256":sha(data.slice(off,off+n))})
 return rows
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
func memory()->Dictionary:
 return {"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),"video_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),"static_bytes":OS.get_static_memory_usage()}
func ridge(rid:RID)->Dictionary:
 return {"rid":rid.get_id(),"native_gl_handle":RenderingServer.texture_get_native_handle(rid,false) if rid.is_valid() else 0}
func fixed_bank_state(terrain:Variant)->Dictionary:
 var a:Variant=terrain.assets;var m:Variant=terrain.material;var data:Variant=terrain.data
 var ar:RID=a.get_albedo_array_rid();var nr:RID=a.get_normal_array_rid();var hr:RID=data.get_height_maps_rid();var cr:RID=data.get_control_maps_rid();var cor:RID=data.get_color_maps_rid()
 var mr:RID=m.get_material_rid();var sr:RID=m.get_shader_rid()
 if not ar.is_valid() or not nr.is_valid() or ar==nr or not hr.is_valid() or not cr.is_valid() or not cor.is_valid() or not mr.is_valid() or not sr.is_valid():return {"ok":false,"reason":"native array/material RID invalid"}
 var tables:Dictionary={}
 var binds:Dictionary={"_texture_array_albedo":ar,"_texture_array_normal":nr,"_height_maps":hr,"_control_maps":cr,"_color_maps":cor}
 for uniform in binds:
  if RenderingServer.material_get_param(mr,uniform)!=binds[uniform]:return {"ok":false,"reason":"native material array owner binding differs "+uniform}
 for pair in [["get_texture_colors","_texture_color_array"],["get_texture_normal_depths","_texture_normal_depth_array"],["get_texture_ao_strengths","_texture_ao_strength_array"],["get_texture_ao_light_affects","_texture_ao_affect_array"],["get_texture_roughness_mods","_texture_roughness_mod_array"],["get_texture_uv_scales","_texture_uv_scale_array"],["get_texture_detiles","_texture_detile_array"],["get_texture_displacements","_texture_displacement_array"]]:
  var value:Variant=a.call(pair[0]);var bound:Variant=RenderingServer.material_get_param(mr,pair[1])
  if value==null or value.size()!=3 or bound==null or bound!=value:return {"ok":false,"reason":"native material scalar table mismatch "+pair[1]}
  tables[pair[1]]=value
 var region_rows:Array=[]
 for region in data.get_regions_active():
  var maps:Array=[]
  for im in region.get_maps():
   if not im is Image or im.is_empty():return {"ok":false,"reason":"region data unavailable"}
   maps.append({"size":str(im.get_size()),"format":im.get_format(),"mips":im.get_mipmap_count(),"sha256":sha(im.get_data()),"bytes":im.get_data_size()})
  region_rows.append({"location":str(region.get_location()),"region_size":region.get_region_size(),"spacing":region.get_vertex_spacing(),"maps":maps})
 var override:Shader=m.get_shader_override()
 if region_rows.size()!=4 or not override or not m.is_shader_override_enabled() or terrain.collision_mode!=0:return {"ok":false,"reason":"native terrain region/shader/collision contract"}
 var rids:Dictionary={"albedo":ridge(ar),"normal":ridge(nr),"height":ridge(hr),"control":ridge(cr),"color":ridge(cor)}
 for entry in rids.values():
  if entry.native_gl_handle==0:return {"ok":false,"reason":"native GL array handle unavailable"}
 return {"ok":true,"terrain_node_id":terrain.get_instance_id(),"asset_resource_id":a.get_instance_id(),"material_resource_id":m.get_instance_id(),"arrays":rids,"material_rid":mr.get_id(),"shader_rid":sr.get_id(),"shader_override_sha256":override.code.sha256_text(),"scalar_tables":tables,"regions":region_rows,"blend_sharpness":m.get_shader_param("blend_sharpness"),"macro_variation_enabled":m.macro_variation_enabled,"collision_mode":terrain.collision_mode,"render_layers":terrain.render_layers,"source_material_owner_bindings_exact":true}
func authoring_before(context:Node,terrain:Variant)->Dictionary:
 if FileAccess.get_sha256(RAW+"accepted-binding.json")!=BIND_SHA:return {"ok":false,"reason":"exact accepted R5 binding changed"}
 var b:Variant=JSON.parse_string(FileAccess.get_file_as_string(RAW+"accepted-binding.json"))
 if not b is Dictionary or terrain.assets.get_texture_count()!=3:return {"ok":false,"reason":"exact authoring texture asset count"}
 var names:=["grass","earth","road"]
 var rids:Dictionary={}
 var weak:Array=[]
 var rows:Array=[]
 for i in range(names.size()):
  var asset:Resource=terrain.assets.get_texture_asset(i)
  if not asset or asset.get("id")!=i or str(asset.get("name"))!=names[i]:return {"ok":false,"reason":"exact terrain authoring asset ID/name differs"}
  weak.append(weakref(asset))
  for kind in ["albedo","normal"]:
   var t:Texture2D=asset.get(kind+"_texture") as Texture2D
   if not t is ImageTexture or not t.get_rid().is_valid() or rids.has(t.get_rid().get_id()):return {"ok":false,"reason":"six unique authoring ImageTextures required"}
   weak.append(weakref(t));rids[t.get_rid().get_id()]=ridge(t.get_rid())
   var file:String=names[i]+("-albedo-height.png" if kind=="albedo" else "-normal-roughness.png")
   var path:=RAW+file+".bin"
   if FileAccess.get_sha256(path)!=b.outputs.get("a139-world-pilot/"+file,""):return {"ok":false,"reason":"exact accepted raw PNG differs "+file}
   var expected:=Image.new()
   if expected.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK or expected.get_size()!=Vector2i(2048,2048):return {"ok":false,"reason":"accepted source PNG invalid"}
   expected.convert(Image.FORMAT_RGBA8)
   if expected.generate_mipmaps()!=OK:return {"ok":false,"reason":"expected exact source mip generation failed"}
   var actual:=t.get_image()
   if not actual or actual.get_size()!=expected.get_size() or actual.get_format()!=Image.FORMAT_RGBA8 or actual.get_mipmap_count()!=11:return {"ok":false,"reason":"actual authoring image/mip format mismatch "+file}
   var wanted:=mip_receipt(expected);var actual_rows:=mip_receipt(actual)
   if wanted!=actual_rows:return {"ok":false,"reason":"actual authoring source GPU mip bytes mismatch "+file}
   var array_rid:RID=terrain.assets.get_albedo_array_rid() if kind=="albedo" else terrain.assets.get_normal_array_rid()
   var gpu:=await read_layer(context,array_rid,t,i,3,Vector2i(2048,2048),11)
   if not gpu.ok:return {"ok":false,"reason":"actual GPU exact source texture/array RGBA texels mismatch "+file,"gpu":gpu}
   rows.append({"id":i,"kind":kind,"name":names[i],"source_png_sha256":FileAccess.get_sha256(path),"image_bytes":actual.get_data_size(),"source_mips":actual_rows,"source_sha256":sha(actual.get_data()),"gpu":gpu})
   print("A151_MEMORY_GPU_LAYER_PRE_RELEASE ",i," ",kind," ",gpu.actual_gpu_texels)
 return {"ok":rows.size()==6 and weak.size()==9,"rows":rows,"weak":weak,"source_rids":rids}
func bank_after(context:Node,terrain:Variant,before:Array)->Dictionary:
 var rows:Array=[]
 for row in before:
  var rid:RID=terrain.assets.get_albedo_array_rid() if row.kind=="albedo" else terrain.assets.get_normal_array_rid()
  var gpu:=await read_layer(context,rid,null,int(row.id),3,Vector2i(2048,2048),11)
  if not gpu.ok or gpu!=row.gpu:return {"ok":false,"reason":"actual GPU array mip/alpha digest changed after authoring release","id":row.id,"kind":row.kind,"before":row.gpu,"after":gpu}
  rows.append({"id":row.id,"kind":row.kind,"gpu":gpu})
  print("A151_MEMORY_GPU_LAYER_POST_RELEASE_EXACT ",row.id," ",row.kind," ",gpu.actual_gpu_texels)
 return {"ok":rows.size()==6,"rows":rows}
func release(context:Node,adapter:Node,require_live_source_weather:bool)->Dictionary:
 if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="gl_compatibility" or OS.get_name() not in ["Linux","Windows"]:return {"ok":false,"reason":"actual graphical desktop only; physical mobile held"}
 var terrain:Variant=adapter.terrain
 if not is_instance_valid(terrain) or not terrain.assets.has_method("clear_textures"):return {"ok":false,"reason":"official Terrain3D ownership API unavailable"}
 var fixed:=fixed_bank_state(terrain)
 if not fixed.ok:return fixed
 var wet_before:Variant=terrain.material.get_shader_param("a151_live_wetness")
 var cal:=await calibrate(context)
 if not cal.ok:return {"ok":false,"reason":"actual GPU 256-value opaque RGBA calibration failed","calibration":cal}
 await flush(context)
 var pre:=await authoring_before(context,terrain)
 if not pre.ok:return pre
 if fixed_bank_state(terrain)!=fixed:return {"ok":false,"reason":"array/region/shader state changed before source release"}
 var sum_bytes:int=0
 for row in pre.rows:sum_bytes+=int(row.image_bytes)
 if sum_bytes!=EXPECTED_BYTES:return {"ok":false,"reason":"exact authoring six-bank byte count differs","actual":sum_bytes}
 await flush(context);var mem_before:=memory()
 # No source asset/texture refs survive authoring_before, except WeakRef.
 # This official API clears authoring refs ONLY. Never call update_texture_list.
 terrain.assets.clear_textures(false)
 await flush(context);await flush(context)
 var mem_after_clear:=memory()
 var live_refs:int=0
 for ref in pre.weak:
  if ref.get_ref()!=null:live_refs+=1
 if terrain.assets.get_texture_count()!=0 or live_refs!=0:return {"ok":false,"reason":"authoring GPU textures/assets not released","live_weak_refs":live_refs,"authoring_count":terrain.assets.get_texture_count(),"before":mem_before,"after":mem_after_clear}
 if fixed_bank_state(terrain)!=fixed:return {"ok":false,"reason":"native array/region/shader/scalar ownership changed after release"}
 var after:=await bank_after(context,terrain,pre.rows)
 if not after.ok:return after
 await flush(context);var mem_after:=memory()
 var final_state:=fixed_bank_state(terrain)
 var wet_after:Variant=terrain.material.get_shader_param("a151_live_wetness")
 var wet_ok:bool=wet_before==wet_after
 if require_live_source_weather:
  var original:ShaderMaterial=adapter.source_tile.get_active_material(0) as ShaderMaterial
  wet_ok=original!=null and wet_after is float and is_equal_approx(float(wet_after),float(original.get_shader_parameter("wetness")))
 var freed:int=mem_before.texture_bytes-mem_after_clear.texture_bytes
 var freed_final:int=mem_before.texture_bytes-mem_after.texture_bytes
 var ok:bool=final_state==fixed and wet_ok and freed>=MIN_RELEASE_BYTES and freed_final>=MIN_RELEASE_BYTES and terrain.assets.get_texture_count()==0
 return {"ok":ok,"released_six_authoring_textures_only":true,"authoring_count_before":3,"authoring_count_after":terrain.assets.get_texture_count(),"live_weak_refs":live_refs,"expected_release_texture_bytes":EXPECTED_BYTES,"released_texture_bytes_immediate":freed,"released_texture_bytes_final":freed_final,"before_memory":mem_before,"after_clear_memory":mem_after_clear,"after_verification_memory":mem_after,"native_gpu":RenderingServer.get_video_adapter_name(),"calibration":cal,"before_gpu_and_source_mips":pre.rows,"after_gpu_mips":after.rows,"source_2d_rids":pre.source_rids,"before_fixed_bank":fixed,"after_fixed_bank":final_state,"fixed_state_exact":final_state==fixed,"wetness_before":wet_before,"wetness_after":wet_after,"canonical_or_fixed_wetness_exact":wet_ok,"rgba8_resolution_unchanged":true,"compression":false,"new_material_bank":false,"no_update_texture_list_called":true}
