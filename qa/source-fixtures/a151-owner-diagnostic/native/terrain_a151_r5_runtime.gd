extends Node3D
## A151 opt-in accepted exact R5 courtyard, with no runtime network or new layout.
const NativeAdapter=preload("res://terrain_a151_r5_native_adapter.gd")
const OwnerDiagnostic=preload("res://a151_owner_diagnostic.gd")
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
 var old_geom:=geometry_receipt();var old_collision:=static_collision_receipt(world)
 var diagnostic_before:=OwnerDiagnostic.snapshot(world,self)
 native=NativeAdapter.new();native.name="ExactR5TerrainA151VisualOnly";add_child(native)
 var cam:=get_viewport().get_camera_3d()
 if not cam:return fail("actual current camera unavailable")
 var grid:=await native.install(cam,tile,b,TILE,PROTECTED,a57)
 if not grid.ok:return fail("native accepted region and hole verification",grid)
 var wet:=native.prepare_live_wetness()
 if not wet.ok:return fail("native live wetness shader guard",wet)
 if not native.apply_source_wetness(cam):return fail("canonical source weather parameter unavailable")
 # Diagnostic-only staged source: capture exact prior failure point and never commit.
 var immediate_geometry:=geometry_receipt()
 var immediate_collision:=static_collision_receipt(world)
 var diagnostic_after:=OwnerDiagnostic.snapshot(world,self)
 var delta:=OwnerDiagnostic.diff(diagnostic_before,diagnostic_after)
 var canonical_equal:bool=immediate_geometry==old_geom and immediate_collision==old_collision
 var source_was_visible:bool=tile.is_visible_in_tree() and a57.is_visible_in_tree()
 var inactive_collision_zero:bool=not native.active and native.terrain.collision_mode==0
 print("A151_OWNER_PRECOMMIT_DIFFERENCE ",JSON.stringify(OwnerDiagnostic.concise(delta)))
 native.queue_free();native=null
 var settled:=await OwnerDiagnostic.settle(world,self,diagnostic_after)
 var result:Dictionary={"actual_world":true,"diagnostic_only":true,"source_tile_never_hidden":source_was_visible and tile.is_visible_in_tree(),"a57_visible":a57.is_visible_in_tree(),"candidate_collision_zero_and_never_active":inactive_collision_zero,"native_preparation_passed":true,"canonical_precommit_equal":canonical_equal,"precommit_source_geometry_exact":immediate_geometry==old_geom,"precommit_source_collision_exact":immediate_collision==old_collision,"before":diagnostic_before,"after":diagnostic_after,"delta":delta,"settlement":settled,"grid":grid,"wet_shader":wet,"footprint":footprint,"previously_observed_rejection":not canonical_equal}
 var out:=OS.get_environment("ELY_A151_OUT")
 var wrote:bool=OwnerDiagnostic.save(out.path_join("owner-diagnostic-full.json"),result)
 var compact:Dictionary={"actual_world":true,"diagnostic_only":true,"native_preparation_passed":true,"canonical_precommit_equal":canonical_equal,"source_tile_never_hidden":result.source_tile_never_hidden,"a57_visible":result.a57_visible,"candidate_collision_zero_and_never_active":inactive_collision_zero,"before_count":diagnostic_before.collision_count,"after_count":diagnostic_after.collision_count,"before_sha256":diagnostic_before.sha256,"after_sha256":diagnostic_after.sha256,"delta":OwnerDiagnostic.concise(delta),"three_exact_consecutive_snapshots":settled.three_exact_consecutive_snapshots,"clock_monotonic":settled.clock_monotonic,"full_receipt_written":wrote}
 print("A151_OWNER_DIAGNOSTIC_PREPARATION_ONLY ",JSON.stringify(compact))
 return fail("diagnostic only; source preserved and candidate never committed",compact)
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

