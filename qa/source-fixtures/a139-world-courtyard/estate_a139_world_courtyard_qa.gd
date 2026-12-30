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
func a33_path()->String:return "user://ely-a139-mapped-courtyard-qa-save.json"
func settings_path()->String:return "user://ely-a139-mapped-courtyard-qa-settings.json"
func control_path()->String:return "user://ely-a139-mapped-courtyard-qa-controls.json"
func write_a30_save()->bool:return false
func fail139(reason:String)->bool:
 aborted139=true;push_error("A139_WORLD_QA_REJECTED "+reason)
 if owners_captured139 and is_instance_valid(tile139) and is_instance_valid(original139):
  tile139.material_override=original139;tile139.show()
 if owners_captured139 and is_instance_valid(probe139):
  probe139.reflection_mask=original_mask139;probe139.update_mode=original_update139
 if is_instance_valid(alternate139):alternate139.queue_free()
 var f:FileAccess=FileAccess.open(out139.path_join("REJECTED.json"),FileAccess.WRITE) if not out139.is_empty() else null
 if f:f.store_string(JSON.stringify({"reason":reason,"checkpoints":checkpoints139}));f.close()
 get_tree().quit(1);return false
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
 return {"collision_count":bodies.size(),"collision_identity_sha256":digest139(bodies),"visual_mesh_count":meshes.size(),"visual_geometry_sha256":digest139(meshes),"tree_root_count":roots.size(),"tree_roots_sha256":digest139(roots),"lawn_root_count":lawn.size(),"lawn_roots_sha256":digest139(lawn),"stone_positions_sha256":digest139(home.stone_positions),"a57_visible":a57139.is_visible_in_tree(),"a57_mesh_id":a57139.mesh.get_instance_id(),"facade":home.house.facade_a55_proof(),"fixtures":lights_a55.fixture_count,"goods_sha256":digest139(goods),"inventory_sha256":digest139(inventory),"clock":simulation_climate.clock.state(),"tree_lighting":tree_light_a122.proof()}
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
   rows.append({"xz":[xz.x,xz.y],"hit":true,"position":str(hit.position),"normal":str(hit.normal),"path":str(body.get_path()) if body else "non_node","is_a57":body!=null and body.get_parent()==a57139})
 return rows
