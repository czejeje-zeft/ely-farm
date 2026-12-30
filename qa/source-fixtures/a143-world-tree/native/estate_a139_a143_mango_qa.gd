extends "res://estate_a139_world_courtyard_qa.gd"
## One exact private mango root, A138 baseline vs A143 near candidate only.
const SkyProbe=preload("res://sky_a134_ab_probe.gd")
const Binder=preload("res://tree_private_mango_a138_focus.gd")
const LOW_SHOOT:=Vector3(1.09385645,1.75046527,-2.58274913)
const ROOT_MAP:=Vector2(118.7,53.)
const EXACT_ASSETS:Dictionary={"assets/generated/tree-a138/mango_a138-card-2.png":"b17cb8abaf29a638036b5a2eca087838d9de10a9a25da9d9bf3c45331958097c","assets/generated/tree-a138/mango_a138_near.glb":"3e5a4986c86945365d624a9f974a18a79ed5a86a2205335c665e21504a18a795","assets/generated/tree-a138/mango_a138_mid.glb":"6f62e4a73408ceabb93f140a198b61199d07c0d8c847d8e6b255a2c7a92f32ea","assets/generated/tree-a138/mango_a138-card-3.png":"1d579b0c9e7b619d41211d1346c1bb6aedc2c6e2fd336ac014d7f0ce7141f1d5","assets/generated/tree-a138/mango_a138_shadow.glb":"e327b2f5f142037a88823f6e960859d90afd9e89cd7a117977660b33ec7fe4b8","assets/generated/tree-a138/mango_a138-card-1.png":"a056858ccc821492e9e7eb89d028325e7db64aa27d2722261e31a15aac1d3da3","assets/generated/tree-a138/mango_a138-card-0.png":"bdb3ac5c1aeb54a3b279dbd9279bd69c817021622f6786d2e84d95e91c4d8d4d","assets/generated/tree-a138/mango_a143_near.glb":"7957be8aa35791dede916bb6d97b18e172aafb95af7b8f12d2486649580cd7fa"}
var sp:=SkyProbe.new()
var binder:Binder
var focus:TreeA26
var entry:Dictionary={}
var candidate:Node3D
var original_cam:Transform3D
var original_lod:int
var original_shadow:bool
var original_child_indices:Array=[]
var original_far_params:Dictionary={}
var active_mode:int=0
var accept:Dictionary={}
var acceptance_sha:String
var accepted_proof:Dictionary={}
var stage_binding:Dictionary={}
var pair_done:=false
func a33_path()->String:return "user://ely-a143-on-accepted-terrain-save.json"
func settings_path()->String:return "user://ely-a143-on-accepted-terrain-settings.json"
func control_path()->String:return "user://ely-a143-on-accepted-terrain-controls.json"
func _ready()->void:
 out139=OS.get_environment("ELY_A139_WORLD_OUT");start139=Time.get_ticks_msec()
 var ap:=OS.get_environment("ELY_A143_ACCEPTED_TERRAIN_RECEIPT")
 var pp:=OS.get_environment("ELY_A143_ACCEPTED_TERRAIN_PROOF")
 var bp:=OS.get_environment("ELY_A139_WORLD_BINDING")
 var rp:=OS.get_environment("ELY_A139_WORLD_REFERENCE")
 var ref:=OS.get_environment("ELY_A143_ACCEPTED_STAGE_REF")
 if out139.is_empty() or ap.is_empty() or pp.is_empty() or bp.is_empty() or rp.is_empty() or not FileAccess.file_exists(ap) or not FileAccess.file_exists(pp) or not FileAccess.file_exists(bp) or not FileAccess.file_exists(rp) or ref.length()!=40:
  fail139("A143 requires explicit accepted actual terrain receipt, raw proof, binding, prior source and exact stage ref");return
 var av:Variant=JSON.parse_string(FileAccess.get_file_as_string(ap))
 var pv:Variant=JSON.parse_string(FileAccess.get_file_as_string(pp))
 var bv:Variant=JSON.parse_string(FileAccess.get_file_as_string(bp))
 if not av is Dictionary or not pv is Dictionary or not bv is Dictionary:
  fail139("A143 accepted reference JSON invalid");return
 accept=av;accepted_proof=pv;stage_binding=bv
 acceptance_sha=FileAccess.get_sha256(ap)
 if accept.get("actual_world_mapping_approved")!=true or accept.get("visual_boundary_review_approved")!=true or accept.get("source_ref")!=ref or accept.get("scenario")!="daylight" or accept.get("variant")!=OS.get_environment("ELY_A139_WORLD_MODE") or OS.get_environment("ELY_A139_WORLD_SCENARIO")!="daylight":
  fail139("A143 explicit accepted visible daylight terrain mapping absent");return
 if accept.get("native_terrain_proof_sha256")!=FileAccess.get_sha256(pp) or accept.get("binding_sha256")!=FileAccess.get_sha256(bp) or accept.get("prior_source_receipt_sha256")!=FileAccess.get_sha256(rp) or accept.get("parent_script_sha256")!=FileAccess.get_sha256("res://estate_a139_world_courtyard_qa.gd") or accept.get("adapter_script_sha256")!=FileAccess.get_sha256("res://a139_world_candidate_adapter.gd"):
  fail139("A143 accepted source or candidate binding hash mismatch");return
 if accepted_proof.get("actual_world")!=true or accepted_proof.get("scenario")!="daylight" or accepted_proof.get("geometry_preserved")!=true or accepted_proof.get("physical_preserved")!=true or accepted_proof.get("a55_preserved")!=true or accepted_proof.get("camera_parity")!=true or not accept.get("raster_size") is Array or accept.raster_size.size()!=2 or not accept.get("source_tile_visible_during_candidate") is bool:
  fail139("A143 actual terrain evidence is incomplete");return
 for path in EXACT_ASSETS:
  if FileAccess.get_sha256("res://"+path)!=EXACT_ASSETS[path]:fail139("A143 exact licensed asset missing "+path);return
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
func tree_ids()->Array:
 var result:Array=[]
 for t:TreeA26 in home.dynamic_trees:
  var f:=binder.far_node(t)
  result.append({"root":t.get_instance_id(),"near":t.near_model.get_instance_id(),"mid":t.mid_model.get_instance_id(),"shadow":t.shade_model.get_instance_id(),"far":t.far_model.get_instance_id(),"counts":t.tri_counts.duplicate(),"state":t.state,"shadow_active":t.shadow_active,"physical":binder.receipt(t),"far_images":f.images.duplicate(),"far_quad":str(f.quad.size),"far_material":f.material.get_instance_id(),"far_view":f.current_view,"far_canopy":str(f.card.material_override.get_shader_parameter("canopy").resource_path) if f.card.material_override is ShaderMaterial else ""})
 return result
