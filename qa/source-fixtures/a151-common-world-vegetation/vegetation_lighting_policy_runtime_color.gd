extends RefCounted
# Isolated QA/adapter candidate. No automatic world traversal, no mutation of
# source resources and no global lighting setting. All callers must supply an
# exact verified source descriptor. Approximate GL appearance opt-in is QA-only.
const SCHEMA="world_light_v1"
const SOURCE_MODE="gl_source_uncompensated"
const REVIEW_MODE="gl_vegetation_appearance_v1"
const RETENTION={"foliage_v1":0.23334104631426453,"bark_v1":0.20272699650131604}
const SOURCE_PINS={
 "island_tree_01-detail.glb":"70aaaf064f107fa5268bb376b961c93c69259eb4",
 "island_tree_01-eco.glb":"c0471400e1154701acfdc0922dee5835c9042b3f",
 "island_tree_01-mid.glb":"7e1b84dffc073b0bf573204f50dccb4dc72dcafb",
 "island_tree_02-detail.glb":"925956c1a03e2de4e03a4529f4fdfd6fbbdbeb3c",
 "island_tree_02-eco.glb":"a1f0e2ba5a4a902631b0154d89721c8d6237a858",
 "island_tree_02-mid.glb":"bc6be5d44927457617030bf8bd869081e2cb2c83",
 "calathea_orbifolia_01_a-mid.glb":"a909f8cb8322bbb8d3ceec01003ca50eb92a83b7"
}
const TREE_TEXTURE_PINS={
 "a26-shared-08df798e0cadae17359d-material.jpg": "c8002c46168249d8a2df20d04608600cccd8707b",
 "a26-shared-2ca2706adc5bde6bc46f-material.jpg": "fbdef9a3b302e6837c5525f0743933181e42ce5a",
 "a26-shared-36f926fdd322ef4bdbff-normal.png": "ee16def96570cdb717af3621c29de5fc9a595a12",
 "a26-shared-3b088058cd9c8759f1ee-normal.jpg": "f46ce9c0df272545390951072deb6444c36efc1d",
 "a26-shared-52cb2c660983836249e3-material.jpg": "22f1a05fec2159e9d34ffd33debbdd6a2595ee9a",
 "a26-shared-89e20810f61423157831-material.jpg": "e3442594b333ea81d00295d2ca08904c6e0694dc",
 "a26-shared-9b80d530ea9c61a6c946-alpha.png": "8b8ac5983853521d9a17f3a68fe8303de403bda7",
 "a26-shared-a39d8291ba54adf1ca42-material.jpg": "aa783a40b5a9a1cf5a067874fe7267b993e9a1ec",
 "a26-shared-c9754d0a62cb6d97eb9b-material.jpg": "a3ab7958ef3ce7feabfc08486fef0a4e5c16bc9a",
 "a26-shared-cf4d604711d955d74a13-material.jpg": "5734802e26b00b7acd1fe37f4dd6fcfa6e10d4f2",
 "a26-shared-d93014f038fc2dfab942-normal.jpg": "2c78d1d676e4231ceb5b0548990ab5687a46f251",
 "a26-shared-e4cac77b4f35ad47ba4f-normal.jpg": "823e10eea524c26dc7d2222c0e1ecd5e637bca43"
}
var bound_world:Node
var bound_snapshot:RefCounted
var bound_receipt:Dictionary={}
var approved_card_shader_sha:String=""
func bind_world_snapshot(world:Node,snapshot:RefCounted,card_shader_sha:String="")->void:
 assert(is_instance_valid(world) and is_instance_valid(snapshot) and snapshot.has_method("receipt") and snapshot.has_method("verify_authoritative"))
 var witness:Dictionary=snapshot.receipt()
 assert(witness.schema==SCHEMA and witness.authority=="A121R2_A55_QA" and str(witness.snapshot_instance_id)==str(snapshot.get_instance_id()))
 assert(int(witness.sample_id)>0 and str(witness.fingerprint_sha256).length()==64)
 assert(snapshot.verify_authoritative(world),"Snapshot absent/stale or actual world changed")
 assert(card_shader_sha.is_empty() or card_shader_sha.length()==64)
 bound_world=world;bound_snapshot=snapshot;bound_receipt=witness.duplicate(true);approved_card_shader_sha=card_shader_sha
