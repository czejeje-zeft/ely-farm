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
 var b:=im.get_data();var r:Dictionary={"source_image":im,"path":t.resource_path,"size":im.get_size(),"format":im.get_format(),"mips":im.get_mipmap_count(),"sha256":digest(b),"bytes":b.size(),"id":key}
 cache[key]=r;return r
func inspect(m:ShaderMaterial)->Dictionary:
 var q:=params(m);var rows:Array=[]
 for d in decl(m.shader):
  var t:=q.get(d.name) as Texture2D
  var r:Dictionary=info(t) if t else {};r=r.duplicate();r.erase("source_image");r.erase("id")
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
 var ids:Array[String]=[];var images:Array[Image]=[];var proof:Array=[]
 for r in rows:
  ids.append(str(r.info.id)+":"+r.info.sha256);images.append(r.info.source_image);var item:Dictionary=r.info.duplicate();item.erase("source_image");item.erase("id");item["name"]=r.name;proof.append(item)
 var key:="|".join(ids);if array_cache.has(key):return array_cache[key]
 var a:=Texture2DArray.new();var rc:=a.create_from_images(images)
 if rc!=OK:return {"ok":false,"reason":"array creation failed","error":rc,"sources":proof}
 if a.get_layers()!=images.size() or a.get_width()!=images[0].get_width() or a.get_height()!=images[0].get_height() or a.get_format()!=images[0].get_format() or a.has_mipmaps()!=images[0].has_mipmaps():return {"ok":false,"reason":"array format/size/mip contract differs","sources":proof}
 if DisplayServer.get_name()!="headless":
  for k in range(images.size()):
   var im:=a.get_layer_data(k)
   if not im or im.get_mipmap_count()!=images[k].get_mipmap_count() or im.get_format()!=images[k].get_format() or digest(im.get_data())!=proof[k].sha256:return {"ok":false,"reason":"native original mip byte readback differs","sources":proof,"layer":k}
 var p:Dictionary={"ok":true,"texture":a,"sources":proof,"native_exact_byte_readback":DisplayServer.get_name()!="headless"};array_cache[key]=p;return p
func generate(m:ShaderMaterial,groups:Array)->Dictionary:
 var code:=m.shader.code;var defs:="";var wrappers:="";var values:Dictionary={};var evidence:Array=[];var sign:Array[String]=[]
 for i in range(groups.size()):
  var rows:Array=groups[i];var a:=make_array(rows);if not a.ok:return a
  var n:="a136_layers_%d"%i;defs+="uniform sampler2DArray %s:%s;\n"%[n,rows[0].qualifiers];values[n]=a.texture;evidence.append({"array":n,"sources":a.sources,"native_exact_byte_readback":a.native_exact_byte_readback})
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
 cache.clear();return {"ok":true,"owners":snapshots.size(),"unique_arrays":array_cache.size(),"native_byte_readback":DisplayServer.get_name()!="headless","evidence":evidence}
func set_mode(mode:String)->void:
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
