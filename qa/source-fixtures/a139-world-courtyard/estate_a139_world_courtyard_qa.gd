extends "res://estate_integrated_a124_farm_life_review.gd"
## Opt-in native source/compare gate. No default scene, no saves or physical changes.
const Inspect=preload("res://terrain_sampler_a136.gd")
const TILE=Rect2(-92.,-109.,38.,50.)
const ROLES=["grass_detail","grass_normal","grass_rough","grass_height","earth_detail","earth_normal","earth_rough","earth_height","road_color","road_normal","road_rough","road_height","ground_macro","bed_mask","cultivated_mask","shade_map","contact_map"]
var inspector:=Inspect.new()
var out139:String
var mode139:String
var scenario139:String
var start139:int
var shots139:Array=[]
var checkpoints139:Array=[]
var aborted139:bool=false
var tile139:MeshInstance3D
var a57139:MeshInstance3D
var original139:ShaderMaterial
var probe139:ReflectionProbe
var cam139:Camera3D
var alternate139:Node3D
var original_mask139:int
var original_update139:int
var owners_captured139:bool=false
var settled_snapshot_sha139:String=""
var settled_rays139:Array=[]
var settled_vehicle_receipt139:Dictionary={}
func a33_path()->String:return "user://ely-a139-mapped-courtyard-qa-save.json"
func settings_path()->String:return "user://ely-a139-mapped-courtyard-qa-settings.json"
func control_path()->String:return "user://ely-a139-mapped-courtyard-qa-controls.json"
func write_a30_save()->bool:return false
func fail139(reason:String)->bool:
 aborted139=true
 if owners_captured139 and is_instance_valid(tile139) and is_instance_valid(original139):
  tile139.material_override=original139;tile139.show()
 if owners_captured139 and is_instance_valid(probe139):
  probe139.reflection_mask=original_mask139;probe139.update_mode=original_update139
 if is_instance_valid(alternate139):alternate139.queue_free()
 var f:FileAccess=FileAccess.open(out139.path_join("REJECTED.json"),FileAccess.WRITE) if not out139.is_empty() else null
 if f:f.store_string(JSON.stringify({"reason":reason,"checkpoints":checkpoints139}));f.close()
 push_error("A139_WORLD_QA_REJECTED "+reason);get_tree().quit(1);return false
func checkpoint139(tag:String)->void:
 var row:Dictionary={"tag":tag,"elapsed_ms":Time.get_ticks_msec()-start139}
 checkpoints139.append(row);print("A139_WORLD_CHECKPOINT ",JSON.stringify(row))
 if not out139.is_empty():
  var f:=FileAccess.open(out139.path_join("checkpoints.json"),FileAccess.WRITE)
  if f:f.store_string(JSON.stringify(checkpoints139,"\t"));f.close()
func json139(value:Variant)->Variant:return JSON.parse_string(JSON.stringify(value))
func write139(name:String,value:Variant)->bool:
 var f:=FileAccess.open(out139.path_join(name),FileAccess.WRITE)
 if not f:return fail139("write "+name)
 f.store_string(JSON.stringify(value,"\t"));f.close();return true
func digest139(value:Variant)->String:
 return JSON.stringify(value).sha256_text()
func _ready()->void:
 start139=Time.get_ticks_msec()
 out139=OS.get_environment("ELY_A139_WORLD_OUT")
 mode139=OS.get_environment("ELY_A139_WORLD_MODE")
 scenario139=OS.get_environment("ELY_A139_WORLD_SCENARIO")
 if DisplayServer.get_name()=="headless" or out139.is_empty() or mode139 not in ["source","r1","r2"] or scenario139 not in ["daylight","overcast","night"]:
  fail139("explicit native output/mode/scenario required");return
 if DirAccess.make_dir_recursive_absolute(out139)!=OK:
  fail139("output unavailable");return
 if FileAccess.file_exists(a33_path()) or FileAccess.file_exists(settings_path()) or FileAccess.file_exists(control_path()):
  fail139("fresh isolated user sandbox required");return
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 checkpoint139("inherited-ready-start")
 await super._ready()
 checkpoint139("inherited-ready-complete")
 if not simulation_fault.is_empty() or not lawn_pbr_proof_a125r2.applied or not source_ready8 or not source_ready12:
  fail139("actual FarmLife source not ready");return
 call_deferred("run139")
func seek139()->Dictionary:
 var day:int=10 if scenario139=="overcast" else 25
 var hour:int=21 if scenario139=="night" else 11
 var minute:int=0 if scenario139=="night" else 30
 var t:float=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":day,"hour":hour,"minute":minute,"second":0}))
 var st:Dictionary=simulation_climate.clock.state()
 st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
 if not simulation_climate.clock.restore(st):return {}
 simulation_climate._sync();simulation_climate.running=false
 climate_director.apply_sample();var sample:Dictionary=simulation_climate.sample()
 geometry.update_weather_appearance(sample);apply_a55_sample(sample)
 var cloud:float=13.5 if scenario139=="daylight" else (97.5 if scenario139=="overcast" else 98.)
 var ghi:float=794. if scenario139=="daylight" else (515. if scenario139=="overcast" else 0.)
 if absf(float(sample.cloud_cover_pct)-cloud)>.01 or absf(float(sample.solar_wm2)-ghi)>.01:return {}
 return sample
