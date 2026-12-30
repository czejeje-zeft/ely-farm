extends Node3D
## A151 opt-in accepted exact R5 courtyard, with no runtime network or new layout.
const NativeAdapter=preload("res://terrain_a151_r5_native_adapter.gd")
const ROOT="res://assets/terrain-a151/"
const BIND_SHA="de1d98fbe136dccf7af4377286ac41bf36a6a7e5253ff6126692e0d24c3b593d"
const REF_SHA="f3e6a25fb6fc76feb56a4e90b8e0e988cd7de5cfa8cad52c5b054bf8be6e587d"
const TILE:=Rect2(-92.,-109.,38.,50.)
const PROTECTED:=Rect2(-88.,-107.,31.,31.5)
var native:NativeAdapter
var tile:MeshInstance3D
var a57:MeshInstance3D
var proof:Dictionary={}
var world_ref:Node
func sha(b:PackedByteArray)->String:
 if b.is_empty():return ""
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func static_collision_receipt(world:Node)->Array:
 var rows:Array=[]
 for n in world.geometry.find_children("*","CollisionShape3D",true,false):
  var c:=n as CollisionShape3D
  var p:=c.get_parent() as StaticBody3D
  if p:rows.append([str(c.get_path()),str(c.global_transform),c.disabled,c.shape.get_instance_id() if c.shape else 0,p.collision_layer,p.collision_mask])
 return rows
func geometry_receipt()->Dictionary:
 return {"tile_mesh":tile.mesh.get_instance_id(),"tile_transform":str(tile.global_transform),"tile_material":tile.get_active_material(0).get_instance_id(),"tile_layers":tile.layers,"tile_shadow":tile.cast_shadow,"a57_mesh":a57.mesh.get_instance_id(),"a57_transform":str(a57.global_transform),"a57_material":a57.get_active_material(0).get_instance_id(),"a57_visible":a57.is_visible_in_tree()}
func texture_receipt(m:ShaderMaterial,reference:Dictionary)->Dictionary:
 if m.shader.code.sha256_text()!=reference.source_shader_sha256:return {"ok":false,"reason":"exact accepted source shader changed"}
 var rows:Dictionary={}
 for row in reference.material_receipt.textures:
  var t:=m.get_shader_parameter(row.name) as Texture2D
  if not t:return {"ok":false,"reason":"source texture missing "+str(row.name)}
  var im:=t.get_image();if not im or im.is_empty():return {"ok":false,"reason":"actual source texture readback unavailable "+str(row.name)}
  var h:=sha(im.get_data())
  if str(t.resource_path)!=str(row.image.path) or str(im.get_size())!=str(row.image.size) or im.get_format()!=int(row.image.format) or im.get_mipmap_count()!=int(row.image.mips) or h!=row.image.sha256:return {"ok":false,"reason":"actual source texture mismatch "+str(row.name)}
  rows[row.name]=h
 return {"ok":rows.size()==27,"mips":rows}