func world_receipt139(sample:Dictionary,protected:Rect2)->Dictionary:
 var material:Dictionary=json139(inspector.inspect(original139))
 var roles:Dictionary={}
 for row in material.textures:
  if not row.name in ROLES:continue
  var path:String=str(row.image.get("path","")).trim_prefix("res://")
  if path.is_empty() or not FileAccess.file_exists("res://"+path):return {}
  var f:=FileAccess.open("res://"+path,FileAccess.READ);if not f:return {}
  roles[row.name]={"path":path,"raw_sha256":FileAccess.get_sha256("res://"+path),"bytes":f.get_length(),"decoded_mip_sha256":row.image.sha256,"format":row.image.format,"mips":row.image.mips,"size":row.image.size,"qualifiers":row.qualifiers};f.close()
 if roles.size()!=ROLES.size() or int(material.count)!=27:return {}
 if not str(roles.grass_height.path).ends_with("/courtyard-ground/Grass005/displacement.jpg"):return {}
 if not str(roles.earth_height.path).ends_with("/terrain-scans/mud_forest/displacement.jpg"):return {}
 var params:Dictionary=inspector.params(original139)
 var uniforms:Dictionary={}
 for k in params:
  if params[k] is Resource:continue
  uniforms[k]=json139(params[k])
 var dynamic_payloads:Dictionary={}
 for role:String in ["lawn_coverage125","lawn_pbr125"]:
  var texture:Texture2D=params.get(role) as Texture2D
  if not texture:return {}
  var im:Image=texture.get_image()
  if not im or im.is_empty():return {}
  var data:PackedByteArray=im.get_data();var filename:String="runtime-"+role+".bin"
  var df:FileAccess=FileAccess.open(out139.path_join(filename),FileAccess.WRITE)
  if not df:return {}
  df.store_buffer(data);df.close()
  dynamic_payloads[role]={"filename":filename,"sha256":inspector.digest(data),"bytes":data.size(),"format":im.get_format(),"size":str(im.get_size()),"mips":im.get_mipmap_count(),"not_candidate_equivalence":true}
 var contract:Dictionary={"source_shader_sha256":material.sha256,"source_tile_path":str(tile139.get_path()),"tile_world":[TILE.position.x,TILE.position.y,TILE.size.x,TILE.size.y],"base_y":tile139.global_position.y,"protected_a57_world_rect":[protected.position.x,protected.position.y,protected.size.x,protected.size.y],"roles":roles,"material_receipt":material,"runtime_source_payloads":dynamic_payloads,"uniforms":uniforms,"relief_strength":params.get("relief_strength",null),"contact_strength":params.get("contact_strength",null),"wetness":params.get("wetness",params.get("rain_wetness",null)),"scenario":scenario139,"weather_sample":json139(sample),"clock_state":json139(simulation_climate.clock.state())}
 var result:Dictionary=contract.duplicate(true);result["actual_world"]=true;result["fixture_not_world"]=false;result["contract_sha256"]=digest139(contract);result["source_contract"]=contract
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
 var row:Dictionary={"tag":tag,"camera":str(cam139.global_transform),"clock":simulation_climate.clock.game_ms,"size":[im.get_width(),im.get_height()],"frames_observed":counter[0],"frame_ms_samples":timings,"frame_ms_p95":timings[mini(timings.size()-1,ceili(timings.size()*.95)-1)] if not timings.is_empty() else -1.,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
 shots139.append(row);checkpoint139("shot-"+tag+"-done");return write139("shots.json",shots139)
func run139()->void:
 checkpoint139("run-start")
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false)
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false);player.set_control(false)
 Engine.max_fps=0;get_window().size=Vector2i(1280,700);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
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
 var receipt:Dictionary=world_receipt139(sample,protected)
 if receipt.is_empty():fail139("actual world raw role/source receipt incomplete");return
 if not write139("world-source-receipt.json",receipt):return
 checkpoint139("actual-source-receipt-written")
 # Sample physical tile/edge, A57 inner and source road/ditch unchanged.
 var points:Array[Vector2]=[]
 for x in range(-91,-54,6):
  for z in range(-108,-59,6):points.append(Vector2(x,z))
 for ux in [.2,.5,.8]:
  for uz in [.2,.5,.8]:points.append(protected.position+protected.size*Vector2(ux,uz))
 points.append_array([Vector2(216.,0.),Vector2(-198.,-75.),Vector2(-197.,-75.),Vector2(-93.,-109.),Vector2(-53.,-59.)])
 await get_tree().physics_frame
 checkpoint139("physical-ray-start")
 var physical_before:Array=ray139(points)
 if not physical_before.any(func(row):return row.get("is_a57",false)):fail139("actual A57 collision witness missing");return
 checkpoint139("physical-ray-done")
 var before:Dictionary=snapshot139()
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
  if snapshot139()!=before or ray139(points)!=physical_before or cam139.global_transform!=camera_pose or probe139.global_transform!=pose or tile139.material_override!=original139 or not tile139.is_visible_in_tree() or probe139.reflection_mask!=original_mask139 or probe139.update_mode!=original_update139:fail139("source-only canonical state changed");return
  if not write139("proof.json",{"actual_world":true,"source_only":true,"candidate_executed":false,"source_receipt_sha256":FileAccess.get_sha256(out139.path_join("world-source-receipt.json")),"shots":shots139,"geometry_preserved":true,"a55_preserved":true,"physical_preserved":true,"source_material_restored":true,"probe_mask_restored":true,"probe_update_restored":true,"scenario":scenario139,"camera_parity":true,"visual_acceptance":false}):return
  print("A139_ACTUAL_WORLD_SOURCE_RECEIPT_PASS ",scenario139);get_tree().quit(0);return
 var binding:Dictionary=load_binding139(receipt)
 if binding.is_empty():fail139("mapped world candidate binding missing/unverified");return
 var adapter:Script=load("res://a139_world_candidate_adapter.gd") as Script
 if not adapter or not adapter.can_instantiate():fail139("Terrain3D adapter unavailable");return
 alternate139=adapter.new() as Node3D
 if not alternate139:fail139("Terrain3D adapter allocation");return
 add_child(alternate139)
 checkpoint139("candidate-install-start")
 var installed:Dictionary=await alternate139.call("install",cam139,tile139,binding,TILE,protected)
 if not installed.get("ok",false):fail139("candidate install "+str(installed));return
 checkpoint139("candidate-install-done")
 tile139.hide()
 await get_tree().physics_frame
 if snapshot139()!=before or ray139(points)!=physical_before or cam139.global_transform!=camera_pose:fail139("candidate altered source physical/geometry/clock");return
 if not await shot139("alternate-probe-on"):return
 probe139.reflection_mask=0
 if not await shot139("alternate-probe-off"):return
 probe139.reflection_mask=original_mask139
 alternate139.queue_free();await get_tree().process_frame;await get_tree().physics_frame;tile139.show()
 if not await shot139("original-restored"):return
 probe139.update_mode=original_update139
 if snapshot139()!=before or ray139(points)!=physical_before or cam139.global_transform!=camera_pose or probe139.global_transform!=pose or tile139.material_override!=original139 or probe139.reflection_mask!=original_mask139:fail139("restore parity");return
 if not write139("proof.json",{"actual_world":true,"source_only":false,"scenario":scenario139,"candidate_non_equivalent":true,"geometry_preserved":true,"physical_preserved":true,"a55_preserved":true,"source_material_restored":true,"probe_mask_restored":true,"candidate":installed,"shots":shots139,"physical_after":physical_before,"visual_acceptance":false}):return
 print("A139_ACTUAL_WORLD_COURTYARD_CAPTURED_REVIEW_REQUIRED ",scenario139," ",mode139);get_tree().quit(0)
