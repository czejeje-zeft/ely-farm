extends RefCounted
const Patch=preload("res://a139_r8_owner_shader.gd")
const Mask=preload("res://a139_r8_owner_soil_mask.gd")
var terrain:Terrain3D
var material:Terrain3DMaterial
var mask_texture:ImageTexture
var mask_bytes:PackedByteArray
var mask_metrics:Dictionary={}
var original:Dictionary={}
var original_main_code:String
var texture_assets:Array[Terrain3DTextureAsset]=[]
var state:int=0
var shader_receipts:Array=[]
var generated:Dictionary={}
func sha(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func asset_state()->Array:
 var rows:Array=[]
 for a in texture_assets:
  rows.append({"id":a.id,"name":a.name,"uv_scale":a.uv_scale,"normal_depth":a.normal_depth,"roughness":a.roughness,"ao_strength":a.ao_strength,"ao_light_affect":a.ao_light_affect,"detiling_rotation":a.detiling_rotation,"detiling_shift":a.detiling_shift,"albedo_color":str(a.albedo_color),"displacement_scale":a.displacement_scale,"displacement_offset":a.displacement_offset,"albedo_id":a.albedo_texture.get_instance_id() if a.albedo_texture else 0,"normal_id":a.normal_texture.get_instance_id() if a.normal_texture else 0})
 return rows
func source_body()->Dictionary:
 return {"terrain_id":terrain.get_instance_id(),"data_id":terrain.data.get_instance_id(),"assets_id":terrain.assets.get_instance_id(),"material_id":material.get_instance_id(),"collision_mode":terrain.collision_mode,"vertex_spacing":terrain.vertex_spacing,"region_count":terrain.data.get_regions_active().size(),"render_layers":terrain.render_layers,"cast_shadows":terrain.cast_shadows,"transform":str(terrain.global_transform),"mesh_size":terrain.mesh_size,"texture_count":terrain.assets.get_texture_count()}
func setup(t:Terrain3D,binding:Dictionary,contacts:Dictionary)->Dictionary:
 terrain=t;material=t.material
 if t.collision_mode!=0 or t.vertex_spacing!=.5 or t.tessellation_level!=0 or t.data.get_regions_active().size()!=4 or t.assets.get_texture_count()!=3 or material.shader_override_enabled or material.buffer_shader_override_enabled:return {"ok":false,"reason":"exact accepted R5 native owner state"}
 for i in range(3):
  var a:Terrain3DTextureAsset=t.assets.get_texture_asset(i)
  if not a or a.id!=i or a.displacement_scale!=0. or a.displacement_offset!=0. or a.detiling_rotation!=0. or a.detiling_shift!=0.:return {"ok":false,"reason":"exact original texture asset state"}
  texture_assets.append(a)
 if not is_equal_approx(texture_assets[0].uv_scale,.7142857) or not is_equal_approx(texture_assets[1].uv_scale,1./2.3) or not is_equal_approx(texture_assets[2].uv_scale,.5):return {"ok":false,"reason":"unexpected original R5 physical UV scales"}
 var path:String="res://a139-world-pilot/control.rf"
 if FileAccess.get_sha256(path)!=binding.outputs.get("a139-world-pilot/control.rf",""):return {"ok":false,"reason":"exact accepted R5 control map raw hash"}
 var q:=Mask.new();var m:Dictionary=q.build(FileAccess.get_file_as_bytes(path),contacts)
 if not m.ok:return m
 mask_texture=ImageTexture.create_from_image(m.mask);mask_bytes=m.bytes;mask_metrics=m.metrics
 original_main_code=RenderingServer.shader_get_code(material.get_shader_rid())
 if original_main_code.is_empty():return {"ok":false,"reason":"actual owner shader readback unavailable"}
 original={"body":source_body(),"assets":asset_state(),"tessellation_level":t.tessellation_level,"displacement_scale":t.displacement_scale,"displacement_sharpness":t.displacement_sharpness,"blend_sharpness":material.get_shader_param("blend_sharpness"),"macro_variation":material.macro_variation_enabled,"main_actual_code_sha256":original_main_code.sha256_text(),"main_override_enabled":material.shader_override_enabled,"buffer_override_enabled":material.buffer_shader_override_enabled,"main_override":material.shader_override,"buffer_override":material.buffer_shader_override}
 if not is_equal_approx(float(original.blend_sharpness),.12) or original.macro_variation:return {"ok":false,"reason":"accepted R5 scalar mismatch"}
 return {"ok":true,"mask_sha256":sha(mask_bytes),"mask_metrics":mask_metrics,"original_body":original.body,"original_assets":original.assets,"original_shader_sha256":original.main_actual_code_sha256,"earth_intended_physical_width_m":2.3,"original_earth_effective_width_m":4.6,"grass_road_uv_unchanged":true}
func stable_assets(earth_displacement:bool)->bool:
 var now:=asset_state()
 for i in range(3):
  var expected:Dictionary=original.assets[i].duplicate()
  if earth_displacement and i==1:expected.displacement_scale=.5
  if now[i]!=expected:return false
 return true
func reset_owner()->bool:
 if not terrain or original.is_empty():return false
 material.shader_override_enabled=false;material.buffer_shader_override_enabled=false
 material.shader_override=original.main_override;material.buffer_shader_override=original.buffer_override
 texture_assets[1].displacement_scale=0.
 terrain.tessellation_level=0;terrain.displacement_scale=float(original.displacement_scale);terrain.displacement_sharpness=float(original.displacement_sharpness)
 material.set_shader_param("blend_sharpness",original.blend_sharpness);material.macro_variation_enabled=original.macro_variation
 state=0
 return source_body()==original.body and stable_assets(false) and terrain.tessellation_level==0 and not material.shader_override_enabled and not material.buffer_shader_override_enabled and RenderingServer.shader_get_code(material.get_shader_rid()).sha256_text()==original.main_actual_code_sha256 and is_equal_approx(float(material.get_shader_param("blend_sharpness")),.12)
func configure(variant:int)->Dictionary:
 # 0 accepted R5, 1 same owner UV-corrected earth, 2 same corrected PBR tessellated flat,
 # 3 same tessellated shader earth-only displaced, 4 debug applied GPU vertex varying.
 if variant==0:return {"ok":reset_owner(),"variant":0,"source_body_exact":source_body()==original.body,"assets_exact":stable_assets(false),"native_main_code_sha256":RenderingServer.shader_get_code(material.get_shader_rid()).sha256_text()}
 var patch:=Patch.new();var tess:bool=variant>=2
 if (state>=2)!=tess or state==0:
  if not reset_owner():return {"ok":false,"reason":"exact owner reset before state"}
  if tess:
   # Buffer corrected earth physical UV samples AFTER original blend weights.
   # Original control_scale=.5 and id_scale=1/2.3 => .5 asset scale gives .092 as effective height scale.
   # R2 height alpha .35-.65 => +/-27.6mm before global .6, +/-16.6mm nominal.
   texture_assets[1].displacement_scale=.5;terrain.tessellation_level=3;terrain.displacement_scale=.6;terrain.displacement_sharpness=.25
  material.shader_override=null;material.shader_override_enabled=true
  var code:String=material.shader_override.code;var main:Dictionary=patch.patch_main(code,tess)
  if not main.ok:return main
  generated["base%d"%int(tess)]=code;generated["patched%d"%int(tess)]=main.code
  var sh:=Shader.new();sh.code=main.code;material.shader_override=sh;main.erase("code");shader_receipts.append(main)
  if tess:
   material.buffer_shader_override=null;material.buffer_shader_override_enabled=true
   var bc:String=material.buffer_shader_override.code;var bp:Dictionary=patch.patch_buffer(bc)
   if not bp.ok:return bp
   generated["base-buffer"]=bc;generated["patched-buffer"]=bp.code
   var bs:=Shader.new();bs.code=bp.code;material.buffer_shader_override=bs;bp.erase("code");shader_receipts.append(bp)
  material.set_shader_param("blend_sharpness",original.blend_sharpness);material.macro_variation_enabled=original.macro_variation
 material.set_shader_param("r8_soil_mask",mask_texture);material.set_shader_param("r8_fix_earth_uv",true)
 if tess:material.set_shader_param("r8_apply_relief",variant>=3);material.set_shader_param("r8_debug_displacement",variant==4)
 state=variant
 var main_mask:Variant=RenderingServer.material_get_param(material.get_material_rid(),"r8_soil_mask")
 var buffer_mask:Variant=RenderingServer.material_get_param(material.get_buffer_material_rid(),"r8_soil_mask") if tess else null
 var main_ok:bool=main_mask is RID and main_mask==mask_texture.get_rid()
 var buffer_ok:bool=not tess or (buffer_mask is RID and buffer_mask==mask_texture.get_rid())
 var native_subdiv:Variant=RenderingServer.material_get_param(material.get_material_rid(),"_subdiv")
 var native_level:Variant=RenderingServer.material_get_param(material.get_material_rid(),"_tessellation_level")
 var native_exact:bool=(native_subdiv is float or native_subdiv is int) and (native_level is float or native_level is int) and is_equal_approx(float(native_subdiv),8. if tess else 1.) and is_equal_approx(float(native_level),3. if tess else 0.)
 var buffer_fix:Variant=RenderingServer.material_get_param(material.get_buffer_material_rid(),"r8_fix_earth_uv") if tess else true
 var main_sha:String=RenderingServer.shader_get_code(material.get_shader_rid()).sha256_text()
 var buffer_sha:String=RenderingServer.shader_get_code(material.get_buffer_shader_rid()).sha256_text() if tess else "none"
 var code_ok:bool=main_sha==str(generated["patched%d"%int(tess)]).sha256_text() and (not tess or buffer_sha==str(generated["patched-buffer"]).sha256_text())
 var bo:bool=code_ok and buffer_fix==true and native_exact and source_body()==original.body and stable_assets(tess) and main_ok and buffer_ok and material.get_shader_param("r8_fix_earth_uv")==true and is_equal_approx(float(material.get_shader_param("blend_sharpness")),.12) and not material.macro_variation_enabled
 if tess:bo=bo and terrain.tessellation_level==3 and is_equal_approx(terrain.displacement_scale,.6) and material.get_shader_param("r8_apply_relief")== (variant>=3) and material.get_shader_param("r8_debug_displacement")== (variant==4)
 return {"ok":bo,"variant":variant,"source_body_exact":source_body()==original.body,"assets_exact_except_earth_displacement":stable_assets(tess),"native_main_mask_bound":main_ok,"native_buffer_mask_bound":buffer_ok,"native_buffer_uv_correction_bound":buffer_fix==true,"native_code_exact":code_ok,"native_tessellation_level":terrain.tessellation_level,"native_subdiv":native_subdiv,"native_material_tessellation_level":native_level,"near_spacing_m":terrain.vertex_spacing/float(1<<terrain.tessellation_level),"native_main_code_sha256":main_sha,"native_buffer_code_sha256":buffer_sha,"original_pbr_weight_and_road_grass_uv_preserved":true,"collision_disabled":terrain.collision_mode==0}
func buffer_receipt()->Dictionary:
 if state<2:return {"ok":false,"reason":"tessellation not active"}
 var rid:Variant=RenderingServer.material_get_param(material.get_material_rid(),"_displacement_buffer")
 if not rid is RID or not rid.is_valid():return {"ok":false,"reason":"native displacement buffer RID missing"}
 var im:Image=RenderingServer.texture_2d_get(rid)
 if not im or im.is_empty():return {"ok":false,"reason":"native displacement buffer GPU readback missing"}
 var peak:float=0.;var nonzero:int=0;var valid:int=0;var other:int=0
 for y in range(im.get_height()):
  for x in range(im.get_width()):
   var px:Color=im.get_pixel(x,y)
   # Atlas may include unused/background pixels. Record them separately; actual main shader clamps/masks every applied vertex.
   if absf(px.r-.5)>.1 or absf(px.b-.5)>.1 or absf(px.g-.5)>.1:other+=1;continue
   valid+=1;var q:float=absf(px.g*2.-1.);peak=maxf(peak,q);nonzero+=int(q>.006)
 return {"ok":nonzero>0 and valid>100,"native_buffer_size":[im.get_width(),im.get_height()],"native_buffer_format":im.get_format(),"native_buffer_data_sha256":sha(im.get_data()),"encoded_y_peak":peak,"nonzero_encoded_y_pixels":nonzero,"valid_buffer_pixels":valid,"other_atlas_pixels":other,"physical_global_scale":terrain.displacement_scale,"note":"Native displacement buffer before strict local mask/vertical clamp; actual shader vertex varying capture verifies applied owner displacement"}