func protected_meshes()->Array:
 var result:Array=[]
 for row in material_receipt():
  if str(row[0]).begins_with(str(focus.get_path())+"/"):continue
  result.append(row)
 return result
func protected_snapshot()->Dictionary:
 var d:=snapshot139();d.erase("mesh_records");d.erase("visual_mesh_count");d.erase("visual_geometry_sha256")
 return d
func far_pair_receipt()->Dictionary:
 var f:=binder.far_node(focus);var m:=f.card.material_override as ShaderMaterial
 if not m or not m.shader or not m.shader.resource_path.ends_with("forest_standard_card_a122.gdshader") or m.get_shader_parameter("canopy")!=f.material.albedo_texture:return {}
 var params:=sp.serial(sp.uniforms(m))
 return {"material_id":m.get_instance_id(),"shader_sha":m.shader.code.sha256_text(),"params":params,"far_texture":f.material.albedo_texture.resource_path,"day_weight":m.get_shader_parameter("baked_day_weight")}
func sky_receipt()->Dictionary:
 var m:ShaderMaterial=climate_director.sky_shader
 if not m or not m.shader or m.shader.code.sha256_text()!="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f":return {}
 return {"material":m.get_instance_id(),"shader":m.shader.code.sha256_text(),"uniforms":sp.serial(sp.uniforms(m))}
