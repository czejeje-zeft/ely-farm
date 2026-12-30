extends "res://estate_a139_world_courtyard_qa.gd"
## A145 active-game QA: exact A57 original, contact-controlled A57, then A145.
## No production changes. Requires external reviewed native terrain approval.
const SkyProbe=preload("res://sky_a134_ab_probe.gd")
const Grass=preload("res://grass_a145_world_adapter.gd")
var sp:=SkyProbe.new()
var ga:=Grass.new()
var accept:Dictionary={}
var acceptance_sha:String
var accepted_proof:Dictionary={}
var stage_binding:Dictionary={}
var pair_done:=false
var active:=false
var original_cam:Transform3D
var original_cam_local:Transform3D
var original_cam_parent:Node3D
var original_cam_parent_pose:Transform3D
var saved_lawn_stats:Dictionary={}
var saved_buffers:Dictionary={}
var views:Array=[]
func a33_path()->String:return "user://ely-a145-on-accepted-terrain-save.json"
func settings_path()->String:return "user://ely-a145-on-accepted-terrain-settings.json"
func control_path()->String:return "user://ely-a145-on-accepted-terrain-controls.json"
func _ready()->void:
 out139=OS.get_environment("ELY_A139_WORLD_OUT");start139=Time.get_ticks_msec()
 var ap:=OS.get_environment("ELY_A145_ACCEPTED_TERRAIN_RECEIPT")
 var pp:=OS.get_environment("ELY_A145_ACCEPTED_TERRAIN_PROOF")
 var bp:=OS.get_environment("ELY_A139_WORLD_BINDING")
 var rp:=OS.get_environment("ELY_A139_WORLD_REFERENCE")
 var ref:=OS.get_environment("ELY_A145_ACCEPTED_STAGE_REF")
 if out139.is_empty() or ap.is_empty() or pp.is_empty() or bp.is_empty() or rp.is_empty() or not FileAccess.file_exists(ap) or not FileAccess.file_exists(pp) or not FileAccess.file_exists(bp) or not FileAccess.file_exists(rp) or ref.length()!=40:
  fail139("A145 requires explicit accepted actual terrain receipt, raw proof, binding, prior source and exact stage ref");return
 var av:Variant=JSON.parse_string(FileAccess.get_file_as_string(ap))
 var pv:Variant=JSON.parse_string(FileAccess.get_file_as_string(pp))
 var bv:Variant=JSON.parse_string(FileAccess.get_file_as_string(bp))
 if not av is Dictionary or not pv is Dictionary or not bv is Dictionary:
  fail139("A145 accepted reference JSON invalid");return
 accept=av;accepted_proof=pv;stage_binding=bv
 acceptance_sha=FileAccess.get_sha256(ap)
 if accept.get("actual_world_mapping_approved")!=true or accept.get("visual_boundary_review_approved")!=true or accept.get("source_ref")!=ref or accept.get("scenario")!="daylight" or accept.get("variant")!=OS.get_environment("ELY_A139_WORLD_MODE") or OS.get_environment("ELY_A139_WORLD_SCENARIO")!="daylight":
  fail139("A145 explicit accepted visible daylight terrain mapping absent");return
 if accept.get("native_terrain_proof_sha256")!=FileAccess.get_sha256(pp) or accept.get("binding_sha256")!=FileAccess.get_sha256(bp) or accept.get("prior_source_receipt_sha256")!=FileAccess.get_sha256(rp) or accept.get("parent_script_sha256")!=FileAccess.get_sha256("res://estate_a139_world_courtyard_qa.gd") or accept.get("adapter_script_sha256")!=FileAccess.get_sha256("res://a139_world_candidate_adapter.gd"):
  fail139("A145 accepted source or candidate binding hash mismatch");return
 if accepted_proof.get("actual_world")!=true or accepted_proof.get("scenario")!="daylight" or accepted_proof.get("geometry_preserved")!=true or accepted_proof.get("physical_preserved")!=true or accepted_proof.get("a55_preserved")!=true or accepted_proof.get("camera_parity")!=true or not accept.get("raster_size") is Array or accept.raster_size.size()!=2 or not accept.get("source_tile_visible_during_candidate") is bool:
  fail139("A145 actual terrain evidence is incomplete");return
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
func clear_view(eye:Vector3,aim:Vector3)->bool:
 var ray:=PhysicsRayQueryParameters3D.create(eye,aim)
 ray.exclude=[player.get_rid()]
 var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
 return hit.is_empty()
