extends RefCounted
## Narrow visual-only binding for actual R5 hydrography surfaces. Use only
## explicit QA/candidate; original materials, geometry, gameplay untouched.
const SHA={"estate_water_trial.gdshader":"e036c60bbd6f54a85b38decf4ff40f05c61e98f90b403a0a3ad10496920cad86","estate_water_a52.gdshader":"77afc118c2e40b041cf5963d42894d39dcd879177a37f21d3f106eddd8625ec2","pond_a45.gdshader":"655466baae4f303080f9ee585f5bbcbc29e6d2d6d3a1affecca3fafe78b5d378"}
const TARGET:int=5
const RIVER_CANDIDATE:String="res://a145_water_trial_candidate.gdshader"
const RIVER_CANDIDATE_SHA:String="47ba7f98a73f1e85bb20c67eacab786880d4c6bc89ac671b8f24697dd92d7ac1"
const SKY_SHA="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f"
const DITCH=[[1.,1.,398.,2.],[1.,247.,398.,2.],[1.,3.,2.,244.],[397.,3.,2.,117.],[397.,126.,2.,121.],[427.,-500.,20.,1250.]]
const PONDS=[[290.,202.,12.,10.],[330.,203.,10.,8.]]
const TEX={"photo_clear":"res://assets/generated/sky-a121r2/qwantani_noon_diffuse_repaired.hdr","photo_sparse":"res://assets/generated/sky-a121r2/kloofendal_48d_partly_cloudy_puresky.hdr","clear_panorama":"res://assets/generated/sky-a54/kloppenheim_03_puresky.hdr","cloudy_panorama":"res://assets/generated/sky-a54/overcast_soil_puresky.hdr"}
const TEX_RAW={"clear_panorama":"f906a7334e5d57007fa5516bd141df2ada8fdc3d2ba0c8bdf445d64f1bbb010a","cloudy_panorama":"5414e1ac0c35e451d28595b2a2cba05e2ca301fdeb755b0a469408443093dafc","photo_clear":"83823110b04bd1b5c201400bd84a20cd0b77cb9964ffc72c83be40215b3b6009","photo_sparse":"5244534e9cf5b606f2ff513aa00ddb161b0a4826ffd88a0d3bd03ac29247d198"}
const SKY_MAP={"a145_photo_clear":"photo_clear","a145_photo_sparse":"photo_sparse","a145_cloudy":"cloudy_panorama","a145_cloud":"cloud_mix","a145_daylight":"daylight","a145_twilight":"twilight","a145_rain":"rain_amount","a145_irradiance":"sky_irradiance_ratio","a145_solar_anchor":"solar_anchor_u","a145_drift":"cloud_drift_u","a145_solar_direction":"solar_direction","a145_disk_visibility":"solar_disk_visibility"}
var geometry:Node
var sky:ShaderMaterial
var nodes:Array[MeshInstance3D]=[]
var source_mats:Array[ShaderMaterial]=[]
var candidate_mat:ShaderMaterial
var source_stamps:Array[Dictionary]=[]
var verified_checkpoints:Array=[]
var rows:Array=[]
var installed:bool=false
var active:bool=false
func fail(tag:String,details:Variant)->Dictionary:
 print("W146_BIND_REJECT_DETAIL ",tag," ",str(details))
 return {}
func no_planar_default(shader:Shader,values:Dictionary)->bool:
 # Godot4.8 getter returns null on an unset uniform, even with shader default false.
 # Exact source shader hash AND explicit false declaration and no planar resource
 # are required. Do not alter the unset value or enable any reflection viewport.
 if shader.code.find("uniform bool has_planar=false;")<0 or not values.has("has_planar") or not values.has("planar"):return false
 var stored:Variant=values["has_planar"]
 return (stored==null or (stored is bool and stored==false)) and values["planar"]==null
func same_source_uniform(key:String,original:Dictionary,installed:Dictionary,source_shader:Shader,candidate_shader:Shader)->bool:
 # R2 actual native receipt: null source -> explicit false after shader
 # duplicate/assignment. Exact absence and both false declarations verified.
 if not original.has(key) or not installed.has(key):return false
 if key=="has_planar":
  return no_planar_default(source_shader,original) and no_planar_default(candidate_shader,installed)
 return installed[key]==original[key]
