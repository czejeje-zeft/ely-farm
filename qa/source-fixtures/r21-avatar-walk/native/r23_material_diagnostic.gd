extends RefCounted
## Review-only surface overrides. One exact R21 model, A/B head+hair attribution, never mutate original subresources.
const SHADER=preload("res://r23_head_material.gdshader")
const RECEIPT="res://assets/avatar-r21/R23-material-source-receipt.json"
const RECEIPT_SHA="e828539ebf13ce2a715928e1c3c581669e53cd609106adfb47e12350e9feddc7"
const BASE="res://assets/avatar-r21/"
var mesh:MeshInstance3D
var source_body:BaseMaterial3D
var source_head:BaseMaterial3D
var source_hair:BaseMaterial3D
var head_candidate:ShaderMaterial
var hair_candidate:BaseMaterial3D
var specular_source:Texture2D
var receipt:Dictionary
var stable:Array=[]
var setup_proof:Dictionary={}
func install(model:Node3D)->bool:
 if FileAccess.get_sha256(RECEIPT)!=RECEIPT_SHA:return false
 receipt=JSON.parse_string(FileAccess.get_file_as_string(RECEIPT))
 if FileAccess.get_sha256(BASE+"Rocketbox.glb")!=receipt.exact_R21_GLB_sha256 or FileAccess.get_sha256(BASE+"R21-Walk.tres")!=receipt.exact_R21_walk_sha256:return false
 var found:Array=model.find_children("*","MeshInstance3D",true,false);if found.size()!=1:return false
 mesh=found[0] as MeshInstance3D
 if mesh.mesh.get_surface_count()!=3:return false
 var mats:Array=[]
 for i in range(3):
  var mat=mesh.mesh.surface_get_material(i);if not mat is BaseMaterial3D or mesh.get_surface_override_material(i)!=null:return false
  mats.append(mat);stable.append({"verts":mesh.mesh.surface_get_array_len(i),"indices":mesh.mesh.surface_get_array_index_len(i),"material_id":mat.get_instance_id(),"name":mat.resource_name,"albedo_path":mat.albedo_texture.resource_path,"normal_path":mat.normal_texture.resource_path if mat.normal_texture else ""})
 source_body=mats[0];source_head=mats[1];source_hair=mats[2]
 if source_body.resource_name!="m002_body" or source_head.resource_name!="m002_head" or source_hair.resource_name!="m002_opacity":return false
 if absf(source_head.roughness-.53)>.00001 or absf(source_head.metallic_specular-.5)>.00001 or not source_head.normal_enabled or source_head.roughness_texture!=null or source_hair.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS or source_hair.normal_enabled:return false
 if source_head.texture_filter!=3 or not source_head.texture_repeat or source_head.vertex_color_use_as_albedo or source_head.uv1_scale!=Vector3.ONE or source_head.uv1_offset!=Vector3.ZERO or source_head.albedo_color!=Color.WHITE:return false
 var paths={"m002_body_color":source_body.albedo_texture.resource_path,"m002_body_normal":source_body.normal_texture.resource_path,"m002_head_color":source_head.albedo_texture.resource_path,"m002_head_normal":source_head.normal_texture.resource_path,"m002_opacity_color":source_hair.albedo_texture.resource_path,"m002_head_specular":BASE+"Rocketbox_m002_head_specular.png"}
 var raw_hash:Dictionary={}
 for key in paths:
  if not FileAccess.file_exists(paths[key]):return false
  raw_hash[key]=FileAccess.get_sha256(paths[key]);if raw_hash[key]!=receipt.textures[key].sha256:return false
 if not ResourceLoader.exists(paths.m002_head_specular):return false
 specular_source=load(paths.m002_head_specular) as Texture2D
 if not specular_source or specular_source.get_size()!=Vector2(2048,2048):return false
 head_candidate=ShaderMaterial.new();head_candidate.shader=SHADER;head_candidate.set_shader_parameter("original_albedo",source_head.albedo_texture);head_candidate.set_shader_parameter("original_normal",source_head.normal_texture);head_candidate.set_shader_parameter("authored_specular",specular_source)
 hair_candidate=source_hair.duplicate() as BaseMaterial3D;hair_candidate.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_HASH;hair_candidate.alpha_hash_scale=1.
 setup_proof={"source_asset_SHA":receipt.exact_R21_GLB_sha256,"source_walk_SHA":receipt.exact_R21_walk_sha256,"texture_raw_sha256":raw_hash,"original_surface_records":stable,"same_source_head_albedo":head_candidate.get_shader_parameter("original_albedo")==source_head.albedo_texture,"same_source_head_normal":head_candidate.get_shader_parameter("original_normal")==source_head.normal_texture,"exact_original_specular_RGB_source":head_candidate.get_shader_parameter("authored_specular")==specular_source,"same_hair_alpha_texture":hair_candidate.albedo_texture==source_hair.albedo_texture,"hair_roughness_unchanged":hair_candidate.roughness==source_hair.roughness,"hair_specular_unchanged":hair_candidate.metallic_specular==source_hair.metallic_specular,"original_hair_transparency":source_hair.transparency,"candidate_hair_transparency":hair_candidate.transparency,"eye_triangles":receipt.eye_triangles,"non_eye_mask_overlap":receipt.non_eye_triangle_bounding_box_intersections,"source_roughness":source_head.roughness,"source_specular":source_head.metallic_specular,"source_sampler_filter":source_head.texture_filter,"source_sampler_repeat":source_head.texture_repeat,"source_uv_transform_identity":true,"skin_F0_approx":receipt.skin_reference_dielectric_F0,"eye_F0_approx":receipt.cornea_reference_dielectric_F0,"eye_roughness_diagnostic_not_measured":.23}
 return unchanged()
func unchanged()->bool:
 if not is_instance_valid(mesh) or stable.size()!=3 or mesh.mesh.get_surface_count()!=3 or mesh.get_surface_override_material(0)!=null:return false
 for i in range(3):
  var m=mesh.mesh.surface_get_material(i);if m.get_instance_id()!=stable[i].material_id or mesh.mesh.surface_get_array_len(i)!=stable[i].verts or mesh.mesh.surface_get_array_index_len(i)!=stable[i].indices:return false
 return source_head.roughness>.529 and source_hair.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
func mode(label:String)->bool:
 if not unchanged() or label not in ["R21","R23-head","R23-full"]:return false
 mesh.set_surface_override_material(1,null if label=="R21" else head_candidate)
 mesh.set_surface_override_material(2,hair_candidate if label=="R23-full" else null)
 return unchanged() and mesh.get_surface_override_material(1)==(null if label=="R21" else head_candidate) and mesh.get_surface_override_material(2)==(hair_candidate if label=="R23-full" else null)
func evidence()->Dictionary:
 return {"unchanged_original_surfaces":unchanged(),"head_override":mesh.get_surface_override_material(1)==head_candidate,"hair_override":mesh.get_surface_override_material(2)==hair_candidate,"body_override":mesh.get_surface_override_material(0)!=null}
