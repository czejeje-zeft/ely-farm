extends "res://terrain_sampler_a136.gd"
## A137 optional 12 custom-sampler tier. Uses R3 strict actual native all-mip
## array parity, plus exact RG8 red-only original displacement mip chain.
## No downsampling, no regeneration, no source material/pixel changes. Native
## cap report must be actual target; GL24 capability is not asserted by GL32 CI.
const LIMIT_GL24=12
const FAMILIES:Array=[
 ["grass_detail","earth_detail","sparse_detail","leafy_detail","moss_detail"],
 ["grass_ao","grass_rough","earth_rough","moss_rough"],
 ["grass_normal","earth_normal","sparse_normal","moss_normal"],
 ["shade_map","bed_mask","cultivated_mask","contact_map"],
 ["road_rough","road_ao"]]
const HEIGHTS:Array=["grass_height","earth_height"]
var caps:Dictionary={}
var height_cache:Dictionary={}
var height_evidence:Array=[]
var packed_shaders:Dictionary={}
func configure_caps(report:Dictionary)->Dictionary:
 caps.clear()
 if DisplayServer.get_name()=="headless":return {"ok":false,"reason":"native GPU required"}
 if RenderingServer.get_current_rendering_method()!="gl_compatibility":return {"ok":false,"reason":"this candidate is Compatibility only"}
 if not bool(report.get("actual_target_measurement",false)) or str(report.get("renderer",""))!="gl_compatibility" or str(report.get("gpu",""))!=RenderingServer.get_video_adapter_name():return {"ok":false,"reason":"actual target cap report missing or mismatched"}
 if int(report.get("fragment_texture_units",0))<24 or int(report.get("vertex_texture_units",0))<16 or int(report.get("combined_texture_units",0))<48:return {"ok":false,"reason":"insufficient measured GL sampler units"}
 # Exact R3 atlas proof doubles source width, road maps 2048x2048.
 if int(report.get("max_texture_size",0))<4096 or int(report.get("max_array_layers",0))<5:return {"ok":false,"reason":"native proof viewport/array capability insufficient"}
 caps=report.duplicate(true);return {"ok":true,"max_material_samplers":int(caps.fragment_texture_units)-12,"requested_material_samplers":12,"native_gpu_proof_still_required":true}
func bpp(fmt:int)->int:
 match fmt:
  Image.FORMAT_L8,Image.FORMAT_R8:return 1
  Image.FORMAT_LA8,Image.FORMAT_RG8:return 2
  Image.FORMAT_RGB8:return 3
  Image.FORMAT_RGBA8:return 4
 return 0
func plan(m:ShaderMaterial)->Dictionary:
 var rows:=decl(m.shader);var q:=params(m);var by_name:Dictionary={}
 if m.shader.code.sha256_text()!=SOURCE_SHA or rows.size()!=27:return {"ok":false,"reason":"exact source mismatch"}
 for d in rows:
  var t:=q.get(d.name) as Texture2D;if not t:return {"ok":false,"reason":"missing actual source texture "+d.name}
  var r:=info(t);if r.is_empty():return {"ok":false,"reason":"actual source image unavailable "+d.name}
  by_name[d.name]={"decl":d.decl,"name":d.name,"qualifiers":d.qualifiers,"info":r}
 var groups:Array=[];var total:=rows.size()
 for family in FAMILIES:
  var g:Array=[];var first:Dictionary=by_name[family[0]]
  for n in family:
   var r:Dictionary=by_name[n]
   if r.qualifiers!=first.qualifiers or r.info.size!=first.info.size or r.info.format!=first.info.format or r.info.mips!=first.info.mips:return {"ok":false,"reason":"actual target array family incompatible: "+n,"family":family}
   g.append(r)
  groups.append(g);total-=g.size()-1
 var h0:Dictionary=by_name[HEIGHTS[0]];var h1:Dictionary=by_name[HEIGHTS[1]]
 if h0.qualifiers!=h1.qualifiers or h0.info.size!=h1.info.size or h0.info.mips!=h1.info.mips or bpp(h0.info.format)==0 or bpp(h1.info.format)==0:return {"ok":false,"reason":"actual height maps incompatible; no resample/recompress"}
 # Texture reads use .r exclusively in exact SHA source (6 per source).
 total-=1
 if total!=LIMIT_GL24:return {"ok":false,"reason":"expected exact 12 sampler count","count":total}
 return {"ok":true,"groups":groups,"count":total,"height_rows":[h0,h1]}