func a57_visual_floor139()->Dictionary:
 # Actual A57 base uses the courtyard A125 material override. Its exact
 # shader only displaces VERTEX.y inside micro_patch and that branch clamps
 # local y>=.001. Verify real active base/micro material owners and transforms,
 # not just the undisplaced collision mesh bounds.
 var sh_sha:String="320311a4a2270863a47a30eca970697493243045910d6da639c27d3c80f931f7"
 var sh_path:String="res://courtyard_a125r2_lawn_pbr_candidate.gdshader"
 var m:ShaderMaterial=a57139.material_override as ShaderMaterial
 var bounds:AABB=a57139.global_transform*a57139.get_aabb()
 var floor_y:float=bounds.position.y;var patches:Array=[]
 var origin:=Vector2(a57139.global_position.x,a57139.global_position.z)
 var corner:=Vector2(bounds.position.x,bounds.position.z)-origin
 var extent:=Vector2(bounds.size.x,bounds.size.z)
 if not m or not m.shader or m.shader.resource_path!=sh_path or m.shader.code.sha256_text()!=sh_sha or m.get_shader_parameter("micro_patch")==true:return {"ok":false,"reason":"unexpected active A57 base shader/vertex displacement"}
 if m.get_shader_parameter("estate_origin_world")!=origin or Vector2(m.get_shader_parameter("control_corner")).distance_to(corner)>.0001 or Vector2(m.get_shader_parameter("control_size")).distance_to(extent)>.0001:return {"ok":false,"reason":"actual A57 control rectangle does not match physical source bounds"}
 var active_count:int=0
 for node in [micro60.near_node,micro60.medium_node]:
  var mesh:MeshInstance3D=node as MeshInstance3D
  if not mesh:return {"ok":false,"reason":"A57 micro mesh unavailable"}
  var mat:ShaderMaterial=mesh.material_override as ShaderMaterial
  if not mat or not mat.shader or mat.shader.resource_path!=sh_path or mat.shader.code.sha256_text()!=sh_sha or mat.get_shader_parameter("micro_patch")!=true or not mesh.global_basis.is_equal_approx(Basis.IDENTITY):return {"ok":false,"reason":"unexpected exact A57 micro shader/vertex transform"}
  var lower:float=mesh.global_position.y+.001
  if mat.get_shader_parameter("estate_origin_world")!=origin or Vector2(mat.get_shader_parameter("control_corner")).distance_to(corner)>.0001 or Vector2(mat.get_shader_parameter("control_size")).distance_to(extent)>.0001:return {"ok":false,"reason":"actual A57 micro control rectangle differs"}
  if mesh.is_visible_in_tree():floor_y=minf(floor_y,lower);active_count+=1
  patches.append({"name":str(mesh.name),"visible":mesh.is_visible_in_tree(),"shader":mat.shader.resource_path,"shader_sha256":mat.shader.code.sha256_text(),"clamped_world_y_floor":lower})
 var clip_enabled:bool=m.get_shader_parameter("clip_enabled")==true
 var ok:bool=a57139.is_visible_in_tree() and floor_y-tile139.global_position.y>=.0005 and active_count==(2 if clip_enabled else 0)
 return {"ok":ok,"base_shader":m.shader.resource_path,"base_shader_sha256":m.shader.code.sha256_text(),"base_micro_patch":m.get_shader_parameter("micro_patch"),"base_clip_enabled":m.get_shader_parameter("clip_enabled"),"base_mesh_floor_y":bounds.position.y,"visible_micro_patches":patches,"visual_floor_min_y":floor_y,"control_origin":str(origin),"control_corner":str(corner),"control_extent":str(extent),"active_micro_count":active_count,"clip_owner_consistent":active_count==(2 if clip_enabled else 0)}
func snapshot139()->Dictionary:
 # Hash source identities/transforms without serializing or changing gameplay.
 var bodies:Array=[]
 for n in find_children("*","CollisionShape3D",true,false):
  var c:CollisionShape3D=n as CollisionShape3D
  var p:CollisionObject3D=c.get_parent() as CollisionObject3D
  bodies.append([str(c.get_path()),str(c.global_transform),c.disabled,c.shape.get_instance_id() if c.shape else 0,p.collision_layer if p else 0,p.collision_mask if p else 0])
 var meshes:Array=[]
 for n in geometry.find_children("*","MeshInstance3D",true,false):
  var mi:MeshInstance3D=n as MeshInstance3D
  meshes.append([str(mi.get_path()),str(mi.global_transform),mi.mesh.get_instance_id() if mi.mesh else 0,mi.layers,mi.cast_shadow])
 var roots:Array=[]
 for t:TreeA26 in home.dynamic_trees:roots.append([str(t.get_path()),str(t.global_transform)])
 var lawn:Array=[]
 for q in lawn_a54.sites:lawn.append(str(q.position))
 var goods:Dictionary=shared_runtime.director.goods.state()
 var inventory:Dictionary=shared_runtime.call("tool_inventory_state")
 return {"collision_count":bodies.size(),"collision_records":bodies,"collision_identity_sha256":digest139(bodies),"visual_mesh_count":meshes.size(),"mesh_records":meshes,"visual_geometry_sha256":digest139(meshes),"tree_root_count":roots.size(),"tree_records":roots,"tree_roots_sha256":digest139(roots),"lawn_root_count":lawn.size(),"lawn_roots_sha256":digest139(lawn),"stone_positions_sha256":digest139(home.stone_positions),"a57_visible":a57139.is_visible_in_tree(),"a57_mesh_id":a57139.mesh.get_instance_id(),"a57_material_id":a57139.material_override.get_instance_id() if a57139.material_override else 0,"a57_micro_material_ids":[micro60.near_mat.get_instance_id(),micro60.medium_mat.get_instance_id()],"a57_visual_source_floor":a57_visual_floor139(),"facade":home.house.facade_a55_proof(),"fixtures":lights_a55.fixture_count,"goods_sha256":digest139(goods),"inventory_sha256":digest139(inventory),"clock":simulation_climate.clock.state(),"tree_lighting":tree_light_a122.proof()}
