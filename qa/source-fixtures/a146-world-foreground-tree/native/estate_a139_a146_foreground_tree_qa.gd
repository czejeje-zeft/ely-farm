extends "res://estate_a139_world_courtyard_qa.gd"
## A146 exact one foreground scanned coastal tree bark, no other asset edits.
const SkyProbe=preload("res://sky_a134_ab_probe.gd")
const BASE:="res://assets/generated/tree-a26/"
const ORIGINAL_SHA="9ae8a98e4093ba713706951bbb5648cc4631b6c110af5f752ca8e356238cd558"
const CANDIDATE_SHA="b7087c9c837e8d8f684c1989450b9ecf664ea59eb32e8cca9e8838c07b63d228"
const ROOT_POS=Vector3(-78.,-.07,-75.)
const BARK_TARGET_LOCAL=Vector3(-1.07703602,1.73895375,.67225574)
const PREFERRED_DIRECTION=Vector2(-.354,-.823)
var sp:=SkyProbe.new()
var focus:TreeA26
var original:Node3D
var candidate:Node3D
var parked:Node3D
var old_index:int
var original_cam:Transform3D
var cam_saved:=false
var old_state:int
var old_shadow:bool
var using_candidate:=false
var accept:Dictionary={}
var acceptance_sha:String
var accepted_proof:Dictionary={}
var stage_binding:Dictionary={}
var pair_done:=false
var marked:Array=[]
func a33_path()->String:return "user://ely-a146-on-accepted-terrain-save.json"
func settings_path()->String:return "user://ely-a146-on-accepted-terrain-settings.json"
func control_path()->String:return "user://ely-a146-on-accepted-terrain-controls.json"
func _ready()->void:
 out139=OS.get_environment("ELY_A139_WORLD_OUT");start139=Time.get_ticks_msec()
 var ap:=OS.get_environment("ELY_A146_ACCEPTED_TERRAIN_RECEIPT")
 var pp:=OS.get_environment("ELY_A146_ACCEPTED_TERRAIN_PROOF")
 var bp:=OS.get_environment("ELY_A139_WORLD_BINDING")
 var rp:=OS.get_environment("ELY_A139_WORLD_REFERENCE")
 var ref:=OS.get_environment("ELY_A146_ACCEPTED_STAGE_REF")
 if out139.is_empty() or ap.is_empty() or pp.is_empty() or bp.is_empty() or rp.is_empty() or not FileAccess.file_exists(ap) or not FileAccess.file_exists(pp) or not FileAccess.file_exists(bp) or not FileAccess.file_exists(rp) or ref.length()!=40:
  fail139("A146 requires explicit accepted actual terrain receipt, raw proof, binding, prior source and exact stage ref");return
 var av:Variant=JSON.parse_string(FileAccess.get_file_as_string(ap))
 var pv:Variant=JSON.parse_string(FileAccess.get_file_as_string(pp))
 var bv:Variant=JSON.parse_string(FileAccess.get_file_as_string(bp))
 if not av is Dictionary or not pv is Dictionary or not bv is Dictionary:
  fail139("A146 accepted reference JSON invalid");return
 accept=av;accepted_proof=pv;stage_binding=bv
 acceptance_sha=FileAccess.get_sha256(ap)
 if accept.get("actual_world_mapping_approved")!=true or accept.get("visual_boundary_review_approved")!=true or accept.get("source_ref")!=ref or accept.get("scenario")!="daylight" or accept.get("variant")!=OS.get_environment("ELY_A139_WORLD_MODE") or OS.get_environment("ELY_A139_WORLD_SCENARIO")!="daylight":
  fail139("A146 explicit accepted visible daylight terrain mapping absent");return
 if accept.get("native_terrain_proof_sha256")!=FileAccess.get_sha256(pp) or accept.get("binding_sha256")!=FileAccess.get_sha256(bp) or accept.get("prior_source_receipt_sha256")!=FileAccess.get_sha256(rp) or accept.get("parent_script_sha256")!=FileAccess.get_sha256("res://estate_a139_world_courtyard_qa.gd") or accept.get("adapter_script_sha256")!=FileAccess.get_sha256("res://a139_world_candidate_adapter.gd"):
  fail139("A146 accepted source or candidate binding hash mismatch");return
 if accepted_proof.get("actual_world")!=true or accepted_proof.get("scenario")!="daylight" or accepted_proof.get("geometry_preserved")!=true or accepted_proof.get("physical_preserved")!=true or accepted_proof.get("a55_preserved")!=true or accepted_proof.get("camera_parity")!=true or not accept.get("raster_size") is Array or accept.raster_size.size()!=2 or not accept.get("source_tile_visible_during_candidate") is bool:
  fail139("A146 actual terrain evidence is incomplete");return
 if FileAccess.get_sha256(BASE+"island_tree_02-eco.glb")!=ORIGINAL_SHA or FileAccess.get_sha256(BASE+"island_tree_02-a146-bark.glb")!=CANDIDATE_SHA:
  fail139("A146 exact R5 original/candidate SHA missing");return
 await super._ready()
