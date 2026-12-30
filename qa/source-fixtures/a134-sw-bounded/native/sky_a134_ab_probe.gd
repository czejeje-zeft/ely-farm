extends RefCounted
const ORIGINAL="res://climate_sky_a121r2_photo_candidate.gdshader"
const CANDIDATE="res://climate_sky_a134_photo_display_candidate.gdshader"
const ORIGINAL_SHA="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f"
const CANDIDATE_SHA="06f51e614277f90625153b26729bf1b381a1265a799463b26215fb4a608a8af0"
func uniforms(m:ShaderMaterial)->Dictionary:
 var d:Dictionary={}
 for entry in m.shader.get_shader_uniform_list():d[entry.name]=m.get_shader_parameter(entry.name)
 return d
func set_shader(m:ShaderMaterial,path:String,d:Dictionary)->void:
 m.shader=load(path) as Shader
 assert(m.shader and m.shader.code.sha256_text()==(ORIGINAL_SHA if path==ORIGINAL else CANDIDATE_SHA))
 var keys:Array=[]
 for entry in m.shader.get_shader_uniform_list():keys.append(entry.name)
 assert(keys.size()==d.size())
 for k in d:
  assert(keys.has(k) and d[k]!=null)
  m.set_shader_parameter(k,d[k])
 assert(uniforms(m)==d)
func serial(d:Dictionary)->Dictionary:
 var out:Dictionary={}
 for k in d:
  var v:Variant=d[k]
  if v is Resource:out[k]={"path":v.resource_path,"id":v.get_instance_id()}
  elif v is Vector3:out[k]=[v.x,v.y,v.z]
  else:out[k]=v
 return out
func lighting(env:Environment,sun:DirectionalLight3D)->Dictionary:
 return {"primary_pose":str(sun.global_transform),"energy":sun.light_energy,"color":str(sun.light_color),"shadow":sun.shadow_enabled,"ambient_source":env.ambient_light_source,"ambient_energy":env.ambient_light_energy,"ambient_color":str(env.ambient_light_color),"ambient_sky_contribution":env.ambient_light_sky_contribution,"reflected_source":env.reflected_light_source,"tonemap_mode":env.tonemap_mode,"tonemap_exposure":env.tonemap_exposure,"tonemap_white":env.tonemap_white,"fog_enabled":env.fog_enabled,"fog_color":str(env.fog_light_color),"fog_density":env.fog_density}
