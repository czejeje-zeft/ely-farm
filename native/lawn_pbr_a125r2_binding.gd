extends RefCounted
const Coverage=preload("res://lawn_coverage_a125.gd")
const COURT=preload("res://courtyard_a125r2_lawn_pbr_candidate.gdshader")
const WORLD=preload("res://estate_a125r2_lawn_pbr_candidate.gdshader")
const COURT_PATH="res://courtyard_a74_ground.gdshader"
const WORLD_PATH="res://estate_terrain_a74.gdshader"
const PBR_PATH="res://assets/landscape-a125/lawn_a125_normal_rough_ao.bin"
const PBR_SHA="4617709e1d09f6cb11ca6b33b13d2d1680004a588cd66d2cd4f5d1bf1c6a9f58"
var coverage:Coverage=Coverage.new()
var packed:ImageTexture
var originals:Dictionary={}
var targets:Array[ShaderMaterial]=[]
var receipt:Dictionary={}
func inspect_paths(estate:Node)->Dictionary:
 var p:Dictionary={"courtyard":[],"world":[],"geometry":[]}
 for m:ShaderMaterial in [estate.micro60.base_mat,estate.micro60.near_mat,estate.micro60.medium_mat]:
  if m and m.shader:p.courtyard.append(m.shader.resource_path)
 for m:ShaderMaterial in estate.gm66.base+[estate.gm66.near_mat,estate.gm66.mid_mat]:
  if m and m.shader:p.world.append(m.shader.resource_path)
 for m:ShaderMaterial in estate.geometry.terrain_materials:
  if m and m.shader:p.geometry.append(m.shader.resource_path)
 return p
func setup(estate:Node,isolated_fixture:bool=false)->Dictionary:
 assert(targets.is_empty())
 if not is_instance_valid(estate.micro60) or not is_instance_valid(estate.gm66) or not is_instance_valid(estate.geometry):return {"ok":false,"reason":"terrain owners unavailable"}
 var paths:=inspect_paths(estate)
 # Strict runtime parity: never silently substitute untracked local A99/A107 shader.
 if paths.courtyard.size()!=3 or paths.world.size()!=4:
  return {"ok":false,"reason":"unexpected exact terrain owner count","paths":paths}
 for s in paths.courtyard:
  if s!=COURT_PATH:return {"ok":false,"reason":"courtyard source mismatch","paths":paths}
 for s in paths.world:
  if s!=WORLD_PATH:return {"ok":false,"reason":"global source mismatch","paths":paths}
 var owners:Array=[estate.micro60.base_mat,estate.micro60.near_mat,estate.micro60.medium_mat]+estate.gm66.base+[estate.gm66.near_mat,estate.gm66.mid_mat]
 var owner_ids:Dictionary={}
 for m:ShaderMaterial in owners:
  if not m or owner_ids.has(m.get_instance_id()):return {"ok":false,"reason":"duplicate or missing terrain material owner","paths":paths}
  owner_ids[m.get_instance_id()]=true
 var scan_paths:Array=[]
 for m:ShaderMaterial in owners:
  var tex:Texture2D=m.get_shader_parameter("detail_lawn_color" if m.shader.resource_path==COURT_PATH else "grass_detail")
  if not tex:return {"ok":false,"reason":"missing actual Grass001 texture","paths":paths}
  scan_paths.append(tex.resource_path)
  if not isolated_fixture and not tex.resource_path.ends_with("/pasture-a22/Grass001-color.jpg"):
   return {"ok":false,"reason":"exact Grass001 diffuse source mismatch","paths":paths,"scan_paths":scan_paths}
 # Optional visual enhancement: validate exact source before touching a material.
 if not FileAccess.file_exists(PBR_PATH):return {"ok":false,"reason":"packed lawn source missing","paths":paths}
 var raw:=FileAccess.get_file_as_bytes(PBR_PATH)
 var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(raw)
 if raw.size()!=3457658 or digest.finish().hex_encode()!=PBR_SHA:return {"ok":false,"reason":"packed lawn source hash mismatch","paths":paths}
 var im:=Image.new()
 if im.load_png_from_buffer(raw)!=OK or im.get_size()!=Vector2i(1024,1024) or im.get_format()!=Image.FORMAT_RGBA8:return {"ok":false,"reason":"packed lawn image decode mismatch","paths":paths}
 if im.generate_mipmaps()!=OK:return {"ok":false,"reason":"packed lawn mipmaps failed","paths":paths}
 var report:=coverage.setup(estate)
 if not report.get("ok",false):return {"ok":false,"reason":"source lawn coverage unavailable","coverage":report,"paths":paths}
 packed=ImageTexture.create_from_image(im)
 for m:ShaderMaterial in owners:
  originals[m]=m.shader
  targets.append(m)
 receipt={"ok":true,"paths":paths,"exact_owned_materials":targets.size(),"scan_paths":scan_paths,"isolated_fixture":isolated_fixture,"coverage":report,"added_draws":0,"added_triangles":0,"new_material_resources":0,"new_textures":2,"collision_changed":false,"house_changed":false}
 return receipt.duplicate(true)
func set_enabled(on:bool)->void:
 assert(targets.size()==7 and receipt.ok)
 for m in targets:
  var desired:Shader=(COURT if originals[m].resource_path==COURT_PATH else WORLD) if on else originals[m]
  if m.shader==desired:continue
  var values:Dictionary={}
  for u in m.shader.get_shader_uniform_list():
   values[u.name]=m.get_shader_parameter(u.name)
  m.shader=desired
  for u in m.shader.get_shader_uniform_list():
   if values.has(u.name) and values[u.name]!=null:m.set_shader_parameter(u.name,values[u.name])
  if on:
   m.set_shader_parameter("lawn_coverage125",coverage.texture)
   m.set_shader_parameter("lawn_pbr125",packed)
   m.set_shader_parameter("lawn_mask_corner125",coverage.corner)
   m.set_shader_parameter("lawn_mask_size125",Coverage.EXTENT)
   m.set_shader_parameter("lawn_origin125",coverage.origin)
   m.set_shader_parameter("lawn_enabled125",true)