func verify_bound_world()->Dictionary:
 assert(is_instance_valid(bound_world) and is_instance_valid(bound_snapshot),"Must bind actual world authority before material clones")
 assert(bound_snapshot.verify_authoritative(bound_world) and bound_snapshot.receipt()==bound_receipt,"Actual authoritative world snapshot changed")
 return bound_receipt.duplicate(true)
var source_cache:Dictionary={}
var raw_texture_cache:Dictionary={}
var import_texture_cache:Dictionary={}
func git_blob_sha(raw:PackedByteArray)->String:
 var h:=HashingContext.new()
 assert(h.start(HashingContext.HASH_SHA1)==OK)
 var header:=("blob %d"%raw.size()).to_utf8_buffer()
 header.append(0)
 assert(h.update(header)==OK and h.update(raw)==OK)
 return h.finish().hex_encode()
func sha(raw:PackedByteArray)->String:
 var h:=HashingContext.new();assert(h.start(HashingContext.HASH_SHA256)==OK and h.update(raw)==OK)
 return h.finish().hex_encode()
func read_glb(path:String)->Dictionary:
 if source_cache.has(path):return source_cache[path]
 assert(path.begins_with("res://assets/generated/tree-a26/") or path.begins_with("res://assets/generated/plant-a12/"),"Asset not registered for this pilot")
 var basename:=path.get_file()
 assert(SOURCE_PINS.has(basename),"Unsupported exact source asset")
 var raw:=FileAccess.get_file_as_bytes(path)
 assert(raw.size()>=20 and raw.decode_u32(0)==0x46546c67 and raw.decode_u32(4)==2 and raw.decode_u32(8)==raw.size())
 assert(git_blob_sha(raw)==SOURCE_PINS[basename],"Exact source Git blob pin mismatch")
 var count:=raw.decode_u32(12)
 assert(raw.decode_u32(16)==0x4e4f534a and 20+count<=raw.size())
 var content:Variant=JSON.parse_string(raw.slice(20,20+count).get_string_from_utf8())
 assert(content is Dictionary and content.has("materials"))
 var result={"source":path,"source_git_blob":SOURCE_PINS[basename],"source_sha256":sha(raw),"json":content}
 source_cache[path]=result
 return result
func texture_semantic(source:Dictionary,info:Dictionary,color_space:String)->Dictionary:
 if info.is_empty():return {}
 var doc:Dictionary=source.json
 assert(info.has("index") and int(info.get("texCoord",0))==0)
 var tex:Dictionary=doc.textures[int(info.index)]
 assert(tex.has("source"),"Texture source unavailable")
 var im:Dictionary=doc.images[int(tex.source)]
 var uri:String=im.get("uri","")
 var raw_pin:=""
 if not uri.is_empty():
  var leaf:=uri.get_file();assert(uri==leaf and TREE_TEXTURE_PINS.has(leaf),"Unregistered external source image")
  var texture_path:String=source.source.get_base_dir().path_join(leaf)
  if not raw_texture_cache.has(texture_path):raw_texture_cache[texture_path]=git_blob_sha(FileAccess.get_file_as_bytes(texture_path))
  raw_pin=raw_texture_cache[texture_path];assert(raw_pin==TREE_TEXTURE_PINS[leaf],"Exact source external texture mismatch")
 return {"color_space":color_space,"source_image_index":int(tex.source),"source_uri":uri,"source_raw_git_blob":raw_pin,"source_buffer_view":im.get("bufferView",-1),"source_info":info}
func role_for(path:String,name:String)->String:
 if path.get_file()=="calathea_orbifolia_01_a-mid.glb":
  assert(name=="calathea_orbifolia_01");return "leaf"
 for family in ["island_tree_01","island_tree_02"]:
  if path.get_file().begins_with(family+"-"):
   if name==family:return "bark"
   if name==family+"_leaves":return "leaf"
   if name==family+"_branches":return "branch"
 assert(false,"Unknown source material role: "+name)
 return ""
func scalar_color(c:Array)->float:
 assert(c.size()==3 and absf(float(c[0])-float(c[1]))<1e-8 and absf(float(c[1])-float(c[2]))<1e-8,"Non-neutral dielectric F0 requires RGB BRDF; not handled by scalar policy")
 return float(c[0])