func material_receipt()->Array:
 var r:Array=[]
 for n in geometry.find_children("*","MeshInstance3D",true,false):
  var m:=n as MeshInstance3D
  if not m.mesh:continue
  var materials:Array=[]
  for i in m.mesh.get_surface_count():
   var mat:Material=m.get_active_material(i);materials.append(mat.get_instance_id() if mat else 0)
  r.append([str(m.get_path()),m.mesh.get_instance_id(),m.material_override.get_instance_id() if m.material_override else 0,materials])
 return r
func terrain_receipt()->Dictionary:
 if not is_instance_valid(alternate139):return {}
 var t:Variant=alternate139.get("terrain")
 if not is_instance_valid(t) or t.get_class()!="Terrain3D" or not t.is_visible_in_tree() or t.collision_mode!=0:return {}
 var data:Variant=t.data;var mat:Variant=t.material;var assets:Variant=t.assets
 if not is_instance_valid(data) or not is_instance_valid(mat) or not is_instance_valid(assets):return {}
 var grid:Array=[]
 for x in [-92.,-85.,-70.,-55.,-54.]:
  for z in [-109.,-98.,-80.,-60.,-59.]:
   var p:=Vector3(x,0.,z)
   grid.append([str(p),str(data.get_height(p)),data.get_control_hole(p),data.get_control_base_id(p)])
 var outputs:Dictionary={}
 for rel in stage_binding.outputs:
  if FileAccess.get_sha256("res://"+str(rel))!=stage_binding.outputs[rel]:return {}
  outputs[rel]=stage_binding.outputs[rel]
 return {"terrain_id":t.get_instance_id(),"owner_id":alternate139.get_instance_id(),"transform":str(t.global_transform),"data_id":data.get_instance_id(),"material_id":mat.get_instance_id(),"assets_id":assets.get_instance_id(),"collision_mode":t.collision_mode,"render_layers":t.render_layers,"cast_shadow":t.cast_shadows,"texture_count":assets.get_texture_count(),"region_count":data.get_regions_active().size(),"blend_sharpness":str(mat.get_shader_param("blend_sharpness")),"macro_variation":mat.macro_variation_enabled,"native_grid_witness":grid,"candidate_output_hashes":outputs,"source_tile_visible":tile139.is_visible_in_tree()}
func light_receipt()->Dictionary:
 var cal:Variant=climate_director.get("celestial_binding110")
 if not cal:return {}
 return {"lighting":sp.lighting(climate_director.environment,climate_director.sun),"celestial":cal.get("last").duplicate(true),"tree_lights":tree_light_a122.proof(),"clock":simulation_climate.clock.state()}
func exact_native_raster_size(shot:Dictionary)->bool:
 # JSON parser returns numeric dimensions as float; native viewport size
 # contains integers. Require literal 1280x700 on both with exact integral
 # values, then compare typed dimensions; do not relax raster parity.
 var expected:Variant=accept.get("raster_size")
 var measured:Variant=shot.get("size")
 if not expected is Array or not measured is Array or expected.size()!=2 or measured.size()!=2:return false
 for i in range(2):
  if typeof(expected[i]) not in [TYPE_INT,TYPE_FLOAT] or typeof(measured[i])!=TYPE_INT:return false
  if float(expected[i])!=float(measured[i]) or float(expected[i])!=floorf(float(expected[i])):return false
 return Vector2i(measured[0],measured[1])==Vector2i(1280,700) and Vector2i(expected[0],expected[1])==Vector2i(1280,700)