func tex_receipt(t:Texture2D)->Dictionary:
 var p:String=t.resource_path
 var im:Image=t.get_image()
 if not im or im.is_empty():return fail("texture-readback",t.resource_path)
 var bytes:PackedByteArray=im.get_data()
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes)
 return {"path":p,"size":[im.get_width(),im.get_height()],"format":im.get_format(),"mips":im.get_mipmap_count(),"image_data_sha256":h.finish().hex_encode(),"bytes":bytes.size(),"raw_source_sha256":FileAccess.get_sha256(p) if p.begins_with("res://") and FileAccess.file_exists(p) else ""}
func params(m:ShaderMaterial)->Dictionary:
 var out:Dictionary={}
 for item in m.shader.get_shader_uniform_list():out[item.name]=m.get_shader_parameter(item.name)
 return out
func rect_ok(n:MeshInstance3D,r:Array,pond:bool,index:int)->bool:
 if not n.mesh is PlaneMesh or n.layers!=(1<<19) or n.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not n.is_visible_in_tree():return false
 var x:float=r[0];var z:float=r[1];var w:float=r[2];var d:float=r[3]
 var along_z:bool=d>w
 var lip:float=.315 if pond else ((2.5 if index==5 else .65)*(.46/(1.39 if index==5 else .89)))
 var size:Vector2=Vector2(w-2.*lip,d-2.*lip) if pond else (Vector2(w-2.*lip,d) if along_z else Vector2(w,d-2.*lip))
 var center:Vector3=Vector3(x+w*.5-200.,-.18 if pond else -.42,z+d*.5-125.)
 return (n.mesh as PlaneMesh).size.distance_to(size)<.0001 and n.global_position.distance_to(center)<.0001 and n.global_basis.is_equal_approx(Basis.IDENTITY)
func bank_rect(n:MeshInstance3D,r:Array,physical:bool)->Dictionary:
 if not n or not n.mesh or n.layers!=(1<<18):return fail("bank-owner-layer",[str(n),n.layers if n else -1,r])
 var box:AABB=n.global_transform*n.get_aabb()
 var planar_pos:=Vector2(box.position.x+200.,box.position.z+125.)
 var planar_size:=Vector2(box.size.x,box.size.z)
 if planar_pos.distance_to(Vector2(r[0],r[1]))>.0002 or planar_size.distance_to(Vector2(r[2],r[3]))>.0002:return fail("bank-bounds",[r,str(planar_pos),str(planar_size)])
 var bodies:int=0
 for c in n.find_children("*","CollisionShape3D",true,false):
  if not (c as CollisionShape3D).disabled:bodies+=1
 if bodies!=(1 if physical else 0):return fail("bank-collision-count",[r,bodies,physical])
 return {"path":str(n.get_path()),"mesh_id":n.mesh.get_instance_id(),"plan_bounds":[planar_pos.x,planar_pos.y,planar_size.x,planar_size.y],"collision_shapes":bodies}