func descriptor(path:String,material_name:String,profile:String="private_courtyard_a26")->Dictionary:
 assert(profile in ["private_courtyard_a26","foreground_a113"],"Legacy A83 world leaf profile is unmigrated; not silently overwritten")
 if path.contains("/plant-a12/"):assert(profile=="foreground_a113","Exact Calathea must carry foreground A113 profile")
 else:assert(profile=="private_courtyard_a26")
 var source:=read_glb(path)
 var doc:Dictionary=source.json
 var matches:Array=[]
 for i in range(doc.materials.size()):
  if doc.materials[i].get("name","")==material_name:matches.append(i)
 assert(matches.size()==1,"Material name is not a unique exact source slot")
 var slot:int=matches[0];var s:Dictionary=doc.materials[slot]
 var p:Dictionary=s.get("pbrMetallicRoughness",{})
 var ext:Dictionary=s.get("extensions",{})
 # KHR material features outside exact scalar dielectric model must be staged,
 # not silently approximated. Texture transform lives in texture info.
 for name in ext:
  assert(name in ["KHR_materials_ior","KHR_materials_specular"],"Unmodelled source extension: "+name)
 var spec:Dictionary=ext.get("KHR_materials_specular",{})
 assert(not spec.has("specularTexture") and not spec.has("specularColorTexture"),"Source textured F0 requires a separate validated path")
 var ior:float=float(ext.get("KHR_materials_ior",{}).get("ior",1.5))
 var sf:float=float(spec.get("specularFactor",1.))
 var sc:float=scalar_color(spec.get("specularColorFactor",[1.,1.,1.]))
 var f0:=pow((ior-1.)/(ior+1.),2.)*sf*sc
 assert(ior>=1. and sf>=0. and f0>0. and f0<=.16 and absf(float(p.get("metallicFactor",1.)))<1e-8)
 assert(not s.has("emissiveTexture") and scalar_color(s.get("emissiveFactor",[0.,0.,0.]))==0.)
 var role:=role_for(path,material_name)
 var kind:="foliage_v1" if role=="leaf" else "bark_v1"
 # Existing A26 authoring rule, not claimed measured plant transmission.
 # No source transmission extension in these exact registered assets.
 var legacy_backlight:bool=role=="leaf" and path.contains("/tree-a26/")
 return {"world_rule":SCHEMA,"class_rule":kind,"role":role,"source_asset":path,"source_git_blob":source.source_git_blob,"source_sha256":source.source_sha256,"source_slot":slot,"source_material_name":material_name,"source_profile":profile,
 "source_ior":ior,"source_specular_factor":sf,"source_specular_color_scalar":sc,"source_f0":f0,
 "base_color_factor":p.get("baseColorFactor",[1.,1.,1.,1.]),"roughness_factor":float(p.get("roughnessFactor",1.)),"normal_depth":float(s.get("normalTexture",{}).get("scale",1.)),
 "metallic_factor":0.,"alpha_mode":s.get("alphaMode","OPAQUE"),"alpha_cutoff":float(s.get("alphaCutoff",.5)),"double_sided":bool(s.get("doubleSided",false)),
 "albedo":texture_semantic(source,p.get("baseColorTexture",{}),"sRGB"),"normal":texture_semantic(source,s.get("normalTexture",{}),"linear"),"orm":texture_semantic(source,p.get("metallicRoughnessTexture",{}),"linear"),"ao":texture_semantic(source,s.get("occlusionTexture",{}),"linear"),
 "ao_strength":float(s.get("occlusionTexture",{}).get("strength",1.)),"leaf_backlight_provenance":"legacy_a26_class_not_measured" if legacy_backlight else "no_source_transmission",
 "leaf_backlight":[.12,.20,.09] if legacy_backlight else [0.,0.,0.],"emission":0.}
func effective_f0(d:Dictionary,mode:String=SOURCE_MODE)->float:
 assert(d.world_rule==SCHEMA and RETENTION.has(d.class_rule))
 assert(mode in [SOURCE_MODE,REVIEW_MODE])
 if mode==REVIEW_MODE:
  assert(RenderingServer.get_current_rendering_method()=="gl_compatibility","GL appearance approximation prohibited outside GL")
 # Optional appearance compensation is display-energy reference, NOT physical F0.
 # Source source_f0 remains immutable in descriptor; direct GGX stays nonzero.
 return float(d.source_f0)*(float(RETENTION[d.class_rule]) if mode==REVIEW_MODE else 1.)