func a57_visual_floor(world:Node)->Dictionary:
 # Actual A57 base uses the courtyard A125 material override. Its exact
 # shader only displaces VERTEX.y inside micro_patch and that branch clamps
 # local y>=.001. Verify real active base/micro material owners and transforms,
 # not just the undisplaced collision mesh bounds.
 var sh_sha:String="320311a4a2270863a47a30eca970697493243045910d6da639c27d3c80f931f7"
 var sh_path:String="res://courtyard_a125r2_lawn_pbr_candidate.gdshader"
 var m:ShaderMaterial=a57.material_override as ShaderMaterial
 var bounds:AABB=a57.global_transform*a57.get_aabb()
 var floor_y:float=bounds.position.y;var patches:Array=[]
 var origin:=Vector2(a57.global_position.x,a57.global_position.z)
 var corner:=Vector2(bounds.position.x,bounds.position.z)-origin
 var extent:=Vector2(bounds.size.x,bounds.size.z)
 if not m or not m.shader or m.shader.resource_path!=sh_path or m.shader.code.sha256_text()!=sh_sha or m.get_shader_parameter("micro_patch")==true:return {"ok":false,"reason":"unexpected active A57 base shader/vertex displacement"}
 if m.get_shader_parameter("estate_origin_world")!=origin or Vector2(m.get_shader_parameter("control_corner")).distance_to(corner)>.0001 or Vector2(m.get_shader_parameter("control_size")).distance_to(extent)>.0001:return {"ok":false,"reason":"actual A57 control rectangle does not match physical source bounds"}
 var active_count:int=0
 for node in [world.micro60.near_node,world.micro60.medium_node]:
  var mesh:MeshInstance3D=node as MeshInstance3D
  if not mesh:return {"ok":false,"reason":"A57 micro mesh unavailable"}
  var mat:ShaderMaterial=mesh.material_override as ShaderMaterial
  if not mat or not mat.shader or mat.shader.resource_path!=sh_path or mat.shader.code.sha256_text()!=sh_sha or mat.get_shader_parameter("micro_patch")!=true or not mesh.global_basis.is_equal_approx(Basis.IDENTITY):return {"ok":false,"reason":"unexpected exact A57 micro shader/vertex transform"}
  var lower:float=mesh.global_position.y+.001
  if mat.get_shader_parameter("estate_origin_world")!=origin or Vector2(mat.get_shader_parameter("control_corner")).distance_to(corner)>.0001 or Vector2(mat.get_shader_parameter("control_size")).distance_to(extent)>.0001:return {"ok":false,"reason":"actual A57 micro control rectangle differs"}
  if mesh.is_visible_in_tree():floor_y=minf(floor_y,lower);active_count+=1
  patches.append({"name":str(mesh.name),"visible":mesh.is_visible_in_tree(),"shader":mat.shader.resource_path,"shader_sha256":mat.shader.code.sha256_text(),"clamped_world_y_floor":lower})
 var clip_enabled:bool=m.get_shader_parameter("clip_enabled")==true
 var ok:bool=a57.is_visible_in_tree() and floor_y-tile.global_position.y>=.0005 and active_count==(2 if clip_enabled else 0)
 return {"ok":ok,"base_shader":m.shader.resource_path,"base_shader_sha256":m.shader.code.sha256_text(),"base_micro_patch":m.get_shader_parameter("micro_patch"),"base_clip_enabled":m.get_shader_parameter("clip_enabled"),"base_mesh_floor_y":bounds.position.y,"visible_micro_patches":patches,"visual_floor_min_y":floor_y,"control_origin":str(origin),"control_corner":str(corner),"control_extent":str(extent),"active_micro_count":active_count,"clip_owner_consistent":active_count==(2 if clip_enabled else 0)}

func source_tile_footprint(source:MeshInstance3D)->Dictionary:
 # PlaneMesh subdivided world bounds accumulate float32 rounding. Retain
 # the exact nominal dimensions and basis, plus the original R5 measured
 # world footprint tolerance (0.1 mm) rather than exact float equality.
 var box:AABB=source.global_transform*source.get_aabb()
 var rect:=Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
 var position_error:float=rect.position.distance_to(TILE.position)
 var size_error:float=rect.size.distance_to(TILE.size)
 var height_error:float=absf(source.global_position.y-.04)
 var basis_ok:bool=source.global_basis.is_equal_approx(Basis.IDENTITY)
 var mesh_size_ok:bool=source.mesh is PlaneMesh and (source.mesh as PlaneMesh).size==TILE.size
 return {"ok":mesh_size_ok and basis_ok and position_error<=.0001 and size_error<=.0001 and height_error<=.000001,"expected_world_rect":[TILE.position.x,TILE.position.y,TILE.size.x,TILE.size.y],"actual_world_rect":[rect.position.x,rect.position.y,rect.size.x,rect.size.y],"actual_world_aabb":[box.position.x,box.position.y,box.position.z,box.size.x,box.size.y,box.size.z],"actual_world_transform":str(source.global_transform),"exact_mesh_dimensions":mesh_size_ok,"basis_identity":basis_ok,"position_error_m":position_error,"extent_error_m":size_error,"height_error_m":height_error,"footprint_tolerance_m":.0001,"height_tolerance_m":.000001}