func bind(g:Node,director:Node)->Dictionary:
 if installed or not is_instance_valid(g) or not is_instance_valid(director):return fail("binder-state",[installed,str(g),str(director)])
 geometry=g
 sky=director.get("sky_shader") as ShaderMaterial
 if not sky or sky.shader.code.sha256_text()!=SKY_SHA:return fail("sky-shader",[str(sky),sky.shader.code.sha256_text() if sky else "",SKY_SHA])
 var hydro:Node=g.get("hydrography")
 if not is_instance_valid(hydro) or hydro.get("reflection_on")!=false or hydro.get("bank_colliders")!=5 or hydro.get("surface_count")!=6:return fail("hydrography",[str(hydro),hydro.get("reflection_on") if hydro else null,hydro.get("bank_colliders") if hydro else null,hydro.get("surface_count") if hydro else null])
 var hm:Variant=hydro.get("water_materials")
 var ponds:Variant=g.get("pond_meshes")
 if not hm is Array or hm.size()!=6 or not ponds is Array or ponds.size()!=2:return fail("water-owner-count",[str(hm),str(ponds)])
 var banks:Array=[]
 var hydro_banks:Array[MeshInstance3D]=[]
 for child in hydro.get_children():
  if child is MeshInstance3D:hydro_banks.append(child)
 if hydro_banks.size()!=6:return fail("hydro-bank-count",hydro_banks.size())
 for i in range(6):
  var row:Dictionary=bank_rect(hydro_banks[i],DITCH[i],i<5)
  if row.is_empty():return fail("bank-row",i)
  banks.append(row)
 var pond_banks:Variant=g.get("pond_banks")
 if not pond_banks is Array or pond_banks.size()!=2:return fail("pond-bank-count",str(pond_banks))
 for i in range(2):
  var row:Dictionary=bank_rect(pond_banks[i],PONDS[i],true)
  if row.is_empty():return fail("bank-row",i)
  banks.append(row)
 var skydata:Dictionary={}
 for key in TEX:
  var t:Texture2D=sky.get_shader_parameter(key) as Texture2D
  if not t or t.resource_path!=TEX[key]:return fail("sky-donor-path",[key,t.resource_path if t else "",TEX[key]])
  var receipt:Dictionary=tex_receipt(t)
  if receipt.is_empty() or receipt.raw_source_sha256!=TEX_RAW[key] or receipt.size!=[2048,1024]:return fail("sky-donor-readback",[key,receipt,TEX_RAW[key]])
  skydata[key]=receipt
 var wave:Texture2D=hydro.get("wave_texture") as Texture2D
 var flow:Texture2D=hydro.get("flow_texture") as Texture2D
 if not wave or not flow:return fail("wave-flow-owner",[str(wave),str(flow)])
 var wd:Dictionary=tex_receipt(wave);var fd:Dictionary=tex_receipt(flow)
 if wd.is_empty() or fd.is_empty() or wd.size!=[256,256] or fd.size!=[128,128]:return fail("wave-flow-readback",[wd,fd])
 for i in range(8):
  var pond:bool=i>=6
  var mat:ShaderMaterial
  var n:MeshInstance3D
  if pond:
   n=ponds[i-6] as MeshInstance3D
   mat=n.material_override as ShaderMaterial if n else null
  else:
   mat=hm[i] as ShaderMaterial
   for candidate in g.find_children("*","MeshInstance3D",true,false):
    var mi:MeshInstance3D=candidate as MeshInstance3D
    if mi.material_override==mat:
     if n:return fail("duplicate-material-owner",[i,str(n.get_path()),str(mi.get_path())])
     n=mi
  if not mat or not n or nodes.has(n):return fail("surface-owner",[i,str(mat),str(n),nodes.has(n)])
  var expected:String="pond_a45.gdshader" if pond else ("estate_water_a52.gdshader" if i in [0,2] else "estate_water_trial.gdshader")
  if mat.shader.resource_path!="res://"+expected or mat.shader.code.sha256_text()!=SHA[expected]:return fail("source-water-shader",[i,expected,mat.shader.resource_path,mat.shader.code.sha256_text()])
  if not rect_ok(n,PONDS[i-6] if pond else DITCH[i],pond,i):return fail("water-plane-contract",[i,str(n.get_path()),str(n.mesh),str(n.global_transform),n.layers,n.cast_shadow,n.is_visible_in_tree(),str((n.mesh as PlaneMesh).size) if n.mesh is PlaneMesh else "not plane"])
  var original:Dictionary=params(mat)
  if original.get("waves")!=wave or original.get("flow_map")!=flow or original.get("panorama")!=sky.get_shader_parameter("clear_panorama"):return fail("source-water-texture-identity",[i,str(original.get("waves")),str(wave),str(original.get("flow_map")),str(flow),str(original.get("panorama")),str(sky.get_shader_parameter("clear_panorama"))])
  if not no_planar_default(mat.shader,original):return fail("source-water-planar-default",[i,str(original.get("has_planar")),str(original.get("planar"))])
  print("W145_SOURCE_NO_PLANAR_DEFAULT ",i," stored=",str(original["has_planar"])," declared_false=true planar_resource_absent=true")
  var preserved:Dictionary={}
  for key in original:preserved[key]=str(original[key]) if original[key] is Resource else original[key]
  nodes.append(n);source_mats.append(mat)
  source_stamps.append(material_stamp(mat))
  var row:Dictionary={"id":i,"family":expected,"path":str(n.get_path()),"mesh_id":n.mesh.get_instance_id(),"size":str((n.mesh as PlaneMesh).size),"position":str(n.global_position),"plan_rect":PONDS[i-6] if pond else DITCH[i],"surface_layer":n.layers,"shadow_mode":n.cast_shadow,"source_sha256":SHA[expected],"candidate_sha256":"","all_source_uniforms_preserved":true,"source_uniforms":preserved,"priority":mat.render_priority,"candidate_installed":false,"non_target_untouched":i!=TARGET}
  if i==TARGET:
   # Only river is duplicated. No candidate resource allocated for other seven.
   if expected!="estate_water_trial.gdshader" or candidate_mat:return fail("river-only-unique-target",[i,expected])
   var alternate:ShaderMaterial=mat.duplicate() as ShaderMaterial
   alternate.shader=load(RIVER_CANDIDATE) as Shader
   if not alternate.shader or alternate.shader.code.sha256_text()!=RIVER_CANDIDATE_SHA:return fail("river-candidate-shader",[i,RIVER_CANDIDATE])
   for key in original:
    if original[key]!=null:alternate.set_shader_parameter(key,original[key])
   if alternate.render_priority!=mat.render_priority:return fail("candidate-render-priority",[i,alternate.render_priority,mat.render_priority])
   var installed_params:Dictionary=params(alternate)
   if not no_planar_default(alternate.shader,installed_params):return fail("candidate-water-planar-default",[i,str(installed_params.get("has_planar")),str(installed_params.get("planar"))])
   for key in original:
    if not same_source_uniform(key,original,installed_params,mat.shader,alternate.shader):return fail("candidate-source-uniform-parity",[i,key,str(original[key]),str(installed_params.get(key))])
   candidate_mat=alternate
   row["candidate_installed"]=true;row["candidate_sha256"]=alternate.shader.code.sha256_text()
   print("W146_RIVER_ONLY_TARGET_EXACT ",i," source=",str(original["has_planar"])," candidate=",str(installed_params["has_planar"]))
  rows.append(row)
 installed=true
 if not candidate_mat or not sync() or not non_target_exact("bind-complete"):installed=false;return fail("candidate-sky-sync-or-source-integrity",str(sky))
 return {"target_owner_id":TARGET,"only_river_candidate":true,"non_target_source_materials":7,"source_owner_count":8,"source_bank_bounds":banks,"source_sky_shader_sha256":SKY_SHA,"rows":rows,"shared_wave":wd,"shared_flow":fd,"sky_textures":skydata,"physical_dimensions_preserved":true,"no_new_probe":true,"no_new_planar":true,"sky_only_not_scene_reflection":true,"visual_acceptance":false}