func pack_height(a:Dictionary,b:Dictionary)->Dictionary:
 var rows:=[a,b];var first:Dictionary=a.info;var other:Dictionary=b.info
 var key:="%s:%s|%s:%s"%[first.id,first.sha256,other.id,other.sha256];if height_cache.has(key):return height_cache[key]
 var x:Image=first.source_image;var y:Image=other.source_image;var xd:=x.get_data();var yd:=y.get_data();var stride_x:=bpp(x.get_format());var stride_y:=bpp(y.get_format());var dim:=x.get_size();var levels:=x.get_mipmap_count()+1
 if x.is_compressed() or y.is_compressed() or stride_x<1 or stride_y<1 or y.get_size()!=dim or y.get_mipmap_count()+1!=levels:return {"ok":false,"reason":"height exact raw mip chain required"}
 var count:=0
 for k in range(levels):count+=maxi(1,dim.x>>k)*maxi(1,dim.y>>k)
 var out:=PackedByteArray();out.resize(count*2);var offset:=0;var proof:Array=[]
 for k in range(levels):
  var w:=maxi(1,dim.x>>k);var h:=maxi(1,dim.y>>k);var n:=w*h;var ox:=x.get_mipmap_offset(k);var oy:=y.get_mipmap_offset(k)
  if ox+n*stride_x>xd.size() or oy+n*stride_y>yd.size():return {"ok":false,"reason":"original mip bounds invalid"}
  var rx:=PackedByteArray();var ry:=PackedByteArray();rx.resize(n);ry.resize(n)
  for i in range(n):
   var gx:int=xd[ox+i*stride_x];var ey:int=yd[oy+i*stride_y];out[(offset+i)*2]=gx;out[(offset+i)*2+1]=ey;rx[i]=gx;ry[i]=ey
  proof.append({"mip":k,"size":str(Vector2i(w,h)),"texels":n,"grass_source_red_sha":digest(rx),"earth_source_red_sha":digest(ry),"packed_interleaved_sha":digest(out.slice(offset*2,(offset+n)*2))});offset+=n
 assert(offset==count)
 var packed:=Image.create_from_data(dim.x,dim.y,levels>1,Image.FORMAT_RG8,out)
 if not packed or packed.get_data()!=out or packed.get_mipmap_count()+1!=levels or packed.get_format()!=Image.FORMAT_RG8:return {"ok":false,"reason":"packed height mip bytes differ"}
 var tex:=ImageTexture.create_from_image(packed)
 var e:Array=[];for r in rows:
  e.append({"name":r.name,"path":r.info.path,"source_original_sha256":r.info.sha256,"source_format":r.info.format,"source_mips":r.info.mips,"source_size":str(r.info.size)})
 var result:Dictionary={"ok":true,"texture":tex,"source_textures":[first.source_texture,other.source_texture],"source_evidence":e,"qualifiers":a.qualifiers,"mips":levels-1,"size":dim,"packed_bytes":out.size(),"packed_sha256":digest(out),"per_mip_source_red_sha":proof}
 height_cache[key]=result;return result
func generate(m:ShaderMaterial,groups:Array)->Dictionary:
 var generated:=super.generate(m,groups);if not generated.ok:return generated
 if generated.count!=13:return {"ok":false,"reason":"exact intermediate 13 sampler count differs","count":generated.count}
 var p:=plan(m);if not p.ok:return p
 var a:=pack_height(p.height_rows[0],p.height_rows[1]);if not a.ok:return a
 var code:String=generated.shader.code;var defs:String="uniform sampler2D a137_height_rg:"+p.height_rows[0].qualifiers+";\n";var helpers:=""
 for j in range(2):
  var row:Dictionary=p.height_rows[j];var n:String=row.name;var h:="a137_sample_"+n
  if not code.contains(row.decl):return {"ok":false,"reason":"original height declaration missing"}
  code=code.replace(row.decl,"")
  var re:=RegEx.new();assert(re.compile("\\btextureLod\\s*\\(\\s*"+n+"\\s*,\\s*")==OK)
  if re.search_all(code).size()!=6:return {"ok":false,"reason":"exact red-only height read count differs: "+n}
  code=re.sub(code,h+"(",true)
  var symbol:=RegEx.new();assert(symbol.compile("\\b"+n+"\\b")==OK);if symbol.search(code)!=null:return {"ok":false,"reason":"unknown original height operation"}
  helpers+="vec4 %s(vec2 uv,float lod){float v=textureLod(a137_height_rg,uv,lod).%s;return vec4(v,0.,0.,1.);}\n"%[h,"r" if j==0 else "g"]
 var pos:=code.find("float lawn_weight125(");if pos<0:return {"ok":false,"reason":"source insertion anchor missing"}
 code=code.insert(pos,defs+helpers+"\n");var hash:=code.sha256_text();var sh:Shader
 if packed_shaders.has(hash):sh=packed_shaders[hash]
 else:sh=Shader.new();sh.code=code;packed_shaders[hash]=sh
 var count:=RegEx.new();assert(count.compile("(?m)^uniform\\s+sampler2D(?:Array)?\\s+")==OK)
 if count.search_all(code).size()!=12 or sh.get_shader_uniform_list().is_empty():return {"ok":false,"reason":"GL24 shader parse or exact12 mismatch"}
 var result:Dictionary=generated.duplicate();result.shader=sh;result.values=generated.values.duplicate();result.values["a137_height_rg"]=a.texture;result.count=12;result.sha256=hash;result.groups=generated.groups.duplicate();result.groups.append({"channel_pack":"RG8 exact .r original maps, no regenerated mipmaps","sources":a.source_evidence,"packed_sha256":a.packed_sha256,"packed_bytes":a.packed_bytes,"per_mip":a.per_mip_source_red_sha});return result