func make_candidate()->bool:
 var scene:=load("res://assets/generated/tree-a138/mango_a143_near.glb") as PackedScene
 if not scene:return false
 candidate=scene.instantiate() as Node3D
 if not candidate:return false
 candidate.position=Vector3.ZERO;candidate.rotation=Vector3.ZERO;candidate.scale=Vector3.ONE*(focus.height/6.3);candidate.visible=false
 var triangles:int=0
 for mi:MeshInstance3D in candidate.find_children("*","MeshInstance3D",true,false):
  mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for s in mi.mesh.get_surface_count():
   var a:=mi.mesh.surface_get_arrays(s);var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX];var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   triangles+=ix.size()/3 if not ix.is_empty() else v.size()/3
   var m:=mi.mesh.surface_get_material(s) as StandardMaterial3D
   if not m or not m.albedo_texture or m.emission_enabled or m.metallic!=0.:
    candidate.free();candidate=null;return false
   m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;m.backlight_enabled=false;m.emission_enabled=false
   if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
    m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.2;m.backlight=Color.BLACK
 if triangles!=48128:
  candidate.free();candidate=null;return false
 binder.parked.add_child(candidate);return true
func set_focus(next:int)->bool:
 if next==active_mode:return true
 var f:TreeFarA26=entry.far
 # Restore original or install A138 for this sole root. Never invoke binder
 # set_enabled(), which would modify all sources and synchronize other trees.
 if active_mode==2:
  focus.near_model.reparent(binder.parked,false);entry.new_models[0].reparent(focus,false);focus.near_model=entry.new_models[0];focus.tri_counts=[50013,21713,2,5943];active_mode=1
 if next==0 and active_mode==1:
  binder.swap_models(focus,entry.new_models,entry.old_models);focus.tri_counts=entry.old_counts.duplicate()
  f.images.assign(entry.old_images);f.card_size=entry.old_card_size;f.quad.size=entry.old_size
  f.set_view(maxi(0,f.current_view));active_mode=0
 elif next>0 and active_mode==0:
  binder.swap_models(focus,entry.old_models,entry.new_models);focus.tri_counts=[50013,21713,2,5943]
  f.images.assign(binder.cards);f.card_size=focus.height*7.4/6.3;f.quad.size=Vector2.ONE*f.card_size
  f.set_view(maxi(0,f.current_view));active_mode=1
 if next==2 and active_mode==1:
  focus.near_model.reparent(binder.parked,false);candidate.reparent(focus,false);focus.near_model=candidate;focus.tri_counts=[48128,21713,2,5943];active_mode=2
 var sm:=f.card.material_override as ShaderMaterial
 if not sm:return false
 sm.set_shader_parameter("canopy",f.material.albedo_texture)
 focus.near_model.visible=focus.state==0;focus.mid_model.visible=focus.state==1;focus.far_model.visible=focus.state==2;focus.shade_model.visible=focus.shadow_active
 return binder.receipt(focus)==entry.receipt
func select_camera()->Dictionary:
 var aim:Vector3=focus.global_position+LOW_SHOOT*focus.height/6.3
 for map_pos in [Vector2(120.65,48.39),Vector2(120.4,48.6),Vector2(119.35,48.5)]:
  var xz:Vector2=map_pos-Vector2(200.,125.)
  var down:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,2.5,xz.y),Vector3(xz.x,-1.,xz.y));down.exclude=[player.get_rid()]
  var hit:=get_world_3d().direct_space_state.intersect_ray(down)
  if hit.is_empty() or hit.normal.y<.8 or hit.position.y>.5:continue
  var eye:Vector3=hit.position+Vector3.UP*1.55
  var d:float=eye.distance_to(aim)
  if d<1. or d>3.5:continue
  var query:=PhysicsRayQueryParameters3D.create(eye,aim);query.exclude=[player.get_rid()]
  var obstacle:=get_world_3d().direct_space_state.intersect_ray(query)
  if not obstacle.is_empty():continue
  return {"aim":aim,"eye":eye,"map":map_pos,"distance":d,"floor_y":hit.position.y,"floor_normal":str(hit.normal)}
 return {}