func ray139(points:Array[Vector2])->Array:
 var rows:Array=[]
 var space:PhysicsDirectSpaceState3D=get_world_3d().direct_space_state
 for xz:Vector2 in points:
  var q:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,1.1,xz.y),Vector3(xz.x,-1.,xz.y))
  q.exclude=[player.get_rid()]
  var hit:Dictionary=space.intersect_ray(q)
  if hit.is_empty():
   rows.append({"xz":[xz.x,xz.y],"hit":false})
  else:
   var body:Node=hit.collider as Node
   rows.append({"xz":[xz.x,xz.y],"hit":true,"position":str(hit.position),"normal":str(hit.normal),"path":str(body.get_path()) if body else "non_node","is_a57":body!=null and body.get_parent()==a57139,"is_physical_road":body!=null and str(body.get_parent().name).begins_with("PhysicalRuttedFarmLane")})
 return rows
func state_gate139(tag:String,before:Dictionary,physical_before:Array,points:Array[Vector2],camera_pose:Transform3D,probe_pose:Transform3D,expected_tile_visible:bool,expected_update:int)->bool:
 var after:Dictionary=snapshot139();var after_rays:Array=ray139(points)
 var fields:Dictionary={};var differences:Array=[]
 for key in before:
  fields[key]=after.has(key) and before[key]==after[key]
  if not fields[key]:differences.append(key)
 var flags:Dictionary={"all_snapshot_fields_exact":differences.is_empty(),"direct_rays_exact":after_rays==physical_before,"camera_exact":cam139.global_transform==camera_pose,"probe_pose_exact":probe139.global_transform==probe_pose,"source_material_exact":tile139.material_override==original139,"tile_visibility_expected":tile139.is_visible_in_tree()==expected_tile_visible,"probe_mask_exact":probe139.reflection_mask==original_mask139,"probe_update_expected":probe139.update_mode==expected_update,"diagnostic_tree_paused":get_tree().paused,"vehicle_lod_metrics_exact":vehicle_lod_receipt139()==settled_vehicle_receipt139}
 var ok:bool=true
 for flag in flags:
  if not flags[flag]:ok=false
 # Persist actual changed records (full after snapshot and rays) before any rejection.
 var details:Dictionary={"tag":tag,"ok":ok,"field_equal":fields,"changed_fields":differences,"flags":flags,"before_rays":physical_before,"after_rays":after_rays,"after_snapshot":after,"camera_before":str(camera_pose),"camera_after":str(cam139.global_transform),"probe_before":str(probe_pose),"probe_after":str(probe139.global_transform),"mask_before":original_mask139,"mask_after":probe139.reflection_mask,"update_expected":expected_update,"update_after":probe139.update_mode,"root_process_mode":process_mode}
 if not write139("state-"+tag+".json",details):return false
 print("A139_WORLD_CANONICAL_STATE_GATE ",JSON.stringify({"tag":tag,"ok":ok,"changed_fields":differences,"flags":flags}))
 return ok
func vehicle_lod_receipt139()->Dictionary:
 var owners:Dictionary={};var brokers:Array=[];var pending:int=0;var task_count:int=0;var owner_duplicate:bool=false
 for node in geometry.find_children("*","Node3D",true,false):
  if node is VehicleLodA51:
   var lod:VehicleLodA51=node
   var row:Dictionary=lod.metrics();var id:String=str(row.id)
   if owners.has(id):owner_duplicate=true
   owners[id]=row;pending+=int(row.pending_low_requests)
 for node in get_tree().get_nodes_in_group("vehicle_low_request_brokers"):
  var broker:Node=node
  var tasks:Variant=broker.get("tasks")
  if not tasks is Dictionary:
   brokers.append({"path":str(broker.get_path()),"invalid_tasks":true});task_count+=1;continue
  var rows:Array=[]
  for path in tasks:
   var tickets:Array=[]
   for ticket in tasks[path]:
    var receiver:WeakRef=ticket.get("receiver") as WeakRef
    var target:Node=receiver.get_ref() as Node if receiver else null
    tickets.append({"receiver":str(target.get_path()) if is_instance_valid(target) and target.is_inside_tree() else "released","tier":int(ticket.get("tier",-1))})
   rows.append({"resource":str(path),"status":ResourceLoader.load_threaded_get_status(str(path)),"tickets":tickets})
  task_count+=rows.size()
  brokers.append({"path":str(broker.get_path()),"mode":broker.process_mode,"queued_for_deletion":broker.is_queued_for_deletion(),"tasks":rows})
 return {"owners":owners,"owner_duplicate":owner_duplicate,"broker_count":brokers.size(),"brokers":brokers,"broker_tasks":task_count,"pending_low_requests":pending}
