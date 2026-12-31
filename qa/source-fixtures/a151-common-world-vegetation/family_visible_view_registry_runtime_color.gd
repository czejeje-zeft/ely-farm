extends RefCounted
# QA-only visible view registry for both exact A26 source families.
# Native renderer resource usage still requires actual hardware profiling.
const WORLD_RULE: String="world_light_v1"
const LEAF_RULE: String="foliage_v1"
const WOOD_RULE: String="bark_v1"
const FAMILY_IDS: Array[String]=["island_tree_01","island_tree_02"]
const CARD_PREFIX: String="res://assets/generated/tree-a26-family-qa/"
const LEGACY_PREFIX: String="res://assets/generated/tree-a26/"
const VIEW_DATA_BYTES:int=6990505
const VIEW_ALBEDO_BYTES:int=1398128
const VIEW_PAYLOAD_BYTES:int=8388633
var source_manifest:Dictionary={}
var payload_manifests:Dictionary={}
var accepted_policy:Dictionary={}
var bound_world:Dictionary={}
var policy:RefCounted
var shader:Shader
var budget:int=0
var payload_resident:int=0
var peak_payload:int=0
var cache:Dictionary={}
var owners:Dictionary={}
var held:Array[Dictionary]=[]
func configure(p:RefCounted,sh:Shader,src:Dictionary,payloads:Dictionary,approval:Dictionary,byte_cap:int)->void:
 assert(owners.is_empty() and cache.is_empty() and byte_cap>=VIEW_PAYLOAD_BYTES)
 assert(src.schema==WORLD_RULE and src.families.size()==2)
 assert(approval.get("isolated_review_authorized",false) and not approval.get("production_accepted",true) and approval.get("schema","")==WORLD_RULE and str(approval.get("external_review_sha256","")).length()==64)
 var approved_file:String=approval.get("external_review_path","")
 assert(FileAccess.file_exists(approved_file) and FileAccess.get_sha256(approved_file)==approval.external_review_sha256)
 var root_review:Variant=JSON.parse_string(FileAccess.get_file_as_string(approved_file))
 assert(approval.get("runtime_color_review_status", "")=="AUTHORIZED_ISOLATED_COLOR_DIAGNOSTIC" and root_review.get("runtime_color_review_status", "")==approval.runtime_color_review_status,"Held typed runtime review not authorized")
 assert(root_review is Dictionary)
 for field in ["schema","renderer","mode","families","policy_source_sha256","payload_generation_policy_sha256","shader_sha256","source_manifest_sha256","payload_manifest_sha256","isolated_review_authorized","production_accepted"]:
  assert(root_review.has(field) and root_review[field]==approval[field],"External root review identity mismatch "+field)
 var src_path:String=approval.get("source_manifest_path","")
 assert(FileAccess.file_exists(src_path) and FileAccess.get_sha256(src_path)==approval.source_manifest_sha256 and JSON.parse_string(FileAccess.get_file_as_string(src_path))==src)
 assert(str(approval.get("policy_source_sha256","")).length()==64 and str(approval.get("shader_sha256","")).length()==64)
 assert(approval.get("payload_generation_policy_sha256","")=="ce946cf533517087508e862ed0b25d56e8e6b3a553d0a3bea7d7ba378eba4bf1")
 assert(FileAccess.get_sha256("res://vegetation_lighting_policy.gd")==approval.payload_generation_policy_sha256,"Original frozen payload generation policy identity changed")
 assert(FileAccess.get_sha256(sh.resource_path)==approval.shader_sha256)
 var policy_script:Script=p.get_script()
 assert(policy_script and policy_script.resource_path=="res://vegetation_lighting_policy_runtime_color.gd" and FileAccess.get_sha256(policy_script.resource_path)==approval.policy_source_sha256)
 for family in payloads:
  assert(family in FAMILY_IDS and payloads[family].family==family)
  var payload_path:String=approval.payload_manifest_paths[family]
  assert(FileAccess.file_exists(payload_path) and FileAccess.get_sha256(payload_path)==approval.payload_manifest_sha256[family] and JSON.parse_string(FileAccess.get_file_as_string(payload_path))==payloads[family])
  assert(payloads[family].schema==WORLD_RULE and payloads[family].policy_source_sha256==approval.payload_generation_policy_sha256)
  assert(payloads[family].source_alpha_native_all_mips and payloads[family].views.size()==4 and payloads[family].source_pin==src.source_pins[family+"-eco.glb"].sha256)
  assert(payloads[family].mode=="lossless_source_data")
 assert(str(approval.get("renderer",""))==RenderingServer.get_current_rendering_method())
 assert(str(approval.get("mode","")) in ["gl_source_uncompensated","gl_vegetation_appearance_v1"])
 if approval.mode=="gl_vegetation_appearance_v1":assert(approval.renderer=="gl_compatibility" and approval.get("qa_approximation_explicit",false))
 policy=p;shader=sh;source_manifest=src;payload_manifests=payloads;accepted_policy=approval;budget=byte_cap
 bound_world=policy.verify_bound_world()
 assert(not bound_world.is_empty() and bound_world.get("authority","")=="A121R2_A55_QA")