func chosen_pair()->Dictionary:
 # Real A54 site, natural eye-height, 2m/6m actual distance to same target.
 # Deterministic bounded site/azimuth scan, no fake stage asset.
 var candidates:Array=[]
 var box:AABB=a57139.global_transform*a57139.get_aabb()
 for site in lawn_a54.sites:
  var p:Vector3=lawn_a54.to_global(site.position)
  if p.x<box.position.x+2. or p.x>box.end.x-2. or p.z<box.position.z+2. or p.z>box.end.z-2.:continue
  candidates.append({"dist":p.distance_squared_to(original_cam.origin),"p":p})
 candidates.sort_custom(func(a,b):return a.dist<b.dist)
 for i in range(mini(48,candidates.size())):
  var p:Vector3=candidates[i].p
  var aim:=p+Vector3.UP*.06
  for j in range(8):
   var angle:float=float(j)*TAU/8.
   var d:=Vector3(cos(angle),0.,sin(angle))
   var eye2:Vector3=aim+Vector3.UP*1.5+d*sqrt(4.-2.25)
   var eye6:Vector3=aim+Vector3.UP*1.5+d*sqrt(36.-2.25)
   if not clear_view(eye2,aim) or not clear_view(eye6,aim):continue
   return {"p":p,"target":aim,"eye2":eye2,"eye6":eye6}
 return {}
func view_roi(p:Vector3)->Array:
 var points:Array=[]
 for offset in [Vector3(-.55,.05,-.55),Vector3(.55,.05,-.55),Vector3(.55,.05,.55),Vector3(-.55,.05,.55)]:
  var pr:Vector2=cam139.unproject_position(p+offset)
  points.append([pr.x,pr.y])
 return points
func target_tier(p:Vector3)->int:
 var best:float=INF;var tier:int=-1
 for key in lawn_a54.batches:
  var mm:MultiMesh=lawn_a54.batches[key]
  for i in mm.visible_instance_count:
   var wp:Vector3=lawn_a54.to_global(mm.get_instance_transform(i).origin)
   var d:float=wp.distance_to(p)
   if d<best:best=d;tier=int(str(key).get_slice(":",1))
 return tier if best<.001 else -1
func actual_root_rays(root_receipt:Dictionary)->Dictionary:
 var rows:Array=[];var maxerr:float=0.
 for sample0 in root_receipt.cpu_interpolation_samples:
  var xz:Array=sample0.world_xz
  var q:=PhysicsRayQueryParameters3D.create(Vector3(xz[0],sample0.physical_height+.5,xz[1]),Vector3(xz[0],sample0.physical_height-.5,xz[1]))
  q.exclude=[player.get_rid()]
  var hit:Dictionary=get_world_3d().direct_space_state.intersect_ray(q)
  if hit.is_empty() or not hit.collider is Node or hit.collider.get_parent()!=a57139:continue
  var err:float=absf(hit.position.y-float(sample0.physical_height));maxerr=maxf(maxerr,err)
  rows.append({"xz":xz,"ray_y":hit.position.y,"interpolated_y":sample0.physical_height,"embed_y":sample0.root_embed_y,"absolute_delta_m":err})
 return {"ok":rows.size()>=12 and maxerr<=.0005,"actual_a57_ray_count":rows.size(),"max_height_error_m":maxerr,"rows":rows}
func restore_grass()->bool:
 if not active:return true
 var restored:bool=ga.restore()
 # Restore exact local pose, avoiding global->parent inverse floating roundtrip.
 if cam139.get_parent_node_3d()!=original_cam_parent or (is_instance_valid(original_cam_parent) and original_cam_parent.global_transform!=original_cam_parent_pose):return false
 cam139.transform=original_cam_local
 restored=restored and cam139.global_transform==original_cam and cam139.transform==original_cam_local
 # A54 refresh only rewrites visible slots; restore every hidden stale slot
 # as well, rather than claiming full buffer parity from visible transforms.
 for key in saved_buffers:
  var mm:MultiMesh=lawn_a54.batches[key]
  mm.buffer=saved_buffers[key].buffer
  mm.visible_instance_count=saved_buffers[key].visible
 lawn_a54.counts=saved_lawn_stats.counts
 lawn_a54.triangles=saved_lawn_stats.triangles
 lawn_a54.selection_ms=saved_lawn_stats.selection_ms
 lawn_a54.last=saved_lawn_stats.last
 lawn_a54.last_dir=saved_lawn_stats.last_dir
 active=false
 return restored
func reject_grass(reason:String)->bool:
 var restored:=restore_grass()
 return fail139("A145 "+reason+" restore="+str(restored))
