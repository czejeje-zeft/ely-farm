extends RefCounted
const SkyReference=preload("res://window_material_s28.gd")
const Reflection=preload("res://local_reflection_s29.gd")
const SkyShader=preload("res://window_glass_s28.gdshader")
const LocalShader=preload("res://window_glass_local_s29.gdshader")
var source:RefCounted
var sky_refs:=SkyReference.new()
var local:=Reflection.new()
var sky_glass:ShaderMaterial
var local_glass:ShaderMaterial
var variant:int=0
var ready:bool=false
func selected()->Material:return sky_glass if variant==1 else (local_glass if variant==2 else null)
func install(w:Node,r:RefCounted)->bool:
 source=r
 if not r.verify() or not sky_refs.bind_sky(w.climate_director.sky_shader) or not local.install_actual(w,r):return false
 sky_glass=ShaderMaterial.new();sky_glass.shader=SkyShader
 local_glass=ShaderMaterial.new();local_glass.shader=LocalShader
 for m in [sky_glass,local_glass]:
  m.render_priority=r.glass.render_priority;m.set_shader_parameter("source_tint",r.glass.albedo_color)
  for k in SkyReference.SkyMap:m.set_shader_parameter(k,sky_refs.sky.get_shader_parameter(SkyReference.SkyMap[k]))
 local_glass.set_shader_parameter("local_planar",local.vp.get_texture())
 ready=true;return verify()
func verify()->bool:
 if not ready or not local.verify() or not source.verify_source_for_s28(selected()) or not is_instance_valid(sky_glass) or not is_instance_valid(local_glass):return false
 if sky_glass.shader!=SkyShader or local_glass.shader!=LocalShader or local_glass.get_shader_parameter("local_planar")!=local.vp.get_texture():return false
 if not LocalShader.code.contains("render_mode unshaded, cull_back, blend_mix, shadows_disabled;"):return false
 for m in [sky_glass,local_glass]:
  if m.get_shader_parameter("source_tint")!=source.glass.albedo_color:return false
  for k in SkyReference.SkyMap:
   if m.get_shader_parameter(k)!=sky_refs.sky.get_shader_parameter(SkyReference.SkyMap[k]):return false
 return true
func select_variant(value:int)->bool:
 if value<0 or value>2 or not verify():return false
 variant=value
 for row in source.panes:row.node.material_override=selected() if selected() else row.override
 return verify()
func rebase_source_visibility()->bool:
 return variant==0 and local.rebase_source_visibility() and verify()
func capture_local(cam:Camera3D)->Dictionary:return local.sync(cam) if verify() else {}
func local_image()->Image:return local.vp.get_texture().get_image()
func receipt()->Dictionary:
 return {"variant":variant,"single_face":true,"only_exact_two_panes":true,"source_white_facade_still_verified":verify(),"partial_reflection":true,"source_sky":sky_refs.source_sky,"local_geometry":local.receipt(),"no_new_probe":true,"visual_acceptance":false}