func settle_vehicle_lod139(points:Array[Vector2],timeout_ms:int=90000)->bool:
 # Source root stays PAUSABLE/INHERIT. Only the real asynchronous loader's
 # existing PROCESS_MODE_ALWAYS broker finishes outstanding requests.
 var start:int=Time.get_ticks_msec()
 var initial:Dictionary=vehicle_lod_receipt139();var observed:Array=[{"elapsed_ms":0,"receipt":initial}]
 var expected:Array=["desert-performance-pickup","flagship-luxury-saloon","grand-touring-bike","jump-dirt-bike","luxury-suv","race-sport-bike"]
 var ids:Array=initial.owners.keys();ids.sort()
 if not get_tree().paused or initial.owner_duplicate or ids!=expected:
  write139("vehicle-lod-settle.json",{"ok":false,"reason":"unexpected source vehicle LOD owner identity or tree not paused","initial":initial,"expected":expected})
  return fail139("exact six source vehicle LOD owners required")
 var initial_geo:Dictionary=snapshot139();var initial_rays:Array=ray139(points);var initial_camera:Transform3D=cam139.global_transform;var initial_probe:Transform3D=probe139.global_transform;var current:Dictionary=initial
 checkpoint139("vehicle-lod-broker-settle-start")
 while current.broker_count>0 or current.broker_tasks>0 or current.pending_low_requests>0:
  if Time.get_ticks_msec()-start>timeout_ms:
   write139("vehicle-lod-settle.json",{"ok":false,"reason":"bounded broker drain timeout","initial":initial,"last":current,"observations":observed})
   return fail139("bounded actual vehicle LOD broker not settled")
  await get_tree().process_frame
  var next:Dictionary=vehicle_lod_receipt139()
  if next!=current:observed.append({"elapsed_ms":Time.get_ticks_msec()-start,"receipt":next})
  current=next
 # The group must actually be empty: a queued-for-delete broker with no
 # tasks is not yet a settled source baseline. Check actual owner metrics.
 var settled:Dictionary=current
 ids=settled.owners.keys();ids.sort()
 var failures:Array=[]
 if ids!=expected or settled.owner_duplicate:failures.append("owner identity changed")
 for id in expected:
  var row:Dictionary=settled.owners.get(id,{})
  if row.is_empty():failures.append(id+" missing");continue
  var prior:Dictionary=initial.owners[id]
  if int(row.load_failures)!=int(prior.load_failures):failures.append(id+" load failure count changed")
  if int(row.pending_low_requests)!=0 or int(row.lod)!=int(row.desired_lod):failures.append(id+" displayed LOD not exact desired")
 var stable_a:Dictionary=snapshot139();var stable_rays_a:Array=ray139(points)
 # Wait real native render/process frames at the exact frozen camera. This
 # is not a time-only guess: require all loader and source fields identical.
 for frame in range(4):
  if Time.get_ticks_msec()-start>timeout_ms:
   write139("vehicle-lod-settle.json",{"ok":false,"reason":"bounded post-load stability timeout","initial":initial,"last":settled,"observations":observed})
   return fail139("bounded vehicle LOD baseline stability timeout")
  await get_tree().process_frame
 await get_tree().physics_frame
 var final:Dictionary=vehicle_lod_receipt139();var stable_b:Dictionary=snapshot139();var stable_rays_b:Array=ray139(points)
 var stable:bool=stable_a==stable_b;var unchanged_metrics:bool=settled==final
 var rays_stable:bool=initial_rays==stable_rays_a and stable_rays_a==stable_rays_b
 var first_mesh:Dictionary={};var last_mesh:Dictionary={}
 for row in initial_geo.mesh_records:first_mesh[row[0]]=row
 for row in stable_b.mesh_records:last_mesh[row[0]]=row
 var changed_existing:Array=[];var added:Array=[]
 for path in first_mesh:
  if not last_mesh.has(path) or first_mesh[path]!=last_mesh[path]:changed_existing.append(path)
 for path in last_mesh:
  if not first_mesh.has(path):added.append(last_mesh[path])
 var nonmesh_drift:Array=[]
 for field in initial_geo:
  if field in ["visual_mesh_count","mesh_records","visual_geometry_sha256"]:continue
  if initial_geo[field]!=stable_b[field]:nonmesh_drift.append(field)
 # Before the baseline the broker is permitted to finish real new mesh
 # instantiation. No existing mesh is removed/changed and no other source
 # field may drift. After the baseline all fields are exact, including all meshes.
 var ok:bool=failures.is_empty() and stable and unchanged_metrics and rays_stable and changed_existing.is_empty() and nonmesh_drift.is_empty() and final.broker_count==0 and final.broker_tasks==0 and final.pending_low_requests==0 and get_tree().paused and cam139.global_transform==initial_camera and probe139.global_transform==initial_probe and Time.get_ticks_msec()-start<=timeout_ms
 var settlement:Dictionary={"ok":ok,"elapsed_ms":Time.get_ticks_msec()-start,"timeout_ms":timeout_ms,"initial":initial,"settled":settled,"final":final,"observations":observed,"owner_failures":failures,"exact_snapshot_stable":stable,"exact_owner_metrics_stable":unchanged_metrics,"exact_direct_rays_stable":rays_stable,"stable_rays":stable_rays_b,"initial_rays":initial_rays,"existing_mesh_changes":changed_existing,"added_mesh_records":added,"prebaseline_nonmesh_drift":nonmesh_drift,"camera_exact":cam139.global_transform==initial_camera,"probe_pose_exact":probe139.global_transform==initial_probe,"initial_mesh_count":initial_geo.visual_mesh_count,"initial_mesh_sha256":initial_geo.visual_geometry_sha256,"stable_mesh_count":stable_b.visual_mesh_count,"stable_mesh_sha256":stable_b.visual_geometry_sha256,"stable_snapshot_sha256":digest139(stable_b),"initial_collision_sha256":initial_geo.collision_identity_sha256,"stable_collision_sha256":stable_b.collision_identity_sha256,"post_drain_process_frames":4,"tree_paused":get_tree().paused}
 if not ok:
  settlement["first_snapshot"]=stable_a;settlement["last_snapshot"]=stable_b
 if not write139("vehicle-lod-settle.json",settlement):return false
 print("A139_WORLD_VEHICLE_LOD_SETTLED ",JSON.stringify({"ok":ok,"initial_pending":initial.pending_low_requests,"final_pending":final.pending_low_requests,"initial_meshes":initial_geo.visual_mesh_count,"settled_meshes":stable_b.visual_mesh_count,"exact_snapshot_stable":stable,"load_failures":failures}))
 if not ok:return fail139("exact vehicle LOD post-load baseline not stable")
 settled_snapshot_sha139=settlement.stable_snapshot_sha256;settled_rays139=stable_rays_b;settled_vehicle_receipt139=final
 checkpoint139("vehicle-lod-broker-settle-done")
 return true