func tree_receipt()->Array:
 var rows:Array=[]
 for t:TreeA26 in home.dynamic_trees:
  var c:CollisionShape3D=null
  for n in t.find_children("*","CollisionShape3D",true,false):
   if n.shape is CylinderShape3D:c=n;break
  var f:TreeFarA26=null
  for n in t.far_model.get_children():
   if n is TreeFarA26:f=n;break
  if not c or not f:return []
  rows.append({"root":t.get_instance_id(),"transform":str(t.global_transform),"species":t.species,"height":t.height,"root_anchor":str(t.original_root),"rect":str(t.rect),"root_radius":t.root_radius,"trunk_collision_radius":t.trunk_collision_radius,"near":t.near_model.get_instance_id(),"mid":t.mid_model.get_instance_id(),"far":t.far_model.get_instance_id(),"shadow":t.shade_model.get_instance_id(),"state":t.state,"shadow_active":t.shadow_active,"counts":t.tri_counts.duplicate(),"collision_id":c.get_instance_id(),"collision_shape_id":c.shape.get_instance_id(),"collision_transform":str(c.global_transform),"far_material":f.material.get_instance_id(),"far_override":f.card.material_override.get_instance_id()})
 return rows
func exact_focus()->bool:
 var roots:Array=home.dynamic_trees
 if roots.size()!=8:return false
 for t:TreeA26 in roots:
  if t.global_position.distance_to(ROOT_POS)<.001:
   if focus:return false
   focus=t
 return is_instance_valid(focus) and focus.species=="island_tree_02" and absf(focus.height-5.5)<.0001 and focus.state==0 and focus.tri_counts[0]==108520 and focus.tri_counts[1]==53903 and focus.tri_counts[3]==30165 and focus.near_model.scene_file_path==BASE+"island_tree_02-eco.glb"
func protected_snapshot()->Dictionary:
 var d:=snapshot139();d.erase("mesh_records");d.erase("visual_mesh_count");d.erase("visual_geometry_sha256")
 return d
func protected_meshes()->Array:
 var rows:Array=[]
 for r in material_receipt():
  if not str(r[0]).begins_with(str(focus.get_path())+"/"):rows.append(r)
 return rows
func sky_receipt()->Dictionary:
 var m:ShaderMaterial=climate_director.sky_shader
 if not m or not m.shader or m.shader.code.sha256_text()!="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f":return {}
 return {"material":m.get_instance_id(),"shader":m.shader.code.sha256_text(),"uniforms":sp.serial(sp.uniforms(m))}
func bark_resource(n:Node3D)->Dictionary:
 var total:int=0;var target:Array=[]
 for mi:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  for i in mi.mesh.get_surface_count():
   var m:=mi.mesh.surface_get_material(i) as StandardMaterial3D
   var tri:int=mi.mesh.surface_get_array_index_len(i)/3;total+=tri
   if m and m.resource_name=="island_tree_02":
    var tex:Dictionary={};var seen:Dictionary={};var bytes:int=0
    for role in ["albedo","normal","roughness","ao"]:
     var t:Texture2D=m.get(role+"_texture") as Texture2D
     if not t:continue
     var im:Image=t.get_image()
     if not im or im.is_empty():return {}
     var payload:PackedByteArray=im.get_data()
     var hash:=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(payload)
     tex[role]={"id":t.get_instance_id(),"size":[im.get_width(),im.get_height()],"format":im.get_format(),"mips":im.get_mipmap_count(),"compressed":im.is_compressed(),"payload_bytes":payload.size(),"payload_sha256":hash.finish().hex_encode(),"path":t.resource_path}
     if not seen.has(t.get_instance_id()):seen[t.get_instance_id()]=true;bytes+=payload.size()
    target.append({"triangles":tri,"material_id":m.get_instance_id(),"textures":tex,"unique_payload_bytes":bytes,"ao_enabled":m.ao_enabled,"ao_channel":m.ao_texture_channel,"ao_light_affect":m.ao_light_affect})
 return {"total_triangles":total,"trunk":target}