func intact_path(path:String,d:Dictionary)->bool:
 return FileAccess.file_exists(path) and FileAccess.get_sha256(path)==d.sha256 and FileAccess.get_file_as_bytes(path).size()==int(d.bytes)
func native_alpha_equal(old:Texture2D,new:Texture2D)->bool:
 var source_a:=old.get_image()
 var source_b:=new.get_image()
 if not source_a or not source_b or source_a.get_width()!=1024 or source_b.get_width()!=1024 or source_a.get_height()!=1024 or source_b.get_height()!=1024 or source_a.get_mipmap_count()!=10 or source_b.get_mipmap_count()!=10:return false
 # Headless and other backends may return shared backing Image objects. Decode only detached copies.
 var a:=source_a.duplicate() as Image
 var b:=source_b.duplicate() as Image
 assert(a and b and a!=source_a and b!=source_b)
 if a.is_compressed() and a.decompress()!=OK:return false
 if b.is_compressed() and b.decompress()!=OK:return false
 a.convert(Image.FORMAT_RGBA8);b.convert(Image.FORMAT_RGBA8)
 var aa:=a.get_data();var bb:=b.get_data()
 if aa.size()!=bb.size():return false
 for j in range(3,aa.size(),4):
  if aa[j]!=bb[j]:return false
 return true