func world_receipt139(sample:Dictionary,protected:Rect2)->Dictionary:
 var material:Dictionary=json139(inspector.inspect(original139))
 var params:Dictionary=inspector.params(original139)
 var declarations:Dictionary={}
 for row in inspector.decl(original139.shader):declarations[row.name]=row
 var roles:Dictionary={};var samplers:Dictionary={};var unbound:Dictionary={};var dynamic_payloads:Dictionary={};var unresolved:Array=[]
 var uniforms:Dictionary={}
 var engine:Dictionary=Engine.get_version_info()
 var fallback_engine:bool=engine.get("hash","")=="6b1d9928daae3867beddb1110a99468b4b09cf34" and RenderingServer.get_current_rendering_method()=="gl_compatibility"
 for k in params:
  if declarations.has(k):continue
  if params[k] is Resource:continue
  uniforms[k]=json139(params[k])
 # Include all 27 declared samplers. In particular, distinguish missing
 # grass_rough/grass_ao from files and the two source-created lawn textures.
 for row in material.textures:
  var name:String=str(row.name)
  var declaration:Dictionary=declarations[name]
  var path:String=str(row.image.get("path","")).trim_prefix("res://")
  var entry:Dictionary={"kind":"unresolved","qualifiers":row.qualifiers,"declaration":declaration.decl,"path":path}
  var bound:Texture2D=params.get(name) as Texture2D
  if bound==null:
   var shader_default:Texture2D=original139.shader.get_default_texture_parameter(name)
   # Exact Godot 4.8 GLES3 MaterialData::get_default_texture_id defaults
   # sampler2D with these filter/repeat-only hints to DEFAULT_GL_TEXTURE_WHITE.
   # No file, source mip bytes or substitution is fabricated.
   if name in ["grass_rough","grass_ao"] and shader_default==null and row.image.is_empty() and str(row.qualifiers)=="filter_linear_mipmap_anisotropic,repeat_enable" and fallback_engine:
    entry["kind"]="unbound_renderer_default_white";entry["material_parameter_null"]=true;entry["shader_default_texture_null"]=true;entry["rgba"]=[1.,1.,1.,1.];entry["raw_file"]=false;entry["engine_default_source"]="godot 6b1d9928daae3867beddb1110a99468b4b09cf34 drivers/gles3/storage/material_storage.cpp MaterialData::get_default_texture_id";entry["engine_source_sha256"]="612933ea6fcadb265f5b719f0cd8fc56051af6cce466d495996e69e171f3e99f"
    unbound[name]=entry.duplicate(true)
   else:
    entry["reason"]="unexpected null texture or shader default";entry["shader_default_texture_null"]=shader_default==null
  elif name in ["lawn_coverage125","lawn_pbr125"]:
   var im:Image=bound.get_image()
   if path.is_empty() and im and not im.is_empty():
    var data:PackedByteArray=im.get_data();var filename:String="runtime-"+name+".bin"
    var df:FileAccess=FileAccess.open(out139.path_join(filename),FileAccess.WRITE)
    if df:
     df.store_buffer(data);df.close()
     entry["kind"]="runtime_generated";entry["filename"]=filename;entry["sha256"]=inspector.digest(data);entry["bytes"]=data.size();entry["format"]=im.get_format();entry["size"]=str(im.get_size());entry["mips"]=im.get_mipmap_count();entry["not_candidate_equivalence"]=true
     if entry.sha256!=row.image.get("sha256","") or entry.bytes!=row.image.get("bytes",-1):entry["kind"]="unresolved";entry["reason"]="dynamic image fingerprint differs"
     else:dynamic_payloads[name]=entry.duplicate(true)
   if entry.kind=="unresolved" and not entry.has("reason"):entry["reason"]="dynamic source path/image/write unavailable"
  elif not path.is_empty() and path.begins_with("assets/generated/") and FileAccess.file_exists("res://"+path) and not row.image.is_empty():
   var f:=FileAccess.open("res://"+path,FileAccess.READ)
   if f:
    entry["kind"]="raw_file";entry["raw_sha256"]=FileAccess.get_sha256("res://"+path);entry["bytes"]=f.get_length();entry["decoded_mip_sha256"]=row.image.sha256;entry["decoded_bytes"]=row.image.bytes;entry["format"]=row.image.format;entry["mips"]=row.image.mips;entry["size"]=row.image.size;f.close()
   else:entry["reason"]="raw texture unreadable"
  else:entry["reason"]="unexpected source path or image unavailable"
  samplers[name]=entry
  if name in ROLES:roles[name]=entry.duplicate(true)
  if entry.kind=="unresolved":unresolved.append({"name":name,"entry":entry})
 var role_complete:bool=roles.size()==ROLES.size() and samplers.size()==27 and material.count==27 and dynamic_payloads.size()==2 and unresolved.is_empty()
 # The actual A66 global micro installation rewrites even the Rev07 courtyard
 # material to Grass001 displacement; never replace that receipt with Grass005.
 var expected_height:bool=roles.get("grass_height",{}).get("path","")=="assets/generated/pasture-a22/Grass001-displacement.jpg"
 var expected_bound:bool=unbound.is_empty() and roles.get("grass_rough",{}).get("path","")=="assets/generated/pasture-a22/Grass001-roughness.jpg" and samplers.get("grass_ao",{}).get("path","")=="assets/generated/pasture-a22/Grass001-ambientocclusion.jpg"
 var a57_visual:Dictionary=a57_visual_floor139()
 var complete:bool=role_complete and expected_height and expected_bound and a57_visual.get("ok",false)
 var a57_bounds:AABB=a57139.global_transform*a57139.get_aabb()
 var contract:Dictionary={"protected_a57_y_min":a57_bounds.position.y,"protected_a57_y_max":a57_bounds.end.y,"protected_a57_visual_owner":a57_visual,"source_shader_sha256":material.sha256,"source_tile_path":str(tile139.get_path()),"tile_world":[TILE.position.x,TILE.position.y,TILE.size.x,TILE.size.y],"base_y":tile139.global_position.y,"protected_a57_world_rect":[protected.position.x,protected.position.y,protected.size.x,protected.size.y],"roles":roles,"material_receipt":material,"samplers":samplers,"unbound_samplers":unbound,"unresolved_samplers":unresolved,"actual_world_source_mapping_complete":complete,"candidate_mapping_ready":complete,"grass_height_source_overwrite_expected":expected_height,"expected_bound_classification":expected_bound,"runtime_source_payloads":dynamic_payloads,"uniforms":uniforms,"relief_strength":params.get("relief_strength",null),"contact_strength":params.get("contact_strength",null),"wetness":params.get("wetness",params.get("rain_wetness",null)),"scenario":scenario139,"weather_sample":json139(sample),"clock_state":json139(simulation_climate.clock.state())}
 var result:Dictionary=contract.duplicate(true);result["actual_world"]=true;result["fixture_not_world"]=false;result["contract_sha256"]=digest139(contract);result["source_contract"]=contract
 print("A139_WORLD_ACTUAL_MATERIAL_CLASSIFICATION ",JSON.stringify({"complete":complete,"expected_grass_height":expected_height,"unbound":unbound.keys(),"unresolved":unresolved,"sampler_count":samplers.size(),"role_count":roles.size(),"runtime_count":dynamic_payloads.size()}))
 return result