## The actual A151 attribution run proved 7 parked source vehicles settle
## vertically for a few physics ticks. Wait for exact complete source stability;
## no collision exclusion and no relaxed pre/post-commit equality.
func registered_parked_roots(world:Node)->Dictionary:
 var cars:Variant=world.get("cars");var bikes:Variant=world.get("bikes")
 if not cars is Dictionary or not bikes is Dictionary:return {"ok":false,"reason":"canonical source vehicle registries unavailable"}
 var expected_cars:=["flagship-luxury-saloon","luxury-suv","desert-performance-pickup"]
 var expected_bikes:=["race-sport-bike","jump-dirt-bike","grand-touring-bike","modern-commuter"]
 if cars.size()!=expected_cars.size() or bikes.size()!=expected_bikes.size():return {"ok":false,"reason":"canonical seven parked source registry count changed"}
 var roots:Dictionary={}
 for entry in [{"registry":cars,"ids":expected_cars,"script":"res://car_a50.gd","cardinality":7},{"registry":bikes,"ids":expected_bikes,"script":"res://bike_a51.gd","cardinality":1}]:
  for id in entry.ids:
   var actor:CharacterBody3D=entry.registry.get(id) as CharacterBody3D
   if not is_instance_valid(actor) or not world.geometry.is_ancestor_of(actor) or actor.get("vehicle_id")!=id:return {"ok":false,"reason":"canonical vehicle owner missing "+str(id)}
   var script:Script=actor.get_script()
   var actor_id:int=actor.get_instance_id()
   if not script or script.resource_path!=entry.script or roots.has(actor_id):return {"ok":false,"reason":"canonical vehicle script or identity mismatch "+str(id)}
   roots[actor_id]={"actor":actor,"vehicle_id":id,"script":entry.script,"cardinality":entry.cardinality}
 return {"ok":true,"roots":roots}