func texture_gate(r:Dictionary,cand:bool)->bool:
 if r.get("total_triangles",0)!=108520 or r.get("trunk",[]).size()!=1:return false
 var t:Dictionary=r.trunk[0];var wanted:int=4096 if cand else 2048
 if t.triangles!=21999 or t.ao_enabled!=cand:return false
 for k in (["albedo","normal","roughness","ao"] if cand else ["albedo","normal","roughness"]):
  if not t.textures.has(k):return false
  var tex:Dictionary=t.textures[k]
  if tex.size!=[wanted,wanted] or tex.mips<1 or not tex.compressed:return false
 return t.ao_channel==0 if cand else true
func prepare_candidate()->bool:
 original=focus.near_model;old_index=original.get_index();old_state=focus.state;old_shadow=focus.shadow_active
 var scene:=load(BASE+"island_tree_02-a146-bark.glb") as PackedScene
 if not scene:return false
 candidate=scene.instantiate() as Node3D
 if not candidate:return false
 candidate.transform=original.transform;candidate.visible=false
 for mi:MeshInstance3D in candidate.find_children("*","MeshInstance3D",true,false):
  mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for i in mi.mesh.get_surface_count():
   var m:=mi.mesh.surface_get_material(i) as StandardMaterial3D
   if not m:return false
   m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
    m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.2;m.backlight_enabled=true;m.backlight=Color(.12,.20,.09)
 parked=Node3D.new();parked.name="InactiveA146NativeProofModels";parked.visible=false;add_child(parked);parked.add_child(candidate)
 return true
func swap(on:bool)->bool:
 if on==using_candidate:return true
 if not is_instance_valid(focus) or not is_instance_valid(original) or not is_instance_valid(candidate):return false
 var old:Node3D=original if on else candidate;var fresh:Node3D=candidate if on else original
 if old.get_parent()!=focus or fresh.get_parent()!=parked:return false
 old.reparent(parked,false);fresh.reparent(focus,false);focus.move_child(fresh,old_index);focus.near_model=fresh
 focus.near_model.visible=old_state==0;focus.mid_model.visible=old_state==1;focus.far_model.visible=old_state==2;focus.shade_model.visible=old_shadow
 using_candidate=on
 return candidate.transform==original.transform and focus.tri_counts[0]==108520
func marker(on:bool)->bool:
 if on:
  if not marked.is_empty() or using_candidate:return false
  var magenta:=StandardMaterial3D.new();magenta.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;magenta.albedo_color=Color(1.,0.,1.);magenta.cull_mode=BaseMaterial3D.CULL_DISABLED
  for mi:MeshInstance3D in original.find_children("*","MeshInstance3D",true,false):
   for i in mi.mesh.get_surface_count():
    var m:=mi.mesh.surface_get_material(i) as StandardMaterial3D
    if m and m.resource_name=="island_tree_02":
     marked.append({"node":mi,"surface":i,"override":mi.get_surface_override_material(i)})
     mi.set_surface_override_material(i,magenta)
  return marked.size()==1
 for row in marked:row.node.set_surface_override_material(row.surface,row.override)
 marked.clear();return true
func floor_at(p:Vector2)->Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,2.5,p.y),Vector3(p.x,-1.,p.y));q.exclude=[player.get_rid()]
 var hit:=get_world_3d().direct_space_state.intersect_ray(q)
 if hit.is_empty() or hit.normal.y<.8 or hit.position.y>.5:return {}
 return hit