func shot139(tag:String)->bool:
 checkpoint139("shot-"+tag+"-start")
 var counter:Array[int]=[0]
 var callback:=func():counter[0]+=1
 RenderingServer.frame_post_draw.connect(callback)
 var until:int=Time.get_ticks_msec()+45000
 var timings:Array[float]=[];var prev:int=Time.get_ticks_usec();var last_count:int=0
 while counter[0]<4:
  await get_tree().process_frame
  if Time.get_ticks_msec()>until:
   RenderingServer.frame_post_draw.disconnect(callback);return fail139("native frame wait "+tag)
  if counter[0]>last_count:
   var now:int=Time.get_ticks_usec();timings.append(float(now-prev)/1000.);prev=now;last_count=counter[0]
 RenderingServer.frame_post_draw.disconnect(callback)
 var im:Image=get_viewport().get_texture().get_image()
 if not im or im.is_empty() or im.save_png(out139.path_join(tag+".png"))!=OK:return fail139("native capture "+tag)
 timings.sort()
 var row:Dictionary={"tag":tag,"camera":str(cam139.global_transform),"clock":simulation_climate.clock.game_ms,"size":[im.get_width(),im.get_height()],"frames_observed":counter[0],"msaa_3d":get_viewport().msaa_3d,"frame_ms_samples":timings,"frame_ms_p95":timings[mini(timings.size()-1,ceili(timings.size()*.95)-1)] if not timings.is_empty() else -1.,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
 shots139.append(row);checkpoint139("shot-"+tag+"-done");return write139("shots.json",shots139)
func run139()->void:
 checkpoint139("run-start")
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false)
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false);player.set_control(false)
 Engine.max_fps=0;get_window().size=Vector2i(1280,700);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 checkpoint139("seek-start")
 var sample:Dictionary=seek139()
 if sample.is_empty():fail139("historical cloud/solar sample mismatch");return
 checkpoint139("seek-done")
 var focal:TreeA26=null
 for tree:TreeA26 in home.dynamic_trees:
  if tree.global_position.distance_to(Vector3(-81.3,-.07,-72.))<.1:focal=tree;break
 if not focal:fail139("exact source mango missing");return
 checkpoint139("staged-view-start")
 await staged_view(Vector2(125.3,47.4),focal.global_position+Vector3.UP*focal.height*.46)
 checkpoint139("staged-view-done")
 checkpoint139("refresh-lawn-start");lawn_a54.refresh(true);checkpoint139("refresh-lawn-done")
 checkpoint139("refresh-stream-start");stream_a54.refresh(true);checkpoint139("refresh-stream-done")
 checkpoint139("refresh-micro-start");micro60.refresh(true);checkpoint139("refresh-micro-done")
 checkpoint139("refresh-mask-start");gm66.refresh(true);checkpoint139("refresh-mask-done")
 checkpoint139("refresh-gravel-start");gravel66.refresh(true);checkpoint139("refresh-gravel-done")
 checkpoint139("refresh-trees-start");trees86.refresh(true);checkpoint139("refresh-trees-done")
 # Real simulation is paused only for this isolated camera comparison; source collision objects remain enabled.
 get_tree().paused=true
 await get_tree().physics_frame
 checkpoint139("qa-tree-paused")
 cam139=get_viewport().get_camera_3d();if not cam139:fail139("current camera missing");return
 focal.update_state(cam139.global_position.distance_to(focal.global_position+Vector3.UP*focal.height*.28),true)
 if gm66.active or focal.state!=0:fail139("exact source LOD owner mismatch");return
 tile139=geometry.get_node_or_null("Rev07_M1_CourtyardRelief") as MeshInstance3D
 var a57_nodes:Array[Node]=find_children("OpaqueHeightfieldActualGeometry","MeshInstance3D",true,false)
 if not tile139 or not tile139.mesh is PlaneMesh or (tile139.mesh as PlaneMesh).size!=TILE.size or a57_nodes.size()!=1:fail139("exact Rev07/A57 owner mismatch");return
 a57139=a57_nodes[0] as MeshInstance3D
 original139=tile139.material_override as ShaderMaterial
 var tile_box:AABB=tile139.global_transform*tile139.get_aabb()
 var a57_box:AABB=a57139.global_transform*a57139.get_aabb()
 if not original139 or original139.shader.code.sha256_text()!=Inspect.SOURCE_SHA or Vector2(tile_box.position.x,tile_box.position.z).distance_to(TILE.position)>.0001 or Vector2(tile_box.size.x,tile_box.size.z).distance_to(TILE.size)>.0001 or absf(tile139.global_position.y-.04)>.0001 or not a57139.is_visible_in_tree() or a57139.get_child_count()==0:fail139("source material/geometry/physical A57 mismatch");return
 if not a57139.global_basis.is_equal_approx(Basis.IDENTITY):fail139("A57 protected footprint needs exact non-axis-aligned review");return
 var protected:=Rect2(a57_box.position.x,a57_box.position.z,a57_box.size.x,a57_box.size.z)
 for p in find_children("*","ReflectionProbe",true,false):
  var rp:ReflectionProbe=p as ReflectionProbe
  if rp.size.distance_to(Vector3(8.2,3.5,4.1))<.01:
   if probe139:fail139("ambiguous source reflection probe");return
   probe139=rp
 if not probe139:fail139("exact source reflection probe missing");return
 original_mask139=probe139.reflection_mask;original_update139=probe139.update_mode;owners_captured139=true
 var pose:Transform3D=probe139.global_transform
 # Sample physical tile/edge, A57 inner and source road/ditch unchanged.
 var points:Array[Vector2]=[]
 for x in range(-91,-54,6):
  for z in range(-108,-59,6):points.append(Vector2(x,z))
 for ux in [.2,.5,.8]:
  for uz in [.2,.5,.8]:points.append(protected.position+protected.size*Vector2(ux,uz))
 points.append_array([Vector2(-62.5,-63.),Vector2(-64.,-62.),Vector2(-80.,-2.),Vector2(216.,0.),Vector2(-198.,-75.),Vector2(-197.,-75.),Vector2(-93.,-109.),Vector2(-53.,-59.)])
 if not await settle_vehicle_lod139(points):return
 var receipt:Dictionary=world_receipt139(sample,protected)
 if not write139("world-source-receipt.json",receipt):return
 checkpoint139("actual-source-receipt-written")
 await get_tree().physics_frame
 checkpoint139("physical-ray-start")
 var physical_before:Array=ray139(points)
 if not physical_before.any(func(row):return row.get("is_a57",false)):fail139("actual A57 collision witness missing");return
 if not physical_before.any(func(row):return row.get("is_physical_road",false)):fail139("actual physical farm road collision witness missing");return
 checkpoint139("physical-ray-done")
 var before:Dictionary=snapshot139()
 if digest139(before)!=settled_snapshot_sha139 or physical_before!=settled_rays139 or vehicle_lod_receipt139()!=settled_vehicle_receipt139:
  write139("prebaseline-after-settle.json",{"expected_snapshot_sha256":settled_snapshot_sha139,"actual_snapshot_sha256":digest139(before),"expected_rays":settled_rays139,"actual_rays":physical_before,"actual_snapshot":before})
  fail139("full source baseline changed after completed LOD stabilization");return
 checkpoint139("protected-snapshot-done")
 if before.fixtures!=45 or not before.facade.all_wall_surfaces_exact_material:fail139("A55 source guard");return
 if not write139("physical-source.json",{"source":before,"rays":physical_before,"a57_bounds":str(a57_box),"old_source_displacement_is_shader_not_raycast":true}):return
 var camera_pose:Transform3D=cam139.global_transform
 probe139.update_mode=ReflectionProbe.UPDATE_ALWAYS
 if not await shot139("original-probe-on"):return
 probe139.reflection_mask=0
 if not await shot139("original-probe-off"):return
 probe139.reflection_mask=original_mask139
 # Native diagnostic source owner only, not improved graphics or exact shader-displaced boundary.
 var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.)
 tile139.material_override=marker
 if not await shot139("source-owner-magenta"):return
 tile139.material_override=original139
 if mode139=="source":
  if not await shot139("original-restored"):return
  probe139.update_mode=original_update139
  if not state_gate139("source-restored",before,physical_before,points,camera_pose,pose,true,original_update139):fail139("source-only canonical state changed; inspect state-source-restored.json");return
  if not receipt.actual_world_source_mapping_complete:fail139("actual world source role classification incomplete; preserved actual source captures and detailed sampler receipt");return
  if not write139("proof.json",{"actual_world":true,"source_only":true,"candidate_executed":false,"source_receipt_sha256":FileAccess.get_sha256(out139.path_join("world-source-receipt.json")),"shots":shots139,"geometry_preserved":true,"a55_preserved":true,"physical_preserved":true,"source_material_restored":true,"probe_mask_restored":true,"probe_update_restored":true,"scenario":scenario139,"camera_parity":true,"visual_acceptance":false}):return
  print("A139_ACTUAL_WORLD_SOURCE_RECEIPT_PASS ",scenario139);get_tree().quit(0);return
 if not receipt.actual_world_source_mapping_complete or not receipt.candidate_mapping_ready:fail139("candidate requires complete exact actual raw source roles");return
 var binding:Dictionary=load_binding139(receipt)
 if binding.is_empty():fail139("mapped world candidate binding missing/unverified");return
 var adapter:Script=load("res://a139_world_candidate_adapter.gd") as Script
 if not adapter or not adapter.can_instantiate():fail139("Terrain3D adapter unavailable");return
 alternate139=adapter.new() as Node3D
 if not alternate139:fail139("Terrain3D adapter allocation");return
 alternate139.process_mode=Node.PROCESS_MODE_ALWAYS # Only candidate renderer subtree runs while source estate stays paused.
 add_child(alternate139)
 checkpoint139("candidate-install-start")
 var installed:Dictionary=await alternate139.call("install",cam139,tile139,binding,TILE,protected,a57139)
 if not installed.get("ok",false):fail139("candidate install "+str(installed));return
 checkpoint139("candidate-install-done")
 tile139.hide()
 await get_tree().physics_frame
 if not state_gate139("candidate-installed",before,physical_before,points,camera_pose,pose,false,ReflectionProbe.UPDATE_ALWAYS):fail139("candidate altered source physical/geometry/clock; inspect exact state receipt");return
 if not await shot139("alternate-probe-on"):return
 probe139.reflection_mask=0
 if not await shot139("alternate-probe-off"):return
 probe139.reflection_mask=original_mask139
 alternate139.queue_free();await get_tree().process_frame;await get_tree().physics_frame;tile139.show()
 if not await shot139("original-restored"):return
 probe139.update_mode=original_update139
 if not state_gate139("candidate-restored",before,physical_before,points,camera_pose,pose,true,original_update139):fail139("restore parity; inspect exact state receipt");return
 if not write139("proof.json",{"actual_world":true,"source_only":false,"scenario":scenario139,"candidate_non_equivalent":true,"geometry_preserved":true,"physical_preserved":true,"a55_preserved":true,"source_material_restored":true,"probe_mask_restored":true,"probe_update_restored":true,"camera_parity":true,"candidate":installed,"shots":shots139,"physical_after":physical_before,"visual_acceptance":false}):return
 print("A139_ACTUAL_WORLD_COURTYARD_CAPTURED_REVIEW_REQUIRED ",scenario139," ",mode139);get_tree().quit(0)
