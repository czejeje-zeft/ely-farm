extends Node
## All four exact far-tree source families, no house/global lighting writes.
const A31=preload("res://forest_card_a31_a122.gdshader")
const A73=preload("res://forest_card_a73_a122.gdshader")
const STANDARD=preload("res://forest_standard_card_a122.gdshader")
var shaders:Array[Dictionary]=[]
var standard:Array[Dictionary]=[]
var counts:Dictionary={"a31":0,"a73":0,"belt":0,"courtyard":0}
var installed:=false
var latest:Dictionary={}
static func baked_day_weight(elevation_deg:float)->float:
 # Full, exactly original baked day above 6deg; no baked emission at civil night.
 # Continuous differentiable civil-twilight interpolation.
 return smoothstep(-6.,6.,elevation_deg)
static func luminance(c:Color)->float:
 var l:=c.srgb_to_linear()
 return .2126*l.r+.7152*l.g+.0722*l.b
static func weather_radiance(cloud:float,primary_energy:float,primary_color:Color,ambient_energy:float,ambient_color:Color)->float:
 # Same actual light and ambient irradiance as nearby physical foliage.
 # Normalize baked clear atlas against A109 clear beam (.9) and A55 clear
 # ambient (.37); do not artificially dim a clear reference photograph.
 var reference:=.9*luminance(Color("#f0f6f0"))+.37*luminance(Color("#e6e6e5"))
 var actual:=maxf(0.,primary_energy)*luminance(primary_color)+maxf(0.,ambient_energy)*luminance(ambient_color)
 return lerpf(1.,clampf(actual/reference,0.,1.),smoothstep(.08,.35,cloud))
func register_shader(m:ShaderMaterial,family:String)->void:
 assert(m and m.shader)
 var p:Dictionary={}
 for u in m.shader.get_shader_uniform_list():p[u.name]=m.get_shader_parameter(u.name)
 shaders.append({"material":m,"shader":m.shader,"values":p,"family":family})
 m.shader=A31 if family=="a31" else A73
 for u in m.shader.get_shader_uniform_list():
  if p.has(u.name) and p[u.name]!=null:m.set_shader_parameter(u.name,p[u.name])
 counts[family]+=1
func register_standard(node:GeometryInstance3D,source:StandardMaterial3D,family:String)->void:
 assert(source and source.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED and source.albedo_texture)
 var m:=ShaderMaterial.new();m.shader=STANDARD
 m.set_shader_parameter("canopy",source.albedo_texture)
 # Belt starts white before day dimming; private A26 has its actual A26 base tint.
 m.set_shader_parameter("source_tint",Color.WHITE if family=="belt" else source.albedo_color)
 m.set_shader_parameter("alpha_cut",source.alpha_scissor_threshold);m.set_shader_parameter("alpha_edge",source.alpha_antialiasing_edge)
 m.set_shader_parameter("use_instance_color",family=="belt")
 standard.append({"node":node,"source":source,"material":m,"old_override":node.material_override,"family":family,"texture":source.albedo_texture})
 node.material_override=m;counts[family]+=1
func install(w:Node)->Dictionary:
 assert(not installed);process_priority=100
 if DisplayServer.get_name()=="headless":return {"headless_visual_skip":true}
 # A31 retained old noncanonical trees; A73 canonical directional source.
 for m in w.geometry.card_shaders:register_shader(m,"a31")
 for m in w.trees86.mats:register_shader(m,"a73")
 for n in w.forest_a54.get_children():
  if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
   register_standard(n,n.multimesh.mesh.surface_get_material(0),"belt")
 # Private dynamic trees own one direction-specific camera-facing LOD each.
 for t in w.home.dynamic_trees:
  if not is_instance_valid(t.far_model):continue
  for f in t.far_model.get_children():
   if f.get("card") is MeshInstance3D and f.get("material") is StandardMaterial3D:
    register_standard(f.card,f.material,"courtyard")
 assert(counts.a31>0 and counts.a73>0 and counts.belt>0 and counts.courtyard>0)
 installed=true;apply(w.simulation_climate.sample(),w.geometry.sun,w.geometry.world_environment);return proof()
func apply(s:Dictionary,primary:DirectionalLight3D,env:Environment)->void:
 if not installed:return
 var elev:float=float(s.solar.elevation_deg) if s.has("solar") else rad_to_deg(float(s.elevation));var blend:=baked_day_weight(elev)
 var rain:=clampf(float(s.rain),0.,1.);var legacy:=lerpf(.1,1.,float(s.daylight))*lerpf(1.,.72,rain)
 var cloud:=clampf(float(s.get("cloud_cover_pct",100.*float(s.cloud)))/100.,0.,1.);var weather:=weather_radiance(cloud,primary.light_energy,primary.light_color,env.ambient_light_energy,env.ambient_light_color)
 for e in shaders:
  var m:ShaderMaterial=e.material;m.set_shader_parameter("climate_light",legacy);m.set_shader_parameter("humidity",rain);m.set_shader_parameter("baked_day_weight",blend);m.set_shader_parameter("weather_radiance_ratio",weather)
 for e in standard:
  var m:ShaderMaterial=e.material;m.set_shader_parameter("baked_day_weight",blend);m.set_shader_parameter("weather_radiance_ratio",weather);m.set_shader_parameter("legacy_day_light",.12+.88*float(s.daylight) if e.family=="belt" else 1.)
 latest={"solar_elevation_deg":elev,"source_day_weight":blend,"night_emission_zero":blend<=0.,"actual_primary_energy":primary.light_energy,"actual_ambient_energy":env.ambient_light_energy,"actual_ambient_color":env.ambient_light_color.to_html(),"legacy_day_light":legacy,"actual_cloud_fraction":cloud,"weather_radiance_ratio":weather}
 sync_directions()
func sync_directions()->void:
 for e in standard:
  var t:Texture2D=e.source.albedo_texture
  if t!=e.texture:e.texture=t;e.material.set_shader_parameter("canopy",t)
func _process(_dt:float)->void:
 if installed:sync_directions()
func proof()->Dictionary:return {"families":counts.duplicate(true),"latest":latest.duplicate(true),"actual_material_slots":shaders.size()+standard.size(),"geometry_changed":false,"house_changed":false,"sky_changed":false}
func restore()->void:
 for e in shaders:
  var m:ShaderMaterial=e.material;m.shader=e.shader
  for u in m.shader.get_shader_uniform_list():
   if e.values.has(u.name) and e.values[u.name]!=null:m.set_shader_parameter(u.name,e.values[u.name])
 for e in standard:e.node.material_override=e.old_override
 installed=false