func camera_for(dist:float)->Dictionary:
 var aim:Vector3=focus.to_global(BARK_TARGET_LOCAL)
 for turn in [0.,.25,-.25,.5,-.5,1.,-1.,1.5,-1.5]:
  var d:=PREFERRED_DIRECTION.normalized().rotated(turn)
  var horiz:float=dist;var eye:=Vector3.ZERO;var ok:=true
  for iteration in range(5):
   var xz:=Vector2(aim.x,aim.z)+d*horiz
   var floor:=floor_at(xz)
   if floor.is_empty():ok=false;break
   eye=Vector3(xz.x,floor.position.y+1.55,xz.y)
   if absf(eye.y-aim.y)>=dist:ok=false;break
   horiz=sqrt(dist*dist-pow(eye.y-aim.y,2))
  if not ok or absf(eye.distance_to(aim)-dist)>.002:continue
  var q:=PhysicsRayQueryParameters3D.create(eye,aim);q.exclude=[player.get_rid()]
  var hit:=get_world_3d().direct_space_state.intersect_ray(q)
  if not hit.is_empty():continue
  if eye.distance_to(focus.global_position+Vector3.UP*focus.height*.28)>=10.5:continue
  return {"eye":eye,"aim":aim,"distance":eye.distance_to(aim),"near_lod":0}
 return {}
func restore_source()->bool:
 marker(false)
 var ok:=swap(false)
 if cam_saved and is_instance_valid(cam139):cam139.global_transform=original_cam
 return ok
func reject_tree(reason:String)->bool:
 var ok:=restore_source()
 return fail139("A146 "+reason+" restored="+str(ok))
func stable_other(terrain:Dictionary,physical:Dictionary,other:Array,vehicles:Dictionary,lit:Dictionary,sky:Dictionary,cam:Transform3D,pp:Transform3D,pu:int)->bool:
 return terrain_receipt()==terrain and protected_snapshot()==physical and protected_meshes()==other and vehicle_lod_receipt139()==vehicles and light_receipt()==lit and sky_receipt()==sky and cam139.global_transform==cam and probe139.global_transform==pp and probe139.update_mode==pu and probe139.reflection_mask==original_mask139 and get_viewport().scaling_3d_scale==1. and get_viewport().msaa_3d==Viewport.MSAA_DISABLED and get_tree().paused
func only_near(before:Array,after:Array)->bool:
 if before.size()!=after.size():return false
 for i in before.size():
  for k in before[i]:
   if k=="near" and before[i].root==focus.get_instance_id():
    if before[i][k]==after[i][k]:return false
   elif before[i][k]!=after[i][k]:return false
 return true
