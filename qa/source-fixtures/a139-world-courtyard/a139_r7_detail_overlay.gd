extends Node3D
const Builder=preload("res://a139_r7_near_detail_mesh.gd")
const OPAQUE=preload("res://a139_r7_detail_opaque.gdshader")
const FEATHER=preload("res://a139_r7_detail_feather.gdshader")
var interior:MeshInstance3D
var feather:MeshInstance3D
var built:Dictionary={}
var opaque_material:ShaderMaterial
var feather_material:ShaderMaterial
var source_material_hashes:Dictionary={}
func install(source:Dictionary,binding:Dictionary,contacts:Dictionary,source_layers:int,source_shadow:int)->Dictionary:
 if not global_transform.is_equal_approx(Transform3D.IDENTITY):return {"ok":false,"reason":"exact world coordinates required"}
 var maps:Array[Image]=[]
 for label in ["grass_height","earth_height"]:
  var r:Dictionary=source.roles[label];var p:String="res://"+str(r.path)
  if r.kind!="raw_file" or FileAccess.get_sha256(p)!=r.raw_sha256:return {"ok":false,"reason":"actual scan bytes mismatch "+label}
  maps.append(Image.load_from_file(p));source_material_hashes[r.path]=r.raw_sha256
 var d:=Builder.new();var root:String="res://a139-world-pilot/"
 for n in ["control.rf","color-dry.rgba","earth-albedo-height.png","grass-albedo-height.png","earth-normal-roughness.png","grass-normal-roughness.png"]:
  var key:String="a139-world-pilot/"+n
  if FileAccess.get_sha256(root+n)!=binding.outputs.get(key,""):return {"ok":false,"reason":"exact R5 source PBR/control mismatch "+n}
  source_material_hashes[key]=binding.outputs[key]
 built=d.build(maps[0],maps[1],FileAccess.get_file_as_bytes(root+"control.rf"),FileAccess.get_file_as_bytes(root+"color-dry.rgba"),contacts)
 if not built.ok:return built
 opaque_material=ShaderMaterial.new();opaque_material.shader=OPAQUE;feather_material=ShaderMaterial.new();feather_material.shader=FEATHER
 for pair in [["earth-albedo-height.png","earth_albedo_height"],["grass-albedo-height.png","grass_albedo_height"],["earth-normal-roughness.png","earth_normal_roughness"],["grass-normal-roughness.png","grass_normal_roughness"]]:
  var im:Image=Image.load_from_file(root+pair[0])
  if not im or im.get_size()!=Vector2i(2048,2048):return {"ok":false,"reason":"actual packed R5 map decode"}
  im.convert(Image.FORMAT_RGBA8);if im.generate_mipmaps()!=OK:return {"ok":false,"reason":"actual packed R5 mip generation"}
  var tex:=ImageTexture.create_from_image(im);opaque_material.set_shader_parameter(pair[1],tex);feather_material.set_shader_parameter(pair[1],tex)
 interior=MeshInstance3D.new();interior.name="R7ActualScanOpaqueNearSoil";interior.layers=source_layers;interior.cast_shadow=source_shadow;interior.material_override=opaque_material;add_child(interior)
 feather=MeshInstance3D.new();feather.name="R7ActualScanCoverageEdge";feather.layers=source_layers;feather.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;feather.material_override=feather_material;add_child(feather)
 if not show_variant(false):return {"ok":false,"reason":"flat mesh install"}
 var parity:=geometry_parity()
 if not parity.ok:return {"ok":false,"reason":"native actual scan flat/relief mesh parity","parity":parity}
 return {"ok":true,"geometry":built.metrics,"native_geometry_parity":parity,"source_hashes":source_material_hashes,"collision_objects":find_children("*","CollisionObject3D",true,false).size(),"actual_material_equivalence_not_claimed":true,"candidate_not_equivalent":true}
func show_variant(relief:bool)->bool:
 if not is_instance_valid(interior) or not is_instance_valid(feather):return false
 var key:String="relief" if relief else "flat"
 interior.mesh=built[key+"_interior"];feather.mesh=built[key+"_feather"]
 return interior.mesh!=null and feather.mesh!=null and interior.mesh.get_aabb().position.y>=.04299999 and feather.mesh.get_aabb().position.y>=.04299999 and not find_children("*","CollisionObject3D",true,false).size()

func sha_bytes(a:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(a);return h.finish().hex_encode()
func geometry_parity()->Dictionary:
 var rows:Dictionary={};var ok:bool=true;var normal_hashes:Array=[]
 for label in ["interior","feather"]:
  var aa:Array=built["flat_"+label].surface_get_arrays(0);var bb:Array=built["relief_"+label].surface_get_arrays(0)
  var a:PackedVector3Array=aa[Mesh.ARRAY_VERTEX];var b:PackedVector3Array=bb[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=bb[Mesh.ARRAY_NORMAL]
  var bad:int=0;var min_y:float=INF;var maximum:float=0.;var ny:float=INF
  for i in a.size():
   bad+=int(a[i].x!=b[i].x or a[i].z!=b[i].z);min_y=minf(min_y,b[i].y);maximum=maxf(maximum,absf(a[i].y-b[i].y));ny=minf(ny,normals[i].y)
  var same:bool=aa[Mesh.ARRAY_INDEX]==bb[Mesh.ARRAY_INDEX] and aa[Mesh.ARRAY_TEX_UV]==bb[Mesh.ARRAY_TEX_UV] and aa[Mesh.ARRAY_COLOR]==bb[Mesh.ARRAY_COLOR]
  var nh:String=sha_bytes(normals.to_byte_array());normal_hashes.append(nh)
  rows[label]={"same_index_uv_color":same,"xz_mismatches":bad,"minimum_relief_y":min_y,"max_rise_m":maximum,"normal_min_y":ny,"flat_vertices_sha256":sha_bytes(a.to_byte_array()),"relief_vertices_sha256":sha_bytes(b.to_byte_array()),"relief_normal_sha256":nh}
  ok=ok and same and bad==0 and min_y>=.04299999 and maximum<=.0200001 and ny>.7
 return {"ok":ok and normal_hashes[0]==normal_hashes[1],"opaque_feather_shared_normals_exact":normal_hashes[0]==normal_hashes[1],"surfaces":rows}