func acquire(family:String,view:int)->String:
 assert(family in FAMILY_IDS and view>=0 and view<4)
 if not payload_manifests.has(family):return ""
 var m:Dictionary=payload_manifests[family].views[view]
 assert(int(m.view)==view and int(m.payload_bytes)==VIEW_PAYLOAD_BYTES)
 var key:String=family+":"+str(view)+":"+str(m.identity_sha256)
 if cache.has(key):
  cache[key].refs+=1;return key
 # Count old+new simultaneously for atomic direction handoff, do not oversubscribe.
 if payload_resident+VIEW_PAYLOAD_BYTES>budget:return ""
 var dir:String=CARD_PREFIX+family+"/"
 var files:Dictionary=m.files
 var names:Dictionary={"reflectance":"reflectance-%d.png"%view,"normal":"explicit-rg-%d-lossless.res"%view,"rough":"explicit-rough-%d-lossless.res"%view,"weights":"explicit-weights-%d-lossless.res"%view}
 for role in names:
  assert(files.has(role) and files[role].name==names[role] and intact_path(dir+names[role],files[role]),"Unverified family view payload")
 var row:Dictionary={"refs":1,"bytes":VIEW_PAYLOAD_BYTES,"family":family,"view":view}
 var reflect:=ResourceLoader.load(dir+names.reflectance,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
 var legacy:=load(LEGACY_PREFIX+family+"-card-%d.png"%view) as Texture2D
 assert(reflect and legacy and native_alpha_equal(legacy,reflect))
 var alb_img:=reflect.get_image()
 assert(alb_img.get_data_size()==VIEW_ALBEDO_BYTES,"Actual albedo payload differs from approved profile")
 row.reflectance=reflect
 for role in ["normal","rough","weights"]:
  var image:=ResourceLoader.load(dir+names[role],"Image",ResourceLoader.CACHE_MODE_IGNORE) as Image
  var expected:=Image.FORMAT_R8 if role=="rough" else Image.FORMAT_RG8
  assert(image and image.get_format()==expected and image.get_width()==1024 and image.get_height()==1024 and image.get_mipmap_count()==10)
  var tex:=ImageTexture.create_from_image(image)
  var witness:=tex.get_image()
  assert(witness and witness.get_format()==expected and witness.get_data()==image.get_data())
  row[role]=tex
 cache[key]=row
 payload_resident+=VIEW_PAYLOAD_BYTES
 peak_payload=maxi(peak_payload,payload_resident)
 return key
func release(key:String)->void:
 if key.is_empty():return
 assert(cache.has(key) and int(cache[key].refs)>0)
 cache[key].refs-=1
 if int(cache[key].refs)==0:
  cache.erase(key) # no global ResourceLoader cache retention for our newly created payloads
  payload_resident-=VIEW_PAYLOAD_BYTES
func audit_rig(rig:Node)->Dictionary:
 var rows:Array=[]
 for e in rig.get("standard"):
  var node:GeometryInstance3D=e.node
  var source:StandardMaterial3D=e.source
  var texture:String=source.albedo_texture.resource_path
  var status:String="unqualified_missing_source_semantic_maps"
  if e.family=="belt":status="unqualified_fixed_variant_no_true_world_source_orientation"
  elif e.family=="courtyard" and ("island_tree_01-card-" in texture or "island_tree_02-card-" in texture):status="eligible_source_family_held_actual_owner_gate"
  rows.append({"owner":str(node.get_path()),"family":e.family,"source_texture":texture,"policy_status":status,"rule":WORLD_RULE,"actual_material":e.material.get_instance_id()})
 for e in rig.get("shaders"):
  var values:Dictionary=e.values
  var status:String="unqualified_missing_source_semantic_maps"
  if e.family=="a73" and bool(values.get("directional",false)):
   status="unqualified_directional_array_and_true_source_inverse_transpose_not_proven"
  rows.append({"family":e.family,"source_material":e.material.get_instance_id(),"policy_status":status,"rule":WORLD_RULE})
 return {"slots":rows,"whole_world_qualified":false,"payload_bytes":payload_resident,"budget":budget}
func dynamic_identity(owner:Node3D,rig:Node,cam:Camera3D)->Dictionary:
 var family:String=owner.get("species")
 if not family in FAMILY_IDS:return {"eligible":false,"reason":"Unsupported same-source family."}
 var f:Dictionary=source_manifest.families[family]
 var h:float=owner.get("height")
 assert(h>0.)
 var anchor_values:Array=f.source_anchor
 var anchor:=Vector3(anchor_values[0],anchor_values[1],anchor_values[2])
 var s:float=h/float(f.source_height)
 for kind in ["near_model","mid_model","shade_model"]:
  var n:Node3D=owner.get(kind)
  assert(n)
  assert(n.scale.distance_to(Vector3.ONE*s)<.0001 and n.position.distance_to(-anchor*s)<.0001,"Actual source root/uniform scale differs")
 assert(owner.get("near_model").scene_file_path.ends_with(family+"-eco.glb") or owner.get("near_model").scene_file_path.ends_with(family+"-detail.glb"))
 assert(owner.get("mid_model").scene_file_path.ends_with(family+"-mid.glb") and owner.get("shade_model").scene_file_path.ends_with(family+"-shadow.glb"))
 var far_root:Node3D=owner.get("far_model")
 assert(far_root.get_child_count()==1)
 var far:Node3D=far_root.get_child(0)
 var card:MeshInstance3D=far.get("card")
 assert(card and card.mesh is QuadMesh)
 var sz:float=h*float(f.ortho_size)/float(f.source_height)
 assert(card.mesh.size.distance_to(Vector2.ONE*sz)<.0001 and card.position.distance_to(Vector3(0,h*.5,0))<.0001)
 assert(card.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 var view:int=far.get("current_view")
 var angle:float=far.get("source_angle")
 var local_cam:=far.to_local(cam.global_position)
 var actual_angle:=fposmod(atan2(local_cam.x,local_cam.z),TAU)
 var visible:bool=int(owner.get("state"))==2 and far_root.is_visible_in_tree() and card.is_visible_in_tree()
 if not visible:return {"eligible":false,"reason":"Not natural active far LOD"}
 assert(view>=0 and view<4 and absf(angle-PI*.5*view)<.0001)
 if absf(wrapf(actual_angle-angle,-PI,PI))>PI*.25+.075+.0001:return {"eligible":false,"reason":"Actual source direction not yet naturally synchronized"}
 var legacy:StandardMaterial3D=far.get("material")
 assert(legacy.albedo_texture.resource_path.ends_with(family+"-card-%d.png"%view))
 var orig:ShaderMaterial
 var hits:int=0
 for e in rig.get("standard"):
  if e.node==card:
   assert(e.family=="courtyard" and e.source==legacy)
   orig=e.material
   hits+=1
 assert(hits==1 and orig and orig.shader.resource_path=="res://forest_standard_card_a122.gdshader")
 return {"eligible":true,"family":family,"owner":owner,"far":far,"card":card,"original":orig,"view":view,"source_angle":angle,"source_relative_camera_angle":actual_angle}
func descriptor_slots(family:String,path:String)->Dictionary:
 var ret:Dictionary={}
 var names:Array=source_manifest.families[family].expected_material_names
 for name in names:
  var d:Dictionary=policy.descriptor(path,name)
  assert(d.world_rule==WORLD_RULE and d.class_rule==(LEAF_RULE if d.role=="leaf" else WOOD_RULE))
  assert(d.emission==0. and d.metallic_factor==0. and d.ao.is_empty(),"AO source channel currently unrepresented; HOLD")
  ret[d.role]=d
 assert(ret.size()==3)
 return ret
func accepted_near_mid(owner:Node3D,family:String)->Dictionary:
 # Same external approved shared policy must already be active on actual near/mid owners.
 if not accepted_policy.get("families",[]).has(family) or policy.verify_bound_world()!=bound_world:return {}
 var mode:String=accepted_policy.mode
 var expected:Dictionary=descriptor_slots(family,LEGACY_PREFIX+family+"-eco.glb")
 for model in [owner.get("near_model"),owner.get("mid_model")]:
  var slots:=descriptor_slots(family,model.scene_file_path)
  for role in expected:
   var a:Dictionary=expected[role];var b:Dictionary=slots[role]
   for field in ["source_f0","normal_depth","roughness_factor","leaf_backlight","alpha_mode","alpha_cutoff"]:
    if a[field]!=b[field]:return {}
   for field in ["albedo","normal","orm"]:
    if a[field].source_uri!=b[field].source_uri:return {}
  var seen:Dictionary={}
  for node in model.find_children("*","MeshInstance3D",true,false):
   var mesh:MeshInstance3D=node
   for i in range(mesh.mesh.get_surface_count()):
    var active:=mesh.get_active_material(i) as StandardMaterial3D
    if not active:return {}
    var matched:String=""
    for k in slots:
     if active.resource_name==slots[k].source_material_name:matched=k
    if matched.is_empty():return {}
    var d:Dictionary=slots[matched]
    if not active.has_meta("world_light_policy"):return {}
    var receipt:Dictionary=active.get_meta("world_light_policy")
    if receipt.schema!=WORLD_RULE or receipt.mode!=mode or receipt.get("world_snapshot",{})!=bound_world or receipt.source.source_sha256!=d.source_sha256 or not is_equal_approx(float(receipt.source_f0),float(d.source_f0)) or not is_equal_approx(active.metallic_specular,policy.effective_spec(d,mode)):return {}
    if active.emission_enabled or active.metallic!=0. or active.ao_enabled or not active.normal_enabled:return {}
    if active.albedo_texture.resource_path.get_file()!=d.albedo.source_uri or active.normal_texture.resource_path.get_file()!=d.normal.source_uri or active.roughness_texture.resource_path.get_file()!=d.orm.source_uri:return {}
    if not is_equal_approx(active.normal_scale,float(d.normal_depth)) or not is_equal_approx(active.roughness,float(d.roughness_factor)):return {}
    var b:Array=d.leaf_backlight
    if matched=="leaf" and (not active.backlight_enabled or not active.backlight.is_equal_approx(Color(b[0],b[1],b[2],1.))):return {}
    if matched!="leaf" and active.backlight_enabled:return {}
    seen[matched]=true
  if seen.size()!=3:return {}
 return expected
func bind_material(mat:ShaderMaterial,key:String,orientation:float,orig:ShaderMaterial)->void:
 var row:Dictionary=cache[key]
 mat.set_shader_parameter("reflectance",row.reflectance)
 mat.set_shader_parameter("view_relative_normal",row.normal)
 mat.set_shader_parameter("physical_roughness",row.rough)
 mat.set_shader_parameter("material_weights",row.weights)
 mat.set_shader_parameter("source_angle",orientation)
 mat.set_shader_parameter("alpha_cut",orig.get_shader_parameter("alpha_cut"))
 mat.set_shader_parameter("alpha_edge",orig.get_shader_parameter("alpha_edge"))
func detach_owner(id:int)->void:
 if not owners.has(id):return
 var e:Dictionary=owners[id]
 assert(e.card.material_override==e.material)
 e.card.material_override=e.original
 owners.erase(id)
 release(e.key)
func reconcile(owner:Node3D,rig:Node,cam:Camera3D)->Dictionary:
 var id:=owner.get_instance_id()
 if policy.verify_bound_world()!=bound_world:
  detach_owner(id)
  return {"migrated":false,"reason":"Actual WorldLightSnapshot identity changed"}
 var info:=dynamic_identity(owner,rig,cam)
 if not info.eligible:
  detach_owner(id)
  return {"migrated":false,"reason":info.reason}
 var slots:=accepted_near_mid(owner,info.family)
 if slots.is_empty():
  detach_owner(id)
  return {"migrated":false,"reason":"Shared policy not accepted and active on both exact near/mid materials"}
 if owners.has(id) and owners[id].view==info.view:
  assert(info.card.material_override==owners[id].material)
  return {"migrated":true,"shared_key":owners[id].key,"source_angle":info.source_angle,"policy":owners[id].material.get_meta("world_light_policy"),"payload_bytes":payload_resident,"peak_payload":peak_payload,"world_snapshot":bound_world}
 var key:=acquire(info.family,info.view)
 if key.is_empty():
  # QA returns restored previous baseline, explicitly UNqualified; never a physical pass.
  detach_owner(id)
  return {"migrated":false,"reason":"Source payload absent or actual active-view budget insufficient"}
 var original:ShaderMaterial=info.original
 var mat:ShaderMaterial
 if owners.has(id):mat=owners[id].material
 else:
  assert(info.card.material_override==original)
  var seed:=ShaderMaterial.new();seed.shader=shader
  mat=policy.card_material(seed,slots,accepted_policy.mode)
  assert(mat.get_meta("world_light_policy").world_snapshot==bound_world)
  assert(mat.get_shader_parameter("leaf_backlight") is Color and mat.get_shader_parameter("leaf_backlight")==mat.get_meta("world_light_policy").leaf_backlight,"Actual card leaf backlight Color mismatch")
 bind_material(mat,key,info.source_angle,original)
 if owners.has(id):release(owners[id].key)
 info.card.material_override=mat
 owners[id]={"card":info.card,"original":original,"material":mat,"key":key,"view":info.view}
 return {"migrated":true,"shared_key":key,"source_angle":info.source_angle,"policy":mat.get_meta("world_light_policy"),"payload_bytes":payload_resident,"peak_payload":peak_payload,"world_snapshot":bound_world,"isolated_qa_only":true,"production_accepted":false}
func profile()->Dictionary:
 var rows:Array=[]
 for key in cache:
  var e:Dictionary=cache[key]
  rows.append({"key":key,"refs":e.refs,"payload_bytes":e.bytes,"texture_ids":[e.reflectance.get_instance_id(),e.normal.get_instance_id(),e.rough.get_instance_id(),e.weights.get_instance_id()]})
 return {"resident_payload_bytes":payload_resident,"peak_payload_bytes":peak_payload,"approved_payload_cap_bytes":budget,"active_owner_count":owners.size(),"unique_source_views":rows,"gpu_residency_proven":false,"world_snapshot":bound_world,"production_accepted":false}
func restore_all()->void:
 for id in owners.keys():detach_owner(id)
 assert(owners.is_empty() and cache.is_empty() and payload_resident==0)