func restore_focus()->bool:
 if not is_instance_valid(focus):return true
 var ok:=set_focus(0)
 # Re-create exact source child traversal order after temporary reparenting.
 var order:Array=[]
 for i in entry.old_models.size():order.append({"node":entry.old_models[i],"index":original_child_indices[i]})
 order.sort_custom(func(a,b):return a.index<b.index)
 for row in order:focus.move_child(row.node,row.index)
 var f:=binder.far_node(focus);var m:=f.card.material_override as ShaderMaterial
 for k in original_far_params:m.set_shader_parameter(k,original_far_params[k])
 ok=ok and sp.uniforms(m)==original_far_params
 focus.state=original_lod;focus.shadow_active=original_shadow
 focus.near_model.visible=original_lod==0;focus.mid_model.visible=original_lod==1;focus.far_model.visible=original_lod==2;focus.shade_model.visible=original_shadow
 cam139.global_transform=original_cam
 return ok
func reject_tree(reason:String)->bool:
 var ok:=restore_focus()
 return fail139("A143 "+reason+" restored="+str(ok))
func stable_fixed(ter:Dictionary,ph:Dictionary,other_meshes:Array,vehicles:Dictionary,lit:Dictionary,sky:Dictionary,cam:Transform3D,pp:Transform3D,pu:int)->bool:
 return terrain_receipt()==ter and protected_snapshot()==ph and protected_meshes()==other_meshes and vehicle_lod_receipt139()==vehicles and light_receipt()==lit and sky_receipt()==sky and cam139.global_transform==cam and probe139.global_transform==pp and probe139.update_mode==pu and probe139.reflection_mask==original_mask139 and get_viewport().scaling_3d_scale==1. and get_viewport().msaa_3d==Viewport.MSAA_DISABLED and get_tree().paused
func only_focus_near(before:Array,after:Array)->bool:
 if before.size()!=after.size():return false
 for i in before.size():
  if before[i].root!=focus.get_instance_id():
   if before[i]!=after[i]:return false
  else:
   for k in before[i]:
    if k not in ["near","counts"] and before[i][k]!=after[i][k]:return false
   if before[i].near==after[i].near or before[i].counts!=[50013,21713,2,5943] or after[i].counts!=[48128,21713,2,5943]:return false
 return true