func load_binding139(current:Dictionary)->Dictionary:
 # Prior actual source-only run's exact bytes; builder must bind candidate to it.
 var prior_path:String=OS.get_environment("ELY_A139_WORLD_REFERENCE")
 var config_path:String=OS.get_environment("ELY_A139_WORLD_BINDING")
 if prior_path.is_empty() or config_path.is_empty() or not FileAccess.file_exists(prior_path) or not FileAccess.file_exists(config_path):return {}
 var prior:Variant=JSON.parse_string(FileAccess.get_file_as_string(prior_path))
 var conf:Variant=JSON.parse_string(FileAccess.get_file_as_string(config_path))
 if not prior is Dictionary or not conf is Dictionary:return {}
 if prior.get("actual_world")!=true or prior.get("fixture_not_world")!=false:return {}
 if prior.get("source_contract")!=json139(current.source_contract) or prior.get("contract_sha256")!=current.contract_sha256:
  var diff:Array=[];var a:Dictionary=prior.get("source_contract",{});var c:Dictionary=json139(current.source_contract)
  for key in a:
   if not c.has(key) or c[key]!=a[key]:diff.append(key)
  for key in c:
   if not a.has(key):diff.append(key)
  write139("source-contract-mismatch.json",{"changed_fields":diff,"prior":a,"current":c})
  return {}
 if conf.get("world_source_receipt_sha256")!=FileAccess.get_sha256(prior_path) or conf.get("world_source_contract_sha256")!=current.contract_sha256 or conf.get("variant")!=mode139 or conf.get("scenario")!=scenario139 or conf.get("candidate_not_equivalent")!=true:return {}
 if conf.get("tile_world")!=current.tile_world or conf.get("protected_a57_world_rect")!=current.protected_a57_world_rect:return {}
 if not conf.get("source_raw_sha256") is Dictionary or not conf.get("outputs") is Dictionary:return {}
 for role in ROLES:
  var row:Dictionary=current.roles[role]
  if row.kind!="raw_file" or conf.source_raw_sha256.get(row.path)!=row.raw_sha256:return {}
 for rel in conf.outputs:
  if not str(rel).begins_with("a139-world-pilot/") or ".." in str(rel) or FileAccess.get_sha256("res://"+str(rel))!=conf.outputs[rel]:return {}
 return conf