func prepare(mats:Array)->Dictionary:
 if caps.is_empty():return {"ok":false,"reason":"actual target-cap measurement required; no fallback"}
 var p:=super.prepare(mats);p["actual_caps_receipt"]=caps.duplicate(true);return p
func height_gpu_shader(qualifiers:String)->Shader:
 # Reuse exact R3 marker and mip atlas; compare original red component with
 # exact packed RG8 red/green channel only. Other source channels are unused.
 var s:=super.gpu_shader(qualifiers);var code:=s.code.replace("sampler2DArray array_tex","sampler2D array_tex").replace("textureSize(array_tex,lod).xy","textureSize(array_tex,lod)").replace("mismatch=any(notEqual(texelFetch(original_tex,q,lod),texelFetch(array_tex,ivec3(q,selected_layer),lod)))","mismatch=texelFetch(original_tex,q,lod).r!=(selected_layer==0?texelFetch(array_tex,q,lod).r:texelFetch(array_tex,q,lod).g)")
 var sh:=Shader.new();sh.code=code;return sh
func prove_gpu(context:Node)->Dictionary:
 if caps.is_empty():return {"ok":false,"reason":"actual target cap receipt missing"}
 var array_proof:=await super.prove_gpu(context);gpu_verified=false
 if not array_proof.ok:return array_proof
 height_evidence.clear()
 for group in height_cache.values():
  var size:Vector2i=group.size;var mips:int=group.mips
  var vp:=SubViewport.new();vp.size=Vector2i(size.x*2,size.y);vp.disable_3d=true;vp.transparent_bg=false;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;context.add_child(vp)
  var rect:=ColorRect.new();rect.size=Vector2(vp.size);vp.add_child(rect)
  var mat:=ShaderMaterial.new();mat.shader=height_gpu_shader(group.qualifiers);rect.material=mat;mat.set_shader_parameter("array_tex",group.texture);mat.set_shader_parameter("base_size",size);mat.set_shader_parameter("mip_count",mips)
  # Strict exact full marker image + each original mip. No hidden epsilon.
  var expected:=Image.create(vp.size.x,vp.size.y,false,Image.FORMAT_RGBA8);expected.fill(Color(0.,0.,1.,1.));var regions:Array[Rect2i]=[];var off:=0
  for k in range(mips+1):
   var dim:=Vector2i(maxi(1,size.x>>k),maxi(1,size.y>>k));var region:=Rect2i(Vector2i.ZERO if k==0 else Vector2i(size.x,off),dim);if k>0:off+=dim.y
   expected.fill_rect(region,Color(0.,1.,0.,1.));regions.append(region)
  var expected_sha:=digest(expected.get_data())
  for j in range(2):
   mat.set_shader_parameter("original_tex",group.source_textures[j]);mat.set_shader_parameter("selected_layer",j);vp.render_target_update_mode=SubViewport.UPDATE_ONCE
   await context.get_tree().process_frame;await RenderingServer.frame_post_draw
   var im:=vp.get_texture().get_image();if not im or im.get_size()!=vp.size:vp.queue_free();return {"ok":false,"reason":"height native GPU atlas unavailable"}
   im.convert(Image.FORMAT_RGBA8);var sha:=digest(im.get_data());var per_mip:Array=[];var all_equal:=sha==expected_sha
   for k in range(regions.size()):
    var es:=digest(expected.get_region(regions[k]).get_data());var asha:=digest(im.get_region(regions[k]).get_data());all_equal=all_equal and es==asha;per_mip.append({"mip":k,"actual_marker_sha":asha,"expected_marker_sha":es,"exact":es==asha})
   height_evidence.append({"source":group.source_evidence[j],"packed_channel":"r" if j==0 else "g","actual_atlas_sha":sha,"expected_atlas_sha":expected_sha,"all_mips_exact":all_equal,"per_mip":per_mip})
   if not all_equal:vp.queue_free();return {"ok":false,"reason":"native all-mip displacement red channel mismatch","height_evidence":height_evidence,"array_proof":array_proof}
  vp.queue_free();await context.get_tree().process_frame
 gpu_verified=true;return {"ok":true,"native_target_caps":caps,"array_proof":array_proof,"height_red_all_mips_gpu_exact":true,"height_evidence":height_evidence}