func sync()->bool:
 if not installed or not is_instance_valid(sky) or sky.shader.code.sha256_text()!=SKY_SHA:return false
 for key in SKY_MAP:
  var value:Variant=sky.get_shader_parameter(SKY_MAP[key])
  if value==null:
   fail("source-sky-unset-uniform",[key,SKY_MAP[key]]);return false
  candidate_mat.set_shader_parameter(key,value)
 return true
func material_stamp(mat:ShaderMaterial)->Dictionary:
 return {"instance":mat.get_instance_id(),"shader":mat.shader,"shader_path":mat.shader.resource_path,"shader_code_sha256":mat.shader.code.sha256_text(),"material_path":mat.resource_path,"render_priority":mat.render_priority,"params":params(mat)}
func non_target_exact(tag:String)->bool:
 if nodes.size()!=8 or source_mats.size()!=8 or source_stamps.size()!=8:return false
 for i in range(8):
  # All original materials, including river while overridden, must be unchanged.
  if not is_instance_valid(nodes[i]) or not is_instance_valid(source_mats[i]) or material_stamp(source_mats[i])!=source_stamps[i]:
   fail("original-material-mutated",[i,tag]);return false
  if i!=TARGET and nodes[i].material_override!=source_mats[i]:
   fail("non-target-owner-mutated",[i,tag]);return false
 verified_checkpoints.append(tag)
 print("W146_SEVEN_NON_TARGET_MATERIALS_EXACT ",tag)
 return true
func enable(on:bool)->bool:
 if not installed or not candidate_mat or not non_target_exact("before-switch "+str(on)):return false
 if on and not sync():return false
 if nodes[TARGET].material_override!=(candidate_mat if active else source_mats[TARGET]):return false
 # The only material_override assignment in the binder.
 nodes[TARGET].material_override=candidate_mat if on else source_mats[TARGET]
 active=on
 return non_target_exact("after-switch "+str(on))
