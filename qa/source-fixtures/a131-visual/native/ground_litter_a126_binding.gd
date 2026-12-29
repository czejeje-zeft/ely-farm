extends RefCounted
const SOURCE="res://courtyard_a125r2_lawn_pbr_candidate.gdshader"
const CANDIDATE=preload("res://courtyard_a126_litter_candidate.gdshader")
const ASSET="res://assets/ground-a126/"
const WIDTH:=1.3
const MAX_RELIEF:=.008
var maps:Dictionary={}
var materials:Array[ShaderMaterial]=[]
var donor:Dictionary={}
func load_maps()->Dictionary:
 assert(maps.is_empty())
 for e in [["litter_color126","litter-diffuse.bin",true],["litter_pbr126","litter-pbr.bin",false],["litter_height126","litter-height.bin",false]]:
  var bytes:=FileAccess.get_file_as_bytes(ASSET+e[1])
  assert(bytes.size()>0)
  var im:=Image.new()
  assert((im.load_jpg_from_buffer(bytes) if e[2] else im.load_png_from_buffer(bytes))==OK)
  assert(im.get_size()==(Vector2i(512,512) if e[0]=="litter_height126" else Vector2i(1024,1024)))
  if e[0]!="litter_height126":assert(im.generate_mipmaps()==OK)
  maps[e[0]]=ImageTexture.create_from_image(im)
 return {"source_width_m":WIDTH,"max_positive_relief_m":MAX_RELIEF,"source_relative_height_not_measured":true,"new_textures":maps.size()}
func setup_mats(mats:Array[ShaderMaterial])->Dictionary:
 assert(materials.is_empty())
 for m in mats:
  if not m or m.shader.resource_path!=SOURCE:return {"ok":false,"reason":"exact accepted A125R2 source required"}
  if not m.get_shader_parameter("detail_control") or not m.get_shader_parameter("slab_contact"):return {"ok":false,"reason":"actual bed/stone masks required"}
 assert(mats.size()==3)
 var report:=load_maps()
 for m in mats:materials.append(m);donor[m]=m.shader
 report.merge({"ok":true,"material_count":materials.size(),"new_geometry":0,"new_draw_groups":0,"collision_unchanged":true,"house_unchanged":true,"bed_only":true,"path_pool_and_stones_excluded":true})
 return report
func set_enabled(on:bool)->void:
 assert(materials.size()==3)
 for m in materials:
  var sh:Shader=CANDIDATE if on else donor[m]
  if m.shader==sh:continue
  var vals:Dictionary={}
  for u in m.shader.get_shader_uniform_list():vals[u.name]=m.get_shader_parameter(u.name)
  m.shader=sh
  for u in m.shader.get_shader_uniform_list():
   if vals.has(u.name) and vals[u.name]!=null:m.set_shader_parameter(u.name,vals[u.name])
  if on:
   for k in maps:m.set_shader_parameter(k,maps[k])
   m.set_shader_parameter("litter_enabled126",true)
static func sample_height(im:Image,uv:Vector2)->float:
 # Exact repeat/linear texel-centred sampling contract as the shader.
 var q:=uv*Vector2(im.get_size())-Vector2(.5,.5)
 var x:=floori(q.x);var y:=floori(q.y)
 var f:=q-Vector2(x,y)
 var value:Array[float]=[]
 for k in [Vector2i(x,y),Vector2i(x+1,y),Vector2i(x,y+1),Vector2i(x+1,y+1)]:
  var c:=im.get_pixel(posmod(k.x,im.get_width()),posmod(k.y,im.get_height()))
  value.append(float(roundi(c.r*255.)*256+roundi(c.g*255.))/65535.)
 return lerpf(lerpf(value[0],value[1],f.x),lerpf(value[2],value[3],f.x),f.y)*MAX_RELIEF
static func bed_mask(r:float,g:float,b:float,contact:float)->float:
 var protected:=maxf(maxf(g,b),contact)
 if protected>.005:return 0.
 return smoothstep(.45,.87,r)*(1.-smoothstep(0.,.005,protected))