func effective_spec(d:Dictionary,mode:String=SOURCE_MODE)->float:
 return sqrt(effective_f0(d,mode)/.16)
func near_receipt(d:Dictionary,mode:String)->Dictionary:
 return {"schema":SCHEMA,"class":d.class_rule,"role":d.role,"source":d.duplicate(true),"mode":mode,"source_f0":d.source_f0,"effective_f0":effective_f0(d,mode),"effective_specular":effective_spec(d,mode),
 "source_brdf_exact":mode==SOURCE_MODE,"gl_visual_transfer_exact":false,"approximation_only":mode==REVIEW_MODE,"source_color_modified":false,"emission":0.}
func verify_map_binding(texture:Texture2D,semantic:Dictionary,source:Dictionary,kind:String)->Dictionary:
 assert(texture and not semantic.is_empty())
 var expected:String=semantic.source_uri.get_file()
 if expected.is_empty():
  assert(source.source_asset.get_file()=="calathea_orbifolia_01_a-mid.glb","Unknown embedded texture source")
  expected={"albedo":"calathea_orbifolia_01_a-mid_calathea_orbifolia_01_diff.png","normal":"calathea_orbifolia_01_a-mid_calathea_orbifolia_01_nor_gl.jpg","orm":"calathea_orbifolia_01_a-mid_calathea_orbifolia_01_rough.jpg"}[kind]
 assert(texture.resource_path.get_file()==expected,"Native material map path differs from exact source slot")
 var id:=str(texture.get_instance_id())
 if not import_texture_cache.has(id):
  var img:=texture.get_image();assert(img and not img.is_empty())
  import_texture_cache[id]={"path":texture.resource_path,"sha256_imported_image":sha(img.get_data()),"format":img.get_format(),"mips":img.get_mipmap_count()}
 assert(import_texture_cache[id].path==texture.resource_path)
 return import_texture_cache[id]
func verify_uv(original:StandardMaterial3D,sem:Dictionary)->void:
 if sem.is_empty():return
 var transform:Dictionary=sem.source_info.get("extensions",{}).get("KHR_texture_transform",{})
 assert(float(transform.get("rotation",0.))==0. and int(transform.get("texCoord",0))==0)
 var scale:Array=transform.get("scale",[1.,1.]);var offset:Array=transform.get("offset",[0.,0.])
 assert(Vector2(original.uv1_scale.x,original.uv1_scale.y).distance_to(Vector2(scale[0],scale[1]))<.00001)
 assert(Vector2(original.uv1_offset.x,original.uv1_offset.y).distance_to(Vector2(offset[0],offset[1]))<.00001)
func near_material(original:StandardMaterial3D,d:Dictionary,mode:String=SOURCE_MODE)->StandardMaterial3D:
 var world_receipt:=verify_bound_world()
 assert(original and original.resource_name==d.source_material_name)
 assert(original.albedo_texture and original.normal_enabled and original.normal_texture and original.roughness_texture)
 assert(not original.emission_enabled and original.metallic==0. and original.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED)
 assert(absf(original.normal_scale-float(d.normal_depth))<1e-5 and absf(original.roughness-float(d.roughness_factor))<1e-5)
 assert(not original.uv1_triplanar and original.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN)
 assert(original.metallic_texture==null or original.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE)
 assert(original.ao_enabled==not d.ao.is_empty(),"AO source/runtime semantic mismatch; HOLD instead of correcting blindly")
 if original.ao_enabled:
  assert(original.ao_texture and original.ao_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_RED)
  # Current StandardMaterial3D AO light-affect is not glTF strength; no nondefault source strength accepted until validated.
  assert(absf(float(d.ao_strength)-1.)<1e-6,"Nondefault source AO strength requires separate verified mapping")
 assert(original.cull_mode==BaseMaterial3D.CULL_DISABLED if d.double_sided else original.cull_mode==BaseMaterial3D.CULL_BACK)
 if d.alpha_mode=="MASK":assert(original.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and absf(original.alpha_scissor_threshold-float(d.alpha_cutoff))<1e-5)
 else:assert(d.alpha_mode=="OPAQUE" and original.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED)
 var c:Array=d.base_color_factor
 assert(c.size()==4 and original.albedo_color.is_equal_approx(Color(float(c[0]),float(c[1]),float(c[2]),float(c[3]))),"Source albedo factor mismatch")
 var want:Array=d.leaf_backlight
 var expected:=Color(want[0],want[1],want[2],1.)
 assert((original.backlight_enabled and original.backlight.is_equal_approx(expected)) if d.leaf_backlight_provenance=="legacy_a26_class_not_measured" else not original.backlight_enabled)
 # Texture resource identities and ALL other render settings are preserved.
 var clone:=original.duplicate() as StandardMaterial3D
 clone.metallic_specular=effective_spec(d,mode)
 var receipt:=near_receipt(d,mode)
 receipt["world_snapshot"]=world_receipt
 var imported:Dictionary={}
 for sem in [d.albedo,d.normal,d.orm,d.ao]:verify_uv(original,sem)
 imported["albedo"]=verify_map_binding(original.albedo_texture,d.albedo,d,"albedo")
 imported["normal"]=verify_map_binding(original.normal_texture,d.normal,d,"normal")
 imported["roughness"]=verify_map_binding(original.roughness_texture,d.orm,d,"orm")
 if original.metallic_texture:imported["metallic"]=verify_map_binding(original.metallic_texture,d.orm,d,"orm")
 if original.ao_enabled:imported["ao"]=verify_map_binding(original.ao_texture,d.ao,d,"ao")
 receipt["native_imported_maps"]=imported
 clone.set_meta("world_light_policy",receipt)
 return clone