func shot139(tag:String)->bool:
 if tag!="alternate-probe-on":
  if tag not in ["original-probe-on","original-probe-off","source-owner-magenta","alternate-probe-off","original-restored"]:return reject_tree("unexpected parent hook "+tag)
  checkpoint139("a143-skip-terrain-only-shot-"+tag);return true
 if pair_done or scenario139!="daylight" or not get_tree().paused or tile139.is_visible_in_tree()!=accept.source_tile_visible_during_candidate or probe139.reflection_mask!=original_mask139:return reject_tree("accepted installed daylight terrain gate")
 var terrain:=terrain_receipt()
 if terrain.is_empty():return reject_tree("native installed terrain receipt missing")
 var before:=snapshot139();var all_mats:=material_receipt();var vehicles:=vehicle_lod_receipt139();var lit:=light_receipt();var sky:=sky_receipt()
 if before.fixtures!=45 or not before.facade.all_wall_surfaces_exact_material or before.tree_lighting.actual_material_slots!=44 or sky.is_empty() or lit.is_empty():return reject_tree("A55 A122 actual sky/lighting gate")
 original_cam=cam139.global_transform
 var probe_pose:Transform3D=probe139.global_transform;var pu:int=probe139.update_mode
 binder=Binder.new();add_child(binder)
 var setup:=binder.setup(self,true)
 if not setup.ok or setup.private_source_count!=1 or setup.validated_source01_count!=3:return reject_tree("exact 3/8 checked, one focused private tree setup")
 entry=binder.roots[0];focus=entry.tree
 original_lod=focus.state;original_shadow=focus.shadow_active
 for n:Node3D in entry.old_models:original_child_indices.append(n.get_index())
 var ff:=binder.far_node(focus);original_far_params=sp.uniforms(ff.card.material_override as ShaderMaterial)
 var original_ids:=tree_ids()
 if focus.global_position.distance_to(Vector3(-81.3,-.07,-72.))>.1 or absf(focus.height-6.3)>.001 or original_lod!=0 or not make_candidate():return reject_tree("exact source focus near LOD/candidate")
 var pick:=select_camera()
 if pick.is_empty():return reject_tree("actual low shoot clear 1–3.5m floor/camera missing")
 cam139.global_position=pick.eye;cam139.look_at(pick.aim,Vector3.UP)
 var camera_pose:Transform3D=cam139.global_transform
 var physical:=protected_snapshot();var other_meshes:=protected_meshes()
 if not set_focus(1):return reject_tree("A138 focused baseline install")
 var ids_before:=tree_ids();var far:=far_pair_receipt()
 if far.is_empty() or float(far.day_weight)<.999:return reject_tree("actual A122 far card light mismatch")
 if not stable_fixed(terrain,physical,other_meshes,vehicles,lit,sky,camera_pose,probe_pose,pu):return reject_tree("fixed world/lighting before pair")
 if not await super.shot139("a138-before"):
  restore_focus();return false
 if not stable_fixed(terrain,physical,other_meshes,vehicles,lit,sky,camera_pose,probe_pose,pu) or tree_ids()!=ids_before or far_pair_receipt()!=far:return reject_tree("A138 frame source parity")
 if not set_focus(2) or not only_focus_near(ids_before,tree_ids()) or far_pair_receipt()!=far:return reject_tree("A143 one target near swap")
 var ids_after:=tree_ids()
 if not await super.shot139("a143-after"):
  restore_focus();return false
 if not stable_fixed(terrain,physical,other_meshes,vehicles,lit,sky,camera_pose,probe_pose,pu) or tree_ids()!=ids_after or far_pair_receipt()!=far:return reject_tree("A143 frame fixed state")
 var a:Dictionary=shots139[shots139.size()-2];var b:Dictionary=shots139.back()
 if a.camera!=b.camera or a.clock!=b.clock or a.size!=b.size or a.size!=accept.raster_size or min(a.frames_observed,b.frames_observed)<4 or a.msaa_3d!=0 or b.msaa_3d!=0:return reject_tree("raw matched native capture parity")
 var px:Vector2=cam139.unproject_position(pick.aim);var px2:Vector2=cam139.unproject_position(pick.aim+cam139.global_basis.y*.0715372197)
 if not restore_focus() or tree_ids()!=original_ids or snapshot139()!=before or material_receipt()!=all_mats or cam139.global_transform!=original_cam or terrain_receipt()!=terrain or light_receipt()!=lit or sky_receipt()!=sky:return reject_tree("exact original source restore")
 pair_done=true
 var ok:=write139("a143-tree-pair-proof.json",{"actual_world":true,"qa_only":true,"candidate_visual_acceptance_pending":true,"accepted_stage_ref":accept.source_ref,"accepted_terrain_receipt_sha256":acceptance_sha,"actual_terrain_fixed":terrain,"original_world_restored":true,"source_root_preflight":setup,"same_mid_far_shadow":true,"one_focus_near_only":true,"original_source_roots":original_ids,"a138_tree_ids":ids_before,"a143_tree_ids":ids_after,"source_snapshot_sha256":digest139(before),"far_shader_receipt":far,"lighting":lit,"sky":sky,"camera":str(camera_pose),"fov":cam139.fov,"distance_m":pick.distance,"camera_map":str(pick.map),"actual_floor_y":pick.floor_y,"aim_px":[px.x,px.y],"median_articulation_px_proxy":px.distance_to(px2),"rows":[a,b],"note":"A138 replaces only exact one source root before pair; A143 only its near geometry. All 7 other private trees, collision, root, layout, house and terrain fixed. World LOD other than focus held at inherited stage during camera movement. No Android or final visual claim."})
 if ok:print("A143_ACTUAL_NATIVE_MANGO_PAIR_CAPTURED_REVIEW_REQUIRED")
 return ok