func shot139(tag:String)->bool:
 if tag!="alternate-probe-on":
  if tag not in ["original-probe-on","original-probe-off","source-owner-magenta","alternate-probe-off","original-restored"]:return reject_tree("unexpected parent stage "+tag)
  checkpoint139("a146-skip-terrain-only-shot-"+tag);return true
 if pair_done or scenario139!="daylight" or not get_tree().paused or tile139.is_visible_in_tree()!=accept.source_tile_visible_during_candidate or probe139.reflection_mask!=original_mask139:return reject_tree("installed approved terrain state gate")
 var terrain:=terrain_receipt()
 if terrain.is_empty():return reject_tree("actual native terrain owner missing")
 original_cam=cam139.global_transform;cam_saved=true
 if not exact_focus():return reject_tree("exact R5 foreground island_tree_02 root/height/near source owner missing")
 var original_state:=snapshot139();var original_mats:=material_receipt();var original_trees:=tree_receipt()
 var physical:=protected_snapshot();var other:=protected_meshes();var vehicles:=vehicle_lod_receipt139();var lit:=light_receipt();var sky:=sky_receipt()
 var pp:Transform3D=probe139.global_transform;var pu:int=probe139.update_mode
 if original_trees.size()!=8 or original_state.fixtures!=45 or not original_state.facade.all_wall_surfaces_exact_material or original_state.tree_lighting.actual_material_slots!=44 or lit.is_empty() or sky.is_empty():return reject_tree("exact A55 A122 and source owners")
 if not prepare_candidate():return reject_tree("candidate native instantiate")
 var source_tex:=bark_resource(original);var candidate_tex:=bark_resource(candidate)
 if not texture_gate(source_tex,false) or not texture_gate(candidate_tex,true):
  write139("a146-texture-rejected.json",{"original":source_tex,"candidate":candidate_tex})
  return reject_tree("actual native 2K/4K compressed mip/triangle source texture gate")
 var views:Array=[]
 for dist in [2.,8.]:
  var pick:=camera_for(dist)
  if pick.is_empty():return reject_tree("actual clear near camera at "+str(dist)+"m unavailable")
  cam139.global_position=pick.eye;cam139.look_at(pick.aim,Vector3.UP)
  var cam:Transform3D=cam139.global_transform
  var tag0:String="a146-%dm-"%int(dist)
  var begin_ids:=tree_receipt()
  if begin_ids!=original_trees or not stable_other(terrain,physical,other,vehicles,lit,sky,cam,pp,pu):return reject_tree("source fixed before "+tag0)
  if not await super.shot139(tag0+"before"):
   restore_source();return false
  var a:Dictionary=shots139.back()
  if not exact_native_raster_size(a) or a.frames_observed<4 or a.msaa_3d!=0 or not stable_other(terrain,physical,other,vehicles,lit,sky,cam,pp,pu) or tree_receipt()!=begin_ids:return reject_tree("source raw/trunk fixed before")
  # Visible source trunk ownership mask, same camera/source geometry,
  # magenta ONLY physical bark primitive, all other visible estate held.
  if not marker(true):return reject_tree("unique trunk owner mask surface")
  if not await super.shot139(tag0+"bark-owner-mask"):
   restore_source();return false
  var mask:Dictionary=shots139.back()
  if not marker(false) or material_receipt()!=original_mats or not exact_native_raster_size(mask) or mask.camera!=a.camera or mask.clock!=a.clock:return reject_tree("mask raster/source material restore")
  if not swap(true) or not only_near(begin_ids,tree_receipt()):return reject_tree("one exact foreground near-only swap")
  var ids_after:=tree_receipt()
  if not await super.shot139(tag0+"after"):
   restore_source();return false
  var b:Dictionary=shots139.back()
  if not exact_native_raster_size(b) or b.camera!=a.camera or b.clock!=a.clock or b.frames_observed<4 or b.msaa_3d!=0 or not stable_other(terrain,physical,other,vehicles,lit,sky,cam,pp,pu) or tree_receipt()!=ids_after:return reject_tree("candidate matched raw/fixed world")
  if not swap(false) or tree_receipt()!=begin_ids or material_receipt()!=original_mats:return reject_tree("per-view original near restore")
  views.append({"distance_m":dist,"actual_distance_m":pick.distance,"actual_near_lod":0,"camera":str(cam),"target":str(pick.aim),"rows":[a,mask,b],"source_owner":begin_ids,"candidate_owner":ids_after})
 if not restore_source() or snapshot139()!=original_state or material_receipt()!=original_mats or tree_receipt()!=original_trees or cam139.global_transform!=original_cam or terrain_receipt()!=terrain or light_receipt()!=lit or sky_receipt()!=sky:return reject_tree("full original state/owner/camera restore")
 pair_done=true
 var ok:=write139("a146-foreground-tree-proof.json",{"actual_world":true,"qa_only":true,"candidate_visual_acceptance_pending":true,"accepted_stage_ref":accept.source_ref,"accepted_terrain_receipt_sha256":acceptance_sha,"actual_terrain_fixed":terrain,"original_source_restored":true,"one_focus_near_only":true,"source_texture_receipt":source_tex,"candidate_texture_receipt":candidate_tex,"native_texture_payload_increase_bytes":candidate_tex.trunk[0].unique_payload_bytes-source_tex.trunk[0].unique_payload_bytes,"source_tree_receipts":original_trees,"views":views,"note":"Owner mask magenta bark surface only, target exact root/anchor/collider and mid/far/shadow fixed. Other world LOD held stable during diagnostic camera movement. No hardware Android/FPS or final visual claim."})
 if ok:print("A146_ACTUAL_FOREGROUND_BARK_PAIR_CAPTURED_REVIEW_REQUIRED")
 return ok