func card_parameters(slots:Dictionary,mode:String=SOURCE_MODE)->Dictionary:
 # Card weights are the original source bark, leaf, branch coverage. Interpolate
 # effective F0, not Godot's sqrt-control. Card shader is physically relit:
 # same world lights/shadows/fog, no prebaked emission/weather multiplier.
 for role in ["bark","leaf","branch"]:assert(slots.has(role) and slots[role].role==role)
 var b:Dictionary=slots.bark;var l:Dictionary=slots.leaf;var t:Dictionary=slots.branch
 assert(b.source_asset==l.source_asset and l.source_asset==t.source_asset)
 var bc:Array=l.leaf_backlight
 return {"source_f0":Vector3(b.source_f0,l.source_f0,t.source_f0),
 "effective_f0":Vector3(effective_f0(b,mode),effective_f0(l,mode),effective_f0(t,mode)),
 "leaf_backlight":Color(bc[0],bc[1],bc[2],1.),"roughness_scale":Vector3.ONE,
 "mode":mode,"schema":SCHEMA,"source":b.source_asset,"source_git_blob":b.source_git_blob,"emission":0.}
func card_material(original:ShaderMaterial,slots:Dictionary,mode:String=SOURCE_MODE)->ShaderMaterial:
 var world_receipt:=verify_bound_world()
 assert(original and original.shader and approved_card_shader_sha.length()==64)
 assert(not original.shader.resource_path.is_empty() and FileAccess.get_sha256(original.shader.resource_path)==approved_card_shader_sha,"Far card shader source must be exact reviewed shader")
 var names:Array=[]
 for u in original.shader.get_shader_uniform_list():names.append(u.name)
 for k in ["reflectance","view_relative_normal","physical_roughness","material_weights","source_f0","effective_f0","roughness_scale","leaf_backlight"]:
  assert(k in names,"Card shader does not consume shared policy: "+k)
 assert(not "render_mode unshaded" in original.shader.code and not "EMISSION=" in original.shader.code.replace(" ","").replace("\n",""))
 var p:=card_parameters(slots,mode)
 var q:=original.duplicate() as ShaderMaterial
 # Godot vec3:source_color is a TYPE_COLOR property; Vector3 is not valid.
 # Match StandardMaterial3D.backlight Color with the same original sRGB values.
 var uniform_types:Dictionary={}
 for u in q.shader.get_shader_uniform_list():uniform_types[u.name]=int(u.type)
 assert(uniform_types.get("leaf_backlight",-1)==TYPE_COLOR and p.leaf_backlight is Color,"Far leaf backlight must be source Color, not Vector3")
 for k in ["source_f0","effective_f0","roughness_scale","leaf_backlight"]:q.set_shader_parameter(k,p[k])
 assert(q.get_shader_parameter("leaf_backlight") is Color and q.get_shader_parameter("leaf_backlight")==p.leaf_backlight,"Far leaf backlight runtime type/value mismatch")
 p["world_snapshot"]=world_receipt
 q.set_meta("world_light_policy",p)
 return q
