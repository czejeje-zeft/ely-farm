extends RefCounted
## Lossless sampler arrays, source-only opt-in. Fail closed if actual imported
## dimensions/format/mips cannot reduce to 20 or GPU layer readback differs.
const SOURCE_SHA="f4e3780f22b81b6ebdc594d93af21d516f31a2150539bb278f26611297ddbcc7"
const SOURCE_PATH="res://estate_a125r2_lawn_pbr_candidate.gdshader"
const A74_PATH="res://estate_terrain_a74.gdshader"
const LIMIT=20
var snapshots:Array[Dictionary]=[]
var cache:Dictionary={}
var array_cache:Dictionary={}
var shader_cache:Dictionary={}
var gpu_verified:=false
var gpu_evidence:Array=[]
func digest(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func params(m:ShaderMaterial)->Dictionary:
 var p:Dictionary={};for u in m.shader.get_shader_uniform_list():p[u.name]=m.get_shader_parameter(u.name)
 return p
func decl(s:Shader)->Array[Dictionary]:
 var re:=RegEx.new();assert(re.compile("(?m)^uniform\\s+sampler2D\\s+(\\w+)\\s*:\\s*([^;]+);")==OK)
 var rows:Array[Dictionary]=[]
 for x in re.search_all(s.code):
  var h:Array[String]=[];for k in x.get_string(2).split(","):h.append(k.strip_edges())
  h.sort();rows.append({"name":x.get_string(1),"qualifiers":",".join(h),"decl":x.get_string()})
 return rows
func info(t:Texture2D)->Dictionary:
 var key:=t.get_instance_id();if cache.has(key):return cache[key]
 var im:=t.get_image();if not im or im.is_empty():return {}
 var b:=im.get_data();var r:Dictionary={"source_image":im,"source_texture":t,"path":t.resource_path,"size":im.get_size(),"format":im.get_format(),"mips":im.get_mipmap_count(),"sha256":digest(b),"bytes":b.size(),"id":key}
 cache[key]=r;return r
func inspect(m:ShaderMaterial)->Dictionary:
 var q:=params(m);var rows:Array=[]
 for d in decl(m.shader):
  var t:=q.get(d.name) as Texture2D
  var r:Dictionary=info(t) if t else {};r=r.duplicate();r.erase("source_image");r.erase("source_texture");r.erase("id")
  rows.append({"name":d.name,"qualifiers":d.qualifiers,"image":r})
 return {"path":m.shader.resource_path,"sha256":m.shader.code.sha256_text(),"count":rows.size(),"textures":rows}
func plan(m:ShaderMaterial)->Dictionary:
 var rows:=decl(m.shader);var q:=params(m);var buckets:Dictionary={}
 if m.shader.code.sha256_text()!=SOURCE_SHA or rows.size()!=27:return {"ok":false,"reason":"source mismatch"}
 for d in rows:
  var t:=q.get(d.name) as Texture2D;if not t:continue
  var r:=info(t);if r.is_empty():continue
  var key:="%s|%s|%s|%s"%[d.qualifiers,r.size,r.format,r.mips]
  if not buckets.has(key):buckets[key]=[]
  buckets[key].append({"decl":d.decl,"name":d.name,"qualifiers":d.qualifiers,"info":r})
 var groups:Array=[]
 for a in buckets.values():
  if a.size()<2:continue
  var total:=0;for r in a:total+=int(r.info.bytes)
  groups.append({"rows":a,"bytes":total,"savings":a.size()-1})
 groups.sort_custom(func(a,b):return float(a.bytes)/float(a.savings)<float(b.bytes)/float(b.savings))
 var result:Array=[];var count:=rows.size()
 for g in groups:
  if count<=LIMIT:break
  result.append(g.rows);count-=int(g.savings)
 return {"ok":count<=LIMIT,"groups":result,"count":count,"reason":"cannot meet 20 without changing texture data" if count>LIMIT else ""}
func make_array(rows:Array)->Dictionary:
 var ids:Array[String]=[];var images:Array[Image]=[];var proof:Array=[];var source_textures:Array[Texture2D]=[]
 for r in rows:
  ids.append(str(r.info.id)+":"+r.info.sha256);images.append(r.info.source_image);source_textures.append(r.info.source_texture);var item:Dictionary=r.info.duplicate();item.erase("source_image");item.erase("source_texture");item.erase("id");item["name"]=r.name;proof.append(item)
 var key:="|".join(ids);if array_cache.has(key):return array_cache[key]
 var a:=Texture2DArray.new();var rc:=a.create_from_images(images)
 if rc!=OK:return {"ok":false,"reason":"array creation failed","error":rc,"sources":proof}
 if a.get_layers()!=images.size() or a.get_width()!=images[0].get_width() or a.get_height()!=images[0].get_height() or a.get_format()!=images[0].get_format() or a.has_mipmaps()!=images[0].has_mipmaps():return {"ok":false,"reason":"array format/size/mip contract differs","sources":proof}
 # Godot GLES texture_2d_layer_get() reads only mip0 into RGBA8 and
 # regenerates mipmaps. Comparing its compressed byte hash is invalid. Preserve
 # exact source upload bytes and use actual GPU texelFetch parity below.
 var p:Dictionary={"ok":true,"texture":a,"sources":proof,"source_textures":source_textures,"qualifiers":rows[0].qualifiers,"source_upload_bytes_exact":true,"native_gpu_texel_proof_required":true};array_cache[key]=p;return p

func generate(m:ShaderMaterial,groups:Array)->Dictionary:
 var code:=m.shader.code;var defs:="";var wrappers:="";var values:Dictionary={};var evidence:Array=[];var sign:Array[String]=[]
 for i in range(groups.size()):
  var rows:Array=groups[i];var a:=make_array(rows);if not a.ok:return a
  var n:="a136_layers_%d"%i;defs+="uniform sampler2DArray %s:%s;\n"%[n,rows[0].qualifiers];values[n]=a.texture;evidence.append({"array":n,"sources":a.sources,"source_upload_bytes_exact":a.source_upload_bytes_exact,"native_gpu_texel_proof_required":true})
  for j in range(rows.size()):
   var r:Dictionary=rows[j];var src:String=r.name;var w:="a136_"+src;sign.append(src+":"+n+":"+str(j));code=code.replace(r.decl,"")
   for op in ["texture","textureLod","texelFetch","textureSize"]:
    var re:=RegEx.new();assert(re.compile("\\b"+op+"\\s*\\(\\s*"+src+"\\s*,\\s*")==OK)
    if re.search(code)==null:continue
    code=re.sub(code,w+"_"+op+"(",true)
    match op:
     "texture":wrappers+="vec4 %s_texture(vec2 uv){return texture(%s,vec3(uv,%d.));}\n"%[w,n,j]
     "textureLod":wrappers+="vec4 %s_textureLod(vec2 uv,float lod){return textureLod(%s,vec3(uv,%d.),lod);}\n"%[w,n,j]
     "texelFetch":wrappers+="vec4 %s_texelFetch(ivec2 uv,int lod){return texelFetch(%s,ivec3(uv,%d),lod);}\n"%[w,n,j]
     "textureSize":wrappers+="ivec2 %s_textureSize(int lod){return textureSize(%s,lod).xy;}\n"%[w,n]
   var symbol:=RegEx.new();assert(symbol.compile("\\b"+src+"\\b")==OK)
   if symbol.search(code)!=null:return {"ok":false,"reason":"unrewritten sampler "+src}
 var pos:=code.find("float lawn_weight125(");if pos<0:return {"ok":false,"reason":"insertion anchor missing"}
 code=code.insert(pos,defs+wrappers+"\n");var key:="|".join(sign);var sh:Shader
 if shader_cache.has(key):sh=shader_cache[key]
 else:sh=Shader.new();sh.code=code;shader_cache[key]=sh
 var re:=RegEx.new();assert(re.compile("(?m)^uniform\\s+sampler2D(?:Array)?\\s+")==OK);var count:=re.search_all(code).size()
 if count>LIMIT or sh.get_shader_uniform_list().is_empty():return {"ok":false,"reason":"shader or sampler count invalid","count":count}
 return {"ok":true,"shader":sh,"values":values,"groups":evidence,"count":count,"sha256":code.sha256_text()}
func prepare(mats:Array)->Dictionary:
 assert(snapshots.is_empty());var evidence:Array=[]
 for m in mats:
  if not m is ShaderMaterial:return {"ok":false,"reason":"material owner mismatch"}
  var actual:=inspect(m);var p:=plan(m)
  if not p.ok:return {"ok":false,"reason":p.reason,"actual":actual,"count":p.get("count",-1)}
  var g:=generate(m,p.groups)
  if not g.ok:return {"ok":false,"reason":g.reason,"actual":actual,"detail":g.get("sources",[])}
  snapshots.append({"material":m,"shader":m.shader,"params":params(m),"candidate":g});evidence.append({"actual":actual,"packed_count":g.count,"groups":g.groups,"candidate_sha256":g.sha256})
 cache.clear();return {"ok":true,"owners":snapshots.size(),"unique_arrays":array_cache.size(),"native_gpu_texel_proof_required":true,"evidence":evidence}
func set_mode(mode:String)->void:
 if mode=="packed":assert(DisplayServer.get_name()=="headless" or gpu_verified,"native exact all-mip GPU proof required")
 for r in snapshots:
  var m:ShaderMaterial=r.material
  m.shader=r.candidate.shader if mode=="packed" else load(A74_PATH) as Shader if mode=="a74" else r.shader
  for u in m.shader.get_shader_uniform_list():
   if r.params.has(u.name) and r.params[u.name]!=null:m.set_shader_parameter(u.name,r.params[u.name])
  if mode=="packed":
   for k in r.candidate.values:m.set_shader_parameter(k,r.candidate.values[k])
func restored()->bool:
 for r in snapshots:
  if r.material.shader!=r.shader:return false
  for k in r.params:
   if r.material.get_shader_parameter(k)!=r.params[k]:return false
 return true

func gpu_shader(qualifiers:String)->Shader:
 var sh:=Shader.new();sh.code="""shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D original_tex:QUAL;
uniform sampler2DArray array_tex:QUAL;
uniform ivec2 base_size;
uniform int mip_count;
uniform int selected_layer;
void fragment(){
 ivec2 p=ivec2(floor(UV*vec2(float(base_size.x*2),float(base_size.y))));
 bool valid=false;bool mismatch=false;int lod=0;ivec2 q=ivec2(0);
 if(p.x<base_size.x){valid=true;q=p;}
 else {
  int off=0;
  for(int k=1;k<=mip_count;k++){
   ivec2 dim=max(ivec2(1),ivec2(base_size.x>>k,base_size.y>>k));
   if(p.x-base_size.x<dim.x && p.y>=off && p.y<off+dim.y){valid=true;lod=k;q=ivec2(p.x-base_size.x,p.y-off);break;}
   off+=dim.y;
  }
 }
 if(valid){
   ivec2 dim=max(ivec2(1),ivec2(base_size.x>>lod,base_size.y>>lod));
   if(any(notEqual(textureSize(original_tex,lod),dim)) || any(notEqual(textureSize(array_tex,lod).xy,dim))) mismatch=true;
   else mismatch=any(notEqual(texelFetch(original_tex,q,lod),texelFetch(array_tex,ivec3(q,selected_layer),lod)));
   COLOR=vec4(mismatch?1.:0.,1.,0.,1.);
 }else COLOR=vec4(0.,0.,1.,1.);
}
""".replace("QUAL",qualifiers)
 return sh
func prove_gpu(context:Node)->Dictionary:
 if DisplayServer.get_name()=="headless":return {"ok":false,"reason":"actual native GPU required"}
 if snapshots.is_empty() or array_cache.is_empty():return {"ok":false,"reason":"no prepared candidate"}
 gpu_verified=false;gpu_evidence.clear()
 # One transient viewport per group, exact texel comparison. Atlas holds base
 # plus every real mip in the right-hand strip. Source compressed bytes upload
 # unchanged; actual shader samples compare bit-for-bit (not decoded CPU image).
 for group in array_cache.values():
  var a:Texture2DArray=group.texture;var size:=Vector2i(a.get_width(),a.get_height());var mips:int=group.sources[0].mips
  var vp:=SubViewport.new();vp.size=Vector2i(size.x*2,size.y);vp.disable_3d=true;vp.transparent_bg=false;vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;context.add_child(vp)
  var rect:=ColorRect.new();rect.size=Vector2(vp.size);vp.add_child(rect)
  var mat:=ShaderMaterial.new();mat.shader=gpu_shader(group.qualifiers);rect.material=mat;mat.set_shader_parameter("array_tex",a);mat.set_shader_parameter("base_size",size);mat.set_shader_parameter("mip_count",mips)
  for layer in range(a.get_layers()):
   mat.set_shader_parameter("original_tex",group.source_textures[layer]);mat.set_shader_parameter("selected_layer",layer);vp.render_target_update_mode=SubViewport.UPDATE_ONCE
   await context.get_tree().process_frame;await RenderingServer.frame_post_draw
   var im:=vp.get_texture().get_image();if not im or im.get_size()!=vp.size:vp.queue_free();return {"ok":false,"reason":"actual GPU mip atlas capture unavailable"}
   im.convert(Image.FORMAT_RGBA8);var data:=im.get_data();var bad:=0;var valid:=0;var invalid:=0;var anomalous:=0
   # GPU sentinel: valid green, bad yellow, unused blue. Blank/unrendered
   # viewport is neither; expected all mip pixel counts must match exactly.
   for j in range(0,data.size(),4):
    if data[j+1]==255 and data[j+2]==0 and data[j+3]==255:
     valid+=1;if data[j]!=0:bad+=1
    elif data[j]==0 and data[j+1]==0 and data[j+2]==255 and data[j+3]==255:invalid+=1
    else:anomalous+=1
   var expected:=0;var levels:Array=[]
   for k in range(mips+1):
    var dim:=Vector2i(maxi(1,size.x>>k),maxi(1,size.y>>k));var n:=dim.x*dim.y;expected+=n;levels.append({"mip":k,"size":str(dim),"texels":n})
   var row:Dictionary={"source":group.sources[layer],"qualifiers":group.qualifiers,"layer":layer,"mip_levels":levels,"expected_texels":expected,"valid_texels":valid,"unequal_gpu_texels":bad,"unused_atlas_pixels":invalid,"anomalous_pixels":anomalous,"expected_unused":vp.size.x*vp.size.y-expected,"exact_float_equality":true}
   gpu_evidence.append(row)
   if valid!=expected or bad!=0 or anomalous!=0 or invalid!=vp.size.x*vp.size.y-expected:
    vp.queue_free();return {"ok":false,"reason":"actual GPU all-mip texel parity mismatch or invalid sentinel","evidence":gpu_evidence}
  vp.queue_free();await context.get_tree().process_frame
 gpu_verified=true;return {"ok":true,"actual_gpu":RenderingServer.get_video_adapter_name(),"all_mips_texel_exact":true,"evidence":gpu_evidence}