func stable_grass(ter:Dictionary,state:Dictionary,mesh_state:Array,vehicles:Dictionary,lit:Dictionary,cam:Transform3D,probe_pose:Transform3D,pu:int)->bool:
 return terrain_receipt()==ter and snapshot139()==state and material_receipt()==mesh_state and vehicle_lod_receipt139()==vehicles and light_receipt()==lit and cam139.global_transform==cam and probe139.global_transform==probe_pose and probe139.update_mode==pu and probe139.reflection_mask==original_mask139 and get_viewport().scaling_3d_scale==1. and get_viewport().msaa_3d==Viewport.MSAA_DISABLED and get_tree().paused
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
func shot139(tag:String)->bool:
 # Inherited candidate installation and strict canonical restoration gates remain.
 # Skip redundant old terrain-only raster calls; use only actual A145 viewport shots.
 if tag!="alternate-probe-on":
  if tag not in ["original-probe-on","original-probe-off","source-owner-magenta","alternate-probe-off","original-restored"]:return reject_grass("unexpected inherited stage "+tag)
  checkpoint139("a145-skip-terrain-only-shot-"+tag);return true
 if pair_done:return reject_grass("duplicate native terrain hook")
 if scenario139!="daylight" or not get_tree().paused or not is_instance_valid(probe139) or not is_instance_valid(tile139) or tile139.is_visible_in_tree()!=accept.source_tile_visible_during_candidate or probe139.reflection_mask!=original_mask139:return reject_grass("accepted terrain state mismatch")
 var terrain:=terrain_receipt()
 if terrain.is_empty():return reject_grass("installed native Terrain3D binding missing")
 var fixed:=snapshot139();var mats:=material_receipt();var vehicles:=vehicle_lod_receipt139();var lit:=light_receipt()
 original_cam=cam139.global_transform;original_cam_local=cam139.transform;original_cam_parent=cam139.get_parent_node_3d()
 if is_instance_valid(original_cam_parent):original_cam_parent_pose=original_cam_parent.global_transform
 var pp:Transform3D=probe139.global_transform;var pu:int=probe139.update_mode
 if fixed.fixtures!=45 or not fixed.facade.all_wall_surfaces_exact_material or fixed.tree_lighting.actual_material_slots!=44 or lit.is_empty():return reject_grass("A55/A122 state mismatch")
 var pick:=chosen_pair()
 if pick.is_empty():return reject_grass("no clear actual 2m/6m lawn view")
 var setup:=ga.setup(self)
 if not setup.ok:return reject_grass("live exact A57/A125 source gate "+str(setup))
 var original_grass:=ga.fixed_receipt()
 for key in lawn_a54.batches:
  var mm:MultiMesh=lawn_a54.batches[key]
  saved_buffers[key]={"buffer":mm.buffer.duplicate(),"visible":mm.visible_instance_count}
 saved_lawn_stats={"counts":lawn_a54.counts.duplicate(),"triangles":lawn_a54.triangles,"selection_ms":lawn_a54.selection_ms,"last":lawn_a54.last,"last_dir":lawn_a54.last_dir}
 active=true
 for dist in [2,6]:
  var eye:Vector3=pick.eye2 if dist==2 else pick.eye6
  cam139.global_position=eye;cam139.look_at(pick.target,Vector3.UP)
  lawn_a54.refresh(true)
  await get_tree().physics_frame
  var camera_pose:Transform3D=cam139.global_transform
  var tier:int=target_tier(pick.p)
  if tier!=0 and dist==2 or tier<=0 and dist==6:return reject_grass("actual focused site LOD "+str(tier)+" at "+str(dist))
  var location_receipt:=ga.fixed_receipt()
  var row:Dictionary={"distance_m":dist,"actual_distance_m":cam139.global_position.distance_to(pick.target),"camera":str(camera_pose),"target":str(pick.target),"target_site_tier":tier,"roi_polygon_pixels":view_roi(pick.p),"fixed":location_receipt,"captures":[]}
  # The third image isolates geometry from per-root contact; A74 color,
  # shading, source photo/normal textures, and both masks equal in control+candidate.
  for k in [0,1,2]:
   if not ga.swap(k):return reject_grass("exact A145 owner swap "+str(k))
   var evidence:Dictionary={}
   if k>0:
    var contact:=ga.root_world_receipt()
    if not contact.ok:return reject_grass("actual visible root/mask receipt")
    var rays:=actual_root_rays(contact)
    if dist==2 and not rays.ok:return reject_grass("actual A57 root ray gate "+str(rays))
    evidence={"contact":contact,"actual_physical_rays":rays}
   if not stable_grass(terrain,fixed,mats,vehicles,lit,camera_pose,pp,pu) or ga.fixed_receipt()!=location_receipt:return reject_grass("pre-raster fixed-state parity")
   var label:String="a145-%dm-"%dist+str(["source-original","a57-contact-control","candidate-contact"][k])
   if not await super.shot139(label):
    restore_grass();return false
   var shot:Dictionary=shots139.back()
   if not exact_native_raster_size(shot) or shot.frames_observed<4 or shot.msaa_3d!=0 or not stable_grass(terrain,fixed,mats,vehicles,lit,camera_pose,pp,pu) or ga.fixed_receipt()!=location_receipt:return reject_grass("raw shot or post-raster matched-state parity")
   row.captures.append({"shot":shot,"grass":ga.proof(),"root_evidence":evidence})
  if not ga.restore():return reject_grass("per-view source material/mesh restoration")
  views.append(row)
 # Persist completed measured native root/LOD/camera/raster receipts even if
 # strict final restoration later fails; never label these final acceptance.
 if not write139("a145-actual-views-pre-restore.json",{"actual_world":true,"qa_only":true,"final_restore_pending":true,"candidate_visual_acceptance_pending":true,"views":views,"physical_guard":setup,"terrain":terrain,"source_snapshot_sha256":digest139(fixed)}):return reject_grass("persist actual native per-view receipts")
 var restored:=restore_grass()
 var actual_grass:=ga.fixed_receipt()
 var after_snapshot:=snapshot139()
 var drift:Array=[]
 for k in fixed:
  if fixed[k]!=after_snapshot.get(k):drift.append(k)
 var flags:Dictionary={"restore_function":restored,"full_grass_owner_buffers_exact":actual_grass==original_grass,"camera_local_exact":cam139.transform==original_cam_local,"camera_global_exact":cam139.global_transform==original_cam,"camera_parent_exact":cam139.get_parent_node_3d()==original_cam_parent and (not is_instance_valid(original_cam_parent) or original_cam_parent.global_transform==original_cam_parent_pose),"terrain_exact":terrain_receipt()==terrain,"canonical_snapshot_exact":after_snapshot==fixed,"material_owners_exact":material_receipt()==mats,"vehicle_lod_exact":vehicle_lod_receipt139()==vehicles,"lighting_clock_exact":light_receipt()==lit,"probe_pose_exact":probe139.global_transform==pp,"probe_update_exact":probe139.update_mode==pu,"probe_mask_exact":probe139.reflection_mask==original_mask139,"viewport_scale_exact":get_viewport().scaling_3d_scale==1.,"msaa_disabled":get_viewport().msaa_3d==Viewport.MSAA_DISABLED,"tree_paused":get_tree().paused}
 var restored_exact:bool=true
 for k in flags:
  if flags[k]!=true:restored_exact=false
 if not write139("a145-final-restoration-receipt.json",{"ok":restored_exact,"flags":flags,"canonical_snapshot_changed_fields":drift,"source_grass":original_grass,"restored_grass":actual_grass,"camera_expected_local":str(original_cam_local),"camera_actual_local":str(cam139.transform),"camera_expected_world":str(original_cam),"camera_actual_world":str(cam139.global_transform)}):return reject_grass("persist strict final restore receipt")
 if not restored_exact or not stable_grass(terrain,fixed,mats,vehicles,lit,original_cam,pp,pu):return reject_grass("original source camera, LOD, lighting or owner restore differs; see field-level restoration receipt")
 pair_done=true
 var ok:=write139("a145-grass-pair-proof.json",{"actual_world":true,"qa_only":true,"candidate_visual_acceptance_pending":true,"accepted_stage_ref":accept.source_ref,"accepted_terrain_receipt_sha256":acceptance_sha,"actual_terrain_fixed":terrain,"original_grass_restored":true,"parent_snapshot_sha256":digest139(fixed),"source_A74_fragment_retained_except_common_mask_discard":true,"base_control_exact_position_uv_color_index":true,"paired_wind_frozen_zero":true,"visibility_only_local_lawn_near":true,"physical_guard":setup,"views":views,"notes":"Source original retained for separate contact control comparison. Other world LOD held fixed during camera moves, lawn refreshed at actual camera. Original source camera and LOD restored before parent canonical gate. No game performance or physical Android claim."})
 if ok:print("A145_ACTUAL_NATIVE_GRASS_PAIR_CAPTURED_REVIEW_REQUIRED")
 return ok