func relative_to_registered_root(n:Node3D,actor:CharacterBody3D)->Transform3D:
 # Compose the direct local chain. World-space subtraction rounds when the
 # actor's floor Y changes; the actual local panel/mount geometry must not.
 var t:=Transform3D.IDENTITY
 var p:Node3D=n
 while p!=actor:
  t=p.transform*t
  p=p.get_parent() as Node3D
  if not p:return Transform3D(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
 return t
func parked_source_snapshot(world:Node,roots:Dictionary)->Dictionary:
 var player:Node3D=world.get("player") as Node3D
 if not is_instance_valid(player):return {"ok":false,"reason":"actual player source unavailable during settlement"}
 var player_state:Dictionary={"id":player.get_instance_id(),"transform":player.global_transform,"control":player.get("control_enabled")}
 var actor_fixed:Dictionary={}
 var actor_motion:Dictionary={}
 var count:Dictionary={}
 var all_grounded:bool=true
 for actor_id in roots:
  var row:Dictionary=roots[actor_id]
  var actor:CharacterBody3D=row.actor
  if not is_instance_valid(actor) or actor.get_instance_id()!=actor_id or not world.geometry.is_ancestor_of(actor) or actor.call("has_driver")==true or actor.get("engine_running")!=false or not is_zero_approx(float(actor.get("speed"))) or not is_zero_approx(float(actor.get("actual_driven_speed"))) or not is_zero_approx(actor.velocity.x) or not is_zero_approx(actor.velocity.z):return {"ok":false,"reason":"registered source vehicle not parked "+str(row.vehicle_id)}
  var parked:Dictionary=actor.call("parked_snapshot")
  if parked.get("version")!=1 or not parked.get("position") is Array or parked.position.size()!=3:return {"ok":false,"reason":"canonical parked state invalid "+str(row.vehicle_id)}
  # Persisted X/Z, yaw, odometer and all nonvertical controls remain exact.
  parked.position[1]=0.
  actor_fixed[actor_id]={"id":row.vehicle_id,"script":row.script,"path":str(actor.get_path()),"parked":parked,"basis":actor.global_basis,"x":actor.global_position.x,"z":actor.global_position.z,"speed":actor.get("speed"),"actual_speed":actor.get("actual_driven_speed"),"steer":actor.get("steer"),"engine":actor.get("engine_running"),"horizontal_velocity":Vector2(actor.velocity.x,actor.velocity.z),"layer":actor.collision_layer,"mask":actor.collision_mask}
  actor_motion[actor_id]={"transform":actor.global_transform,"velocity_y":actor.velocity.y,"on_floor":actor.is_on_floor(),"vehicle_id":row.vehicle_id}
  all_grounded=all_grounded and actor.is_on_floor()
  count[actor_id]=0
 var fixed:Array=[]
 var dynamic_fixed:Dictionary={}
 var dynamic_motion:Dictionary={}
 var full:Array=[]
 for n in world.geometry.find_children("*","CollisionShape3D",true,false):
  var c:=n as CollisionShape3D
  var body:=c.get_parent() as StaticBody3D
  if not body:continue
  var path:=str(c.get_path())
  var common:Array=[path,str(c.global_transform),c.disabled,c.shape.get_instance_id() if c.shape else 0,body.collision_layer,body.collision_mask]
  full.append(common)
  var ancestor:Node=body
  var owner_id:int=0
  while ancestor and ancestor!=world.geometry:
   if roots.has(ancestor.get_instance_id()):owner_id=ancestor.get_instance_id();break
   ancestor=ancestor.get_parent()
  if owner_id==0:
   fixed.append([common,c.get_instance_id(),body.get_instance_id(),str(body.global_transform)])
   continue
  if not body is AnimatableBody3D or (body as AnimatableBody3D).sync_to_physics or not c.shape is BoxShape3D:return {"ok":false,"reason":"registered vehicle collider class/sync contract changed "+path}
  var actor:CharacterBody3D=roots[owner_id].actor
  count[owner_id]+=1
  dynamic_fixed[path]={"owner_id":owner_id,"collider_id":c.get_instance_id(),"body_id":body.get_instance_id(),"body_path":str(body.get_path()),"shape_id":c.shape.get_instance_id(),"shape_size":(c.shape as BoxShape3D).size,"sync_to_physics":(body as AnimatableBody3D).sync_to_physics,"disabled":c.disabled,"layer":body.collision_layer,"mask":body.collision_mask,"body_relative":relative_to_registered_root(body,actor),"shape_relative":relative_to_registered_root(c,actor),"shape_local":c.transform}
  dynamic_motion[path]={"owner_id":owner_id,"body_world":body.global_transform,"shape_world":c.global_transform}
 for actor_id in roots:
  if count[actor_id]!=roots[actor_id].cardinality:return {"ok":false,"reason":"exact vehicle collider count changed "+str(roots[actor_id].vehicle_id),"actual":count[actor_id],"expected":roots[actor_id].cardinality}
 if dynamic_fixed.size()!=25:return {"ok":false,"reason":"canonical 25 dynamic subordinate colliders changed"}
 return {"ok":true,"geometry":geometry_receipt(),"player_state":player_state,"static":fixed,"dynamic_fixed":dynamic_fixed,"actor_fixed":actor_fixed,"actor_motion":actor_motion,"dynamic_motion":dynamic_motion,"full":full,"all_grounded":all_grounded,"clock":world.simulation_climate.clock.state(),"frame":Engine.get_process_frames(),"physics_frame":Engine.get_physics_frames(),"paused":world.get_tree().paused}
func unchanged_vertical_translation(a:Transform3D,b:Transform3D,dy:float)->bool:
 # Verify actual world basis and horizontal location are untouched. The
 # measured 25 bodies move only with their own parent's downward grounding.
 return a.basis==b.basis and a.origin.x==b.origin.x and a.origin.z==b.origin.z and absf((b.origin.y-a.origin.y)-dy)<=.00001
func movement_guard(initial:Dictionary,prior:Dictionary,current:Dictionary)->Dictionary:
 if not current.get("ok",false):return current
 if current.geometry!=initial.geometry:return {"ok":false,"reason":"terrain/A57 source owner changed during settling","before":initial.geometry,"after":current.geometry}
 if current.player_state!=initial.player_state:return {"ok":false,"reason":"actual player moved or control changed during settling","before":initial.player_state,"after":current.player_state}
 if current.static!=initial.static:return {"ok":false,"reason":"immutable non-vehicle static colliders changed during settling","before_count":initial.static.size(),"after_count":current.static.size()}
 if current.dynamic_fixed!=initial.dynamic_fixed or current.actor_fixed!=initial.actor_fixed:return {"ok":false,"reason":"registered dynamic collider geometry/identity or parked state changed","dynamic_diff":first_owner_difference(initial.dynamic_fixed,current.dynamic_fixed) if initial.dynamic_fixed!=current.dynamic_fixed else {},"actor_diff":first_owner_difference(initial.actor_fixed,current.actor_fixed) if initial.actor_fixed!=current.actor_fixed else {}}
 if current.paused or float(current.clock.elapsed_game_ms)<float(prior.clock.elapsed_game_ms):return {"ok":false,"reason":"not live monotonic clock during settlement"}
 var moves:Dictionary={}
 for id in initial.actor_motion:
  var a:Transform3D=initial.actor_motion[id].transform
  var b:Transform3D=current.actor_motion[id].transform
  var p:Transform3D=prior.actor_motion[id].transform
  var dy:float=b.origin.y-a.origin.y
  # Actual witnessed downward ground settling was 5.7--12.4mm. Bound to
  # 5cm; fail rather than accommodate any upward, lateral or rotational drift.
  if dy<-.05 or dy>.000001 or b.origin.y-p.origin.y>.000001 or not unchanged_vertical_translation(a,b,dy):return {"ok":false,"reason":"unexpected registered vehicle motion","vehicle_id":current.actor_motion[id].vehicle_id,"from":str(a),"to":str(b),"dy_m":dy}
  moves[id]=dy
 for path in initial.dynamic_motion:
  var old:Dictionary=initial.dynamic_motion[path]
  var now:Dictionary=current.dynamic_motion[path]
  var dy:float=moves[old.owner_id]
  if old.owner_id!=now.owner_id or not unchanged_vertical_translation(old.body_world,now.body_world,dy) or not unchanged_vertical_translation(old.shape_world,now.shape_world,dy):return {"ok":false,"reason":"subordinate vehicle collider not translating with registered owner","path":path}
 var by_vehicle:Dictionary={}
 for id in moves:by_vehicle[current.actor_motion[id].vehicle_id]=moves[id]
 return {"ok":true,"vertical_motion_m":by_vehicle}
func parked_snapshot_hash(s:Dictionary)->String:
 return JSON.stringify({"geometry":s.geometry,"player_state":s.player_state,"static":s.static,"dynamic_fixed":s.dynamic_fixed,"actor_fixed":s.actor_fixed,"actor_motion":s.actor_motion,"dynamic_motion":s.dynamic_motion,"full":s.full,"all_grounded":s.all_grounded}).sha256_text()
func settle_exact_source_owners(world:Node)->Dictionary:
 var reg:=registered_parked_roots(world)
 if not reg.ok:return reg
 var roots:Dictionary=reg.roots
 var initial:=parked_source_snapshot(world,roots)
 if not initial.ok:return initial
 if initial.paused:return {"ok":false,"reason":"source world paused before live settlement"}
 var previous:Dictionary=initial
 # At physics_frame, the previous tick's source transforms are already
 # applied. Sample successive real physics boundaries, not costly render
 # process frames; never count the unsampled initial state as a stable tick.
 var consecutive:int=0
 var observations:Array=[]
 var started:int=Time.get_ticks_msec()
 for i in range(12):
  await get_tree().physics_frame
  var current:=parked_source_snapshot(world,roots)
  var gate:=movement_guard(initial,previous,current)
  if not gate.ok:return gate
  # Require the entire original collision receipt plus all registered vehicle
  # transforms and controls to have stopped changing, not merely ignored.
  var same:bool=current.full==previous.full and current.actor_motion==previous.actor_motion and current.dynamic_motion==previous.dynamic_motion
  var tick_delta:int=int(current.physics_frame)-int(previous.physics_frame)
  if tick_delta<=0:return {"ok":false,"reason":"duplicate/nonmonotonic completed physics tick in settlement","observations":observations}
  if not current.all_grounded:consecutive=0
  elif not same or tick_delta!=1:consecutive=1
  else:consecutive+=1
  observations.append({"frame":current.frame,"physics_frame":current.physics_frame,"physics_tick_delta":tick_delta,"sample":"completed previous physics tick","clock_ms":current.clock.elapsed_game_ms,"all_grounded":current.all_grounded,"exact_consecutive":consecutive,"vertical_motion_m":gate.vertical_motion_m,"full_collision_sha256":JSON.stringify(current.full).sha256_text()})
  if Time.get_ticks_msec()-started>60000:return {"ok":false,"reason":"bounded live source settlement time exhausted","observations":observations}
  if consecutive>=3:
   return {"ok":true,"roots":roots,"settled_snapshot":current,"proof":{"registered_vehicle_count":roots.size(),"registered_dynamic_collider_count":current.dynamic_fixed.size(),"immutable_static_collider_count":current.static.size(),"full_collision_count":current.full.size(),"initial_clock_ms":initial.clock.elapsed_game_ms,"settled_clock_ms":current.clock.elapsed_game_ms,"three_exact_grounded_consecutive_snapshots":true,"distinct_physics_ticks_required":true,"all_source_geometry_and_registered_local_geometry_exact":true,"actual_player_transform_and_control_exact":true,"initial_sha256":parked_snapshot_hash(initial),"settled_sha256":parked_snapshot_hash(current),"observations":observations,"duration_ms":Time.get_ticks_msec()-started}}
  previous=current
 return {"ok":false,"reason":"bounded live source owners never settled","observations":observations}
func first_owner_difference(before:Variant,after:Variant)->Dictionary:
 if before is Dictionary and after is Dictionary:
  for k in before:
   if not after.has(k) or before[k]!=after[k]:return {"key":str(k),"before":before[k],"after":after.get(k,null)}
  for k in after:
   if not before.has(k):return {"key":str(k),"before":null,"after":after[k]}
 if before is Array and after is Array:
  for i in range(mini(before.size(),after.size())):
   if before[i]!=after[i]:return {"index":i,"before":before[i],"after":after[i]}
  return {"before_size":before.size(),"after_size":after.size()}
 return {"before":before,"after":after}
func exact_settled_owner_state(world:Node,roots:Dictionary,settled:Dictionary)->Dictionary:
 var now:=parked_source_snapshot(world,roots)
 if not now.get("ok",false):return now
 var differences:Dictionary={}
 for section in ["geometry","player_state","static","dynamic_fixed","actor_fixed","actor_motion","dynamic_motion","full"]:
  if now[section]!=settled[section]:differences[section]=first_owner_difference(settled[section],now[section])
 var grounded:bool=now.all_grounded and not now.paused
 var clock_ok:bool=float(now.clock.elapsed_game_ms)>=float(settled.clock.elapsed_game_ms)
 return {"ok":differences.is_empty() and grounded and clock_ok,"differences":differences,"all_grounded_and_live":grounded,"clock_monotonic":clock_ok,"before_clock_ms":settled.clock.elapsed_game_ms,"after_clock_ms":now.clock.elapsed_game_ms}

func fail(reason:String,detail:Dictionary={})->Dictionary:
 if is_instance_valid(native):native.show_source();native.queue_free();native=null
 proof={"ok":false,"applied":false,"reason":reason,"detail":detail};return proof
func install(world:Node)->Dictionary:
 world_ref=world
 if DisplayServer.get_name()=="headless":return fail("native graphical review required")
 if OS.get_name() not in ["Linux","Windows"]:return fail("unsupported physical platform; Android device validation held")
 if RenderingServer.get_current_rendering_method()!="gl_compatibility" or not ClassDB.class_exists("Terrain3D"):return fail("pinned native Compatibility extension unavailable")
 if Engine.get_version_info().get("hash","")!="6b1d9928daae3867beddb1110a99468b4b09cf34":return fail("exact Godot 4.8 build mismatch")
 if FileAccess.get_sha256(ROOT+"accepted-binding.json")!=BIND_SHA or FileAccess.get_sha256(ROOT+"prior-day-source.json")!=REF_SHA:return fail("offline accepted receipt hashes unavailable")
 var b:Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"accepted-binding.json"))
 var ref:Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"prior-day-source.json"))
 if not b is Dictionary or not ref is Dictionary or b.variant!="r2" or b.color_mode!="source-dry" or b.world_source_receipt_sha256!=REF_SHA or b.world_source_contract_sha256!=ref.contract_sha256 or b.outputs.size()!=9:return fail("exact accepted binding mismatch")
 var raw_total:int=0
 for rel in b.outputs:
  var file:=ROOT+str(rel).get_file()+".bin"
  if FileAccess.get_sha256(file)!=b.outputs[rel]:return fail("offline candidate resource mismatch "+str(rel))
  var f:=FileAccess.open(file,FileAccess.READ);if not f:return fail("offline candidate resource missing")
  raw_total+=f.get_length();f.close()
 tile=world.geometry.get_node_or_null("Rev07_M1_CourtyardRelief") as MeshInstance3D
 a57=world.ground57.mesh_node as MeshInstance3D
 if not is_instance_valid(tile) or not is_instance_valid(a57) or not tile.is_visible_in_tree() or not a57.is_visible_in_tree() or not tile.mesh is PlaneMesh:return fail("actual source tile/A57 unavailable")
 var footprint:=source_tile_footprint(tile)
 print("A151_EXACT_SOURCE_TILE_FOOTPRINT ",JSON.stringify(footprint))
 if not footprint.ok:return fail("exact source world tile footprint changed",footprint)
 var pbox:AABB=a57.global_transform*a57.get_aabb()
 if Rect2(pbox.position.x,pbox.position.z,pbox.size.x,pbox.size.z)!=PROTECTED:return fail("exact protected A57 physical footprint changed")
 var m:=tile.get_active_material(0) as ShaderMaterial
 if not m:return fail("original source material missing")
 var texture_check:=texture_receipt(m,ref)
 if not texture_check.ok:return fail("actual source texture guard",texture_check)
 for k in ref.uniforms:
  if k=="wetness":continue
  if str(m.get_shader_parameter(k))!=str(ref.uniforms[k]) and JSON.stringify(m.get_shader_parameter(k))!=JSON.stringify(ref.uniforms[k]):return fail("immutable source uniform differs "+str(k))
 var floor_check:=a57_visual_floor(world)
 if not floor_check.ok:return fail("actual A57 visual underlap guard",floor_check)
 var settlement:=await settle_exact_source_owners(world)
 if not settlement.get("ok",false):
  print("A151_SOURCE_SETTLEMENT_REJECTED ",JSON.stringify(settlement))
  return fail("bounded live registered-source settlement rejected",settlement)
 print("A151_SOURCE_SETTLEMENT_PASS ",JSON.stringify(settlement.proof))
 var old_geom:=geometry_receipt();var old_collision:=static_collision_receipt(world)
 var start_guard:=exact_settled_owner_state(world,settlement.roots,settlement.settled_snapshot)
 if not start_guard.ok:return fail("registered source changed immediately after exact settlement",start_guard)
 var mem_before:=OS.get_static_memory_usage();var render_mem_before:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED);var started:=Time.get_ticks_msec()
 native=NativeAdapter.new();native.name="ExactR5TerrainA151VisualOnly";add_child(native)
 var cam:=get_viewport().get_camera_3d()
 if not cam:return fail("actual current camera unavailable")
 var grid:=await native.install(cam,tile,b,TILE,PROTECTED,a57)
 if not grid.ok:return fail("native accepted region and hole verification",grid)
 var wet:=native.prepare_live_wetness()
 if not wet.ok:return fail("native live wetness shader guard",wet)
 if not native.apply_source_wetness(cam):return fail("canonical source weather parameter unavailable")
 var precommit_guard:=exact_settled_owner_state(world,settlement.roots,settlement.settled_snapshot)
 if geometry_receipt()!=old_geom or static_collision_receipt(world)!=old_collision or not precommit_guard.ok:return fail("source visual or physical owners changed before commit after bounded settlement",{"settlement":settlement.proof,"exact_owner_guard":precommit_guard})
 if not native.commit_visible():return fail("terrain visibility commit rejected")
 var postcommit_guard:=exact_settled_owner_state(world,settlement.roots,settlement.settled_snapshot)
 if geometry_receipt()!=old_geom or static_collision_receipt(world)!=old_collision or not postcommit_guard.ok:return fail("source physical/visual owner changed during commit after bounded settlement",{"settlement":settlement.proof,"exact_owner_guard":postcommit_guard})
 proof={"ok":true,"applied":true,"mode":"grass+r5","exact_r5_dry_binding":BIND_SHA,"native_grid":grid,"actual_source_mips":texture_check,"a57_visual":floor_check,"source_tile_footprint":footprint,"bounded_live_source_settlement":settlement.proof,"exact_precommit_source_owners":precommit_guard,"exact_postcommit_source_owners":postcommit_guard,"wet_shader":wet,"raw_candidate_bytes":raw_total,"estimated_six_rgba8_mip_bytes":134217720,"setup_ms":Time.get_ticks_msec()-started,"tracked_static_memory_delta_bytes":OS.get_static_memory_usage()-mem_before,"render_video_mem_delta_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)-render_mem_before,"canonical_collision_count":old_collision.size(),"source_geometry_and_collision_unchanged":true,"platform":OS.get_name(),"physical_android_claim":false}
 return proof
func apply_live_weather()->bool:
 if not is_instance_valid(native) or not native.active:return false
 if not native.apply_source_wetness(get_viewport().get_camera_3d()):
  restore();proof["applied"]=false;proof["reason"]="live source renderer/quality/weather guard changed";return false
 return true
func restore()->bool:
 if is_instance_valid(native):native.show_source()
 return is_instance_valid(tile) and tile.is_visible_in_tree() and a57.is_visible_in_tree()
func resume_candidate()->bool:
 return is_instance_valid(native) and native.apply_source_wetness(get_viewport().get_camera_3d()) and native.resume_candidate()

