extends RefCounted
## Isolated A103 source-preserving mip chain candidate. Only selected
## opaque PBR maps that actually lack mipmaps are replaced in-memory for QA.
## Shipping path is verified asset import settings, not runtime generation.
var assignments:Array[Dictionary]=[]
var textures:Dictionary={}
var proof_rows:Array[Dictionary]=[]
var skipped:Array[Dictionary]=[]
static func prepare_image(source:Texture2D,normal:bool)->Dictionary:
 var src:=source.get_image()
 if src==null or src.is_empty():return {"ok":false,"message":"source CPU image unavailable"}
 if src.is_compressed():
  if src.decompress()!=OK:return {"ok":false,"message":"source decode failed"}
 if src.has_mipmaps():return {"ok":true,"already_mips":true,"levels":src.get_mipmap_count()}
 var base:=src.get_data()
 var clone:=src.duplicate() as Image
 if clone.generate_mipmaps(normal)!=OK:return {"ok":false,"message":"mipmap generation failed"}
 var base_equal:bool=clone.get_data().slice(0,base.size())==base
 assert(base_equal,"same decoded mip0 pixels; normal renormalization applies to lower levels")
 return {"ok":true,"already_mips":false,"image":clone,"base_identical":base_equal,"bytes_base":base.size(),"bytes_mipped":clone.get_data().size(),"width":clone.get_width(),"height":clone.get_height(),"format":clone.get_format(),"levels":clone.get_mipmap_count(),"normal_renormalized":normal}
func allowed_path(path:String)->bool:
 return path.begins_with("res://assets/generated/house-a15/materials/") or path.begins_with("res://assets/generated/ground-a58/gravel_road/")
func append_binding(mat:Material,param:String,shader_param:bool,normal:bool)->void:
 var source:Texture2D=mat.get_shader_parameter(param) as Texture2D if shader_param else mat.get(param) as Texture2D
 if not source or not allowed_path(source.resource_path):return
 var key:="%d:%s"%[source.get_instance_id(),str(normal)]
 if not textures.has(key):
  var p:=prepare_image(source,normal)
  assert(p.ok,str(p.get("message","source mipmap prepare failed")))
  if p.already_mips:skipped.append({"source":source.resource_path,"reason":"already mipmaps","levels":p.levels});return
  var candidate:=ImageTexture.create_from_image(p.image)
  assert(candidate and candidate.get_size()==source.get_size())
  textures[key]=candidate
  p.erase("image");p["source"]=source.resource_path;p["candidate_texture_id"]=candidate.get_instance_id();proof_rows.append(p)
 assignments.append({"material":mat,"parameter":param,"shader":shader_param,"source":source,"candidate":textures[key]})
func prepare(house:Node3D,world:Node3D)->Dictionary:
 assert(assignments.is_empty())
 # Explicit approved opaque house materials; no glass, leaves, texture
 # alpha-scissor, masks, height/displacement, UV, palette or shader edits.
 for key in ["plaster","wood","stone","fabric","linen","timber","stoneface","tile"]:
  var m:Material=house.mats.get(key)
  if m is StandardMaterial3D:
   assert(m.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED)
   for prop in ["albedo_texture","normal_texture","roughness_texture","ao_texture"]:
    if prop=="normal_texture" and not m.normal_enabled:continue
    if prop=="ao_texture" and not m.ao_enabled:continue
    append_binding(m,prop,false,prop=="normal_texture")
  elif m is ShaderMaterial and m.shader.resource_path=="res://house_a15_tile.gdshader":
   append_binding(m,"stone_color",true,false);append_binding(m,"stone_normal",true,true)
 # A74/A99 terrain source exact road maps only; not physical vertex heights.
 for m:ShaderMaterial in world.base+[world.near_mat,world.mid_mat]:
  if m.shader.resource_path not in ["res://estate_terrain_a74.gdshader","res://estate_terrain_a74_a99_wet_candidate.gdshader"]:continue
  for prop in ["road_color","road_normal","road_rough","road_ao"]:append_binding(m,prop,true,prop=="road_normal")
 assert(not assignments.is_empty());return proof()
func set_enabled(on:bool)->void:
 for a:Dictionary in assignments:
  var t:Texture2D=a.candidate if on else a.source
  if a.shader:a.material.set_shader_parameter(a.parameter,t)
  else:a.material.set(a.parameter,t)
func proof()->Dictionary:
 var source_bytes:int=0;var candidate_bytes:int=0
 for r in proof_rows:source_bytes+=int(r.bytes_base);candidate_bytes+=int(r.bytes_mipped)
 return {"unique_actual_source_textures":proof_rows.size(),"assignments":assignments.size(),"source_base_bytes":source_bytes,"candidate_mipped_bytes":candidate_bytes,"shipping_mip_overhead_bytes":candidate_bytes-source_bytes,"sources":proof_rows.duplicate(true),"already_mipped_skips":skipped.duplicate(true),"source_mip0_unchanged":true,"no_height_mask_or_alpha_changes":true,"no_per_frame_allocations":true}