func load_binding139(current:Dictionary)->Dictionary:
 # Prior actual source-only run's exact bytes; builder must bind candidate to it.
 var prior_path:String=OS.get_environment("ELY_A139_WORLD_REFERENCE")
 var config_path:String=OS.get_environment("ELY_A139_WORLD_BINDING")
 if prior_path.is_empty() or config_path.is_empty() or not FileAccess.file_exists(prior_path) or not FileAccess.file_exists(config_path):return {}
 var prior:Variant=JSON.parse_string(FileAccess.get_file_as_string(prior_path))
 var conf:Variant=JSON.parse_string(FileAccess.get_file_as_string(config_path))
 if not prior is Dictionary or not conf is Dictionary:return {}
 if prior.get("actual_world")!=true or prior.get("fixture_not_world")!=false or prior.get("source_contract")!=json139(current.source_contract) or prior.get("contract_sha256")!=current.contract_sha256:return {}
 if conf.get("world_source_receipt_sha256")!=FileAccess.get_sha256(prior_path) or conf.get("world_source_contract_sha256")!=current.contract_sha256 or conf.get("variant")!=mode139 or conf.get("scenario")!=scenario139 or conf.get("candidate_not_equivalent")!=true:return {}
 if conf.get("tile_world")!=current.tile_world or conf.get("protected_a57_world_rect")!=current.protected_a57_world_rect:return {}
 if not conf.get("source_raw_sha256") is Dictionary or not conf.get("outputs") is Dictionary:return {}
 for role in ROLES:
  var row:Dictionary=current.roles[role]
  if conf.source_raw_sha256.get(row.path)!=row.raw_sha256:return {}
 for rel in conf.outputs:
  if not str(rel).begins_with("a139-world-pilot/") or ".." in str(rel) or FileAccess.get_sha256("res://"+str(rel))!=conf.outputs[rel]:return {}
 return conf
