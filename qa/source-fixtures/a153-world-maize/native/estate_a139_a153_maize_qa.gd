extends "res://estate_a139_world_courtyard_qa.gd"
## One canonical mature maize row, native diagnostic. Near forced at 6m. No gameplay changes.
const SkyProbe=preload("res://sky_a134_ab_probe.gd")
const ASSET="res://assets/generated/crop-a153-qa/A153-Maize-near.glb"
const CANDIDATE_SHA="946318fc7c88cb933254cf57a12a803dadc98aa690828c618108db5814e91b8a"
var sp:=SkyProbe.new()
var accept:Dictionary={}
var acceptance_sha:String
var accepted_proof:Dictionary={}
var stage_binding:Dictionary={}
var pair_done:=false
var field:CropFieldA47
var selected:Dictionary={}
var near_mm:MultiMesh
var chosen_mesh:MeshInstance3D
var source_mat:ShaderMaterial
var control_mat:ShaderMaterial
var candidate_mat:ShaderMaterial
var source_mesh:ArrayMesh
var control_mesh:ArrayMesh
var candidate_mesh:ArrayMesh
var marker_mesh:ArrayMesh
var control_shader:Shader
var source_save:Dictionary={}
var field_save:Dictionary={}
var cam_original:Transform3D
var cam_original_local:Transform3D
var cam_original_parent:int
var cam_saved:=false
var hidden:Dictionary={}
var canonical:Dictionary={}
const ACTIVE_A54_SHA="6f599d580d624678d50b30b614570af8040bf393c8cce53cf100e6b8f81c6b55"
var owner_preflight:Dictionary={}
func a33_path()->String:return "user://ely-a153-on-accepted-terrain-save.json"
func settings_path()->String:return "user://ely-a153-on-accepted-terrain-settings.json"
func control_path()->String:return "user://ely-a153-on-accepted-terrain-controls.json"
func _ready()->void:
 out139=OS.get_environment("ELY_A139_WORLD_OUT");start139=Time.get_ticks_msec()
 var ap:=OS.get_environment("ELY_A153_ACCEPTED_TERRAIN_RECEIPT")
 var pp:=OS.get_environment("ELY_A153_ACCEPTED_TERRAIN_PROOF")
 var bp:=OS.get_environment("ELY_A139_WORLD_BINDING")
 var rp:=OS.get_environment("ELY_A139_WORLD_REFERENCE")
 var ref:=OS.get_environment("ELY_A153_ACCEPTED_STAGE_REF")
 if out139.is_empty() or ap.is_empty() or pp.is_empty() or bp.is_empty() or rp.is_empty() or not FileAccess.file_exists(ap) or not FileAccess.file_exists(pp) or not FileAccess.file_exists(bp) or not FileAccess.file_exists(rp) or ref.length()!=40:
  fail139("A153 requires explicit accepted actual terrain receipt, raw proof, binding, prior source and exact stage ref");return
 var av:Variant=JSON.parse_string(FileAccess.get_file_as_string(ap))
 var pv:Variant=JSON.parse_string(FileAccess.get_file_as_string(pp))
 var bv:Variant=JSON.parse_string(FileAccess.get_file_as_string(bp))
 if not av is Dictionary or not pv is Dictionary or not bv is Dictionary:
  fail139("A153 accepted reference JSON invalid");return
 accept=av;accepted_proof=pv;stage_binding=bv
 acceptance_sha=FileAccess.get_sha256(ap)
 var requested:=OS.get_environment("ELY_A139_WORLD_SCENARIO")
 var approved_mapping:bool=accept.get("actual_world_mapping_approved")==true and (requested=="daylight" and accept.get("visual_boundary_review_approved")==true or requested=="night" and accept.get("night_technical_mapping_verified")==true and accept.get("visual_boundary_review_approved")==false)
 if not approved_mapping or accept.get("source_ref")!=ref or accept.get("scenario")!=requested or accept.get("variant")!=OS.get_environment("ELY_A139_WORLD_MODE"):
  fail139("A153 explicit prior exact accepted daylight/technical night terrain mapping absent");return
 if accept.get("native_terrain_proof_sha256")!=FileAccess.get_sha256(pp) or accept.get("binding_sha256")!=FileAccess.get_sha256(bp) or accept.get("prior_source_receipt_sha256")!=FileAccess.get_sha256(rp) or accept.get("parent_script_sha256")!=FileAccess.get_sha256("res://estate_a139_world_courtyard_qa.gd") or accept.get("adapter_script_sha256")!=FileAccess.get_sha256("res://a139_world_candidate_adapter.gd"):
  fail139("A153 accepted source or candidate binding hash mismatch");return
 if accepted_proof.get("actual_world")!=true or accepted_proof.get("scenario")!=requested or accepted_proof.get("geometry_preserved")!=true or accepted_proof.get("physical_preserved")!=true or accepted_proof.get("a55_preserved")!=true or accepted_proof.get("camera_parity")!=true or not accept.get("raster_size") is Array or accept.raster_size.size()!=2 or not accept.get("source_tile_visible_during_candidate") is bool:
  fail139("A153 actual terrain evidence is incomplete");return
 if FileAccess.get_sha256(ASSET)!=CANDIDATE_SHA:
  fail139("A153 exact candidate SHA missing");return
 await super._ready()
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
func sky_receipt()->Dictionary:
 var m:ShaderMaterial=climate_director.sky_shader
 if not m or not m.shader or m.shader.code.sha256_text()!="3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f":return {}
 return {"material":m.get_instance_id(),"shader":m.shader.code.sha256_text(),"uniforms":sp.serial(sp.uniforms(m))}
func field_state()->Dictionary:
 return {"last_pos":field.last_pos,"last_dir":field.last_dir,"update_time":field.update_time,"refresh_ms":field.refresh_ms,"geometry_triangles":field.geometry_triangles,"visible_counts":field.visible_counts.duplicate(),"culled":field.culled,"card_count":field.card_count}
func field_restore(d:Dictionary)->void:
 field.last_pos=d.last_pos;field.last_dir=d.last_dir;field.update_time=d.update_time;field.refresh_ms=d.refresh_ms;field.geometry_triangles=d.geometry_triangles;field.visible_counts=d.visible_counts.duplicate();field.culled=d.culled;field.card_count=d.card_count
func batch_state()->Dictionary:
 var d:Dictionary={}
 for k in field.batches:
  var m:MultiMesh=field.batches[k][0]
  d[k]={"id":m.get_instance_id(),"mesh_id":m.mesh.get_instance_id(),"n":m.instance_count,"visible":m.visible_instance_count,"buffer":m.buffer.duplicate()}
 return d
func batch_digest(d:Dictionary)->Dictionary:
 var b:Dictionary={}
 for k in d:
  var row:Dictionary=d[k]
  var hash:=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(row.buffer.to_byte_array())
  b[k]={"id":row.id,"mesh":row.mesh_id,"n":row.n,"visible":row.visible,"sha256":hash.finish().hex_encode()}
 return b
func restore_batches(d:Dictionary)->bool:
 for k in d:
  if not field.batches.has(k):return false
  var m:MultiMesh=field.batches[k][0]
  if m.get_instance_id()!=d[k].id or m.mesh.get_instance_id()!=d[k].mesh_id or m.instance_count!=d[k].n:return false
  m.buffer=d[k].buffer;m.visible_instance_count=d[k].visible
 return batch_digest(batch_state())==batch_digest(d)
func canonical_crop()->Dictionary:
 return {"sites_count":geometry.crop_sites.size(),"sites_sha":digest139(geometry.crop_sites),"rows_count":field.rows.size(),"rows_sha":digest139(field.rows),"source_count":field.source_count,"crop_state_sha":digest139(shared_runtime.director.crops.state()),"rice_receipt_sha":digest139(rice_field_s12.receipt),"goods_sha":digest139(shared_runtime.director.goods.state()),"inventory_sha":digest139(shared_runtime.call("tool_inventory_state"))}
func owner_fail(reason:String)->bool:
 owner_preflight["ok"]=false;owner_preflight["failed_check"]=reason
 write139("a153-owner-preflight.json",owner_preflight);return false
func exact_focus()->bool:
 field=(geometry as EstateGeometryA47).source_crops
 owner_preflight={"actual_world":true,"stage":"exact active mature source row before render","expected_shader":"res://crop_a54_leaf.gdshader","expected_shader_sha256":ACTIVE_A54_SHA,"expected_original_triangles":13936,"expected_plan_sites":[[46.093,9.812],[48.105,10.062]],"expected_row_world":str(Vector3(-152.901,.05,-115.063))}
 if not is_instance_valid(field):return owner_fail("missing actual crop field")
 owner_preflight["field_name"]=str(field.name);owner_preflight["field_rendered"]=field.rendered;owner_preflight["source_count"]=field.source_count;owner_preflight["row_count"]=field.rows.size();owner_preflight["effective_triangle_overrides"]=field.candidate_triangle_counts.duplicate(true);owner_preflight["batch_keys"]=field.batches.keys()
 if not field.rendered or field.name!="ActualMaizeForageAndYoungPumpkinFields" or not field.batches.has("corn-row-0"):return owner_fail("actual crop field/rendered/near key")
 if field.candidate_triangle_counts.has("corn-row"):return owner_fail("unexpected active maize geometry replacement")
 near_mm=field.batches["corn-row-0"][0]
 if not is_instance_valid(near_mm) or not near_mm.mesh is ArrayMesh:return owner_fail("actual near ArrayMesh identity")
 owner_preflight["near_mesh_id"]=near_mm.mesh.get_instance_id();owner_preflight["near_multimesh_id"]=near_mm.get_instance_id();owner_preflight["surface_count"]=near_mm.mesh.get_surface_count();owner_preflight["mesh_bounds"]=str(near_mm.mesh.get_aabb());owner_preflight["near_local_transform"]=str(field.batches["corn-row-0"][1]);owner_preflight["batch_instance_count"]=near_mm.instance_count
 if near_mm.mesh.get_surface_count()!=1:return owner_fail("actual maize surface count")
 owner_preflight["actual_triangles"]=near_mm.mesh.surface_get_array_index_len(0)/3
 if owner_preflight.actual_triangles!=13936:return owner_fail("actual maize triangle count")
 source_mat=near_mm.mesh.surface_get_material(0) as ShaderMaterial
 if not source_mat or not source_mat.shader:return owner_fail("actual maize ShaderMaterial")
 owner_preflight["shader_path"]=source_mat.shader.resource_path;owner_preflight["shader_code_sha256"]=source_mat.shader.code.sha256_text();owner_preflight["shader_file_sha256"]=FileAccess.get_sha256("res://crop_a54_leaf.gdshader")
 var params:Dictionary={}
 for u in source_mat.shader.get_shader_uniform_list():
  var val:Variant=source_mat.get_shader_parameter(u.name)
  if val is Texture2D:params[u.name]={"path":val.resource_path,"id":val.get_instance_id(),"size":str(val.get_size())}
  else:params[u.name]=str(val)
 owner_preflight["actual_shader_params"]=params
 if source_mat.shader.resource_path!="res://crop_a54_leaf.gdshader" or source_mat.shader.code.sha256_text()!=ACTIVE_A54_SHA or owner_preflight.shader_file_sha256!=ACTIVE_A54_SHA:return owner_fail("exact active inherited A54 shader source")
 var target:=Vector3(-152.901,.05,-115.063);var matches:int=0
 for row:Dictionary in field.rows:
  if row.model=="corn-row" and row.points==2 and row.scale==Vector3.ONE and row.point.distance_to(target)<.002:
   selected=row;matches+=1
 owner_preflight["canonical_row_matches"]=matches
 if matches!=1:return owner_fail("exact selected paired mature row")
 var site_matches:Array=[]
 for p in geometry.crop_sites:
  if p[2]!="feedcrop":continue
  for xz in [Vector2(46.093,9.812),Vector2(48.105,10.062)]:
   if Vector2(p[0],p[1]).distance_to(xz)<.001:site_matches.append(p)
 owner_preflight["canonical_sites"]=site_matches
 if site_matches.size()!=2:return owner_fail("exact two original plan sites")
 owner_preflight["selected_row"]=selected;owner_preflight["canonical_row_transform"]=str(source_root());owner_preflight["ok"]=true
 return write139("a153-owner-preflight.json",owner_preflight)
func source_root()->Transform3D:
 return Transform3D(Basis(Vector3.UP,float(selected.yaw)).scaled_local(selected.scale),selected.point)
func source_transform(key:String)->Transform3D:
 return source_root()*field.batches[key][1]
func prepare_meshes()->bool:
 var candidate:=load(ASSET) as PackedScene
 if not candidate:return false
 var obj:=candidate.instantiate() as Node3D
 if not obj:return false
 var meshes:Array[Node]=obj.find_children("*","MeshInstance3D",true,false)
 if obj is MeshInstance3D:meshes.push_front(obj)
 if meshes.size()!=1:obj.free();return false
 var n:=meshes[0] as MeshInstance3D
 var sm:=n.mesh.surface_get_material(0) as StandardMaterial3D
 if not sm or not sm.albedo_texture or not sm.normal_texture or sm.emission_enabled or sm.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or absf(sm.alpha_scissor_threshold-.5)>.0001 or n.mesh.surface_get_array_index_len(0)/3!=13936:obj.free();return false
 if sm.albedo_texture.get_size()!=Vector2(1024,1664) or sm.normal_texture.get_size()!=Vector2(512,832):obj.free();return false
 var source_shader:=source_mat.shader
 var code:=source_shader.code
 var normal_line:="NORMAL=normalize(mix(FRONT_FACING?NORMAL:-NORMAL,up,.52));"
 var emission_line:="BACKLIGHT=ALBEDO*.23;EMISSION=base*.025;AO=.92;"
 if not code.contains(normal_line) or not code.contains(emission_line):obj.free();return false
 control_shader=Shader.new();control_shader.code=code.replace(normal_line,"NORMAL=normalize(FRONT_FACING?NORMAL:-NORMAL);").replace(emission_line,"BACKLIGHT=ALBEDO*.23;EMISSION=vec3(0.);AO=.92;")
 var source_test:=source_mat.duplicate() as ShaderMaterial
 # Freeze ONLY isolated test row wind; actual surrounding crop owners remain live originals.
 source_test.set_shader_parameter("wind_strength",0.)
 control_mat=source_test.duplicate() as ShaderMaterial;control_mat.shader=control_shader
 for u in source_shader.get_shader_uniform_list():
  var key:String=u.name;var v:Variant=source_test.get_shader_parameter(key)
  if v!=null:control_mat.set_shader_parameter(key,v)
 candidate_mat=source_test.duplicate() as ShaderMaterial
 candidate_mat.set_shader_parameter("albedo_map",sm.albedo_texture)
 source_mesh=near_mm.mesh.duplicate() as ArrayMesh;source_mesh.surface_set_material(0,source_test)
 control_mesh=near_mm.mesh.duplicate() as ArrayMesh;control_mesh.surface_set_material(0,control_mat)
 candidate_mesh=n.mesh.duplicate() as ArrayMesh;candidate_mesh.surface_set_material(0,candidate_mat)
 obj.free()
 var marker_shader:=Shader.new()
 marker_shader.code="shader_type spatial;render_mode unshaded,cull_disabled,shadows_disabled;uniform sampler2D alpha_map:source_color,filter_linear_mipmap_anisotropic;uniform float cutoff=.5;void fragment(){if(texture(alpha_map,UV).a<cutoff){discard;}ALBEDO=vec3(1.,0.,1.);}"
 var mm:=ShaderMaterial.new();mm.shader=marker_shader;mm.set_shader_parameter("alpha_map",source_test.get_shader_parameter("albedo_map"));mm.set_shader_parameter("cutoff",source_test.get_shader_parameter("alpha_cutoff"))
 marker_mesh=near_mm.mesh.duplicate() as ArrayMesh;marker_mesh.surface_set_material(0,mm)
 chosen_mesh=MeshInstance3D.new();chosen_mesh.name="A153SingleExactCropRowQA";chosen_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;chosen_mesh.visible=false;add_child(chosen_mesh)
 return true
func texture_receipt(mesh:ArrayMesh)->Dictionary:
 var m:=mesh.surface_get_material(0) as ShaderMaterial;var rows:Dictionary={}
 for role in ["albedo_map","normal_map"]:
  var t:=m.get_shader_parameter(role) as Texture2D
  if not t:return {}
  var im:=t.get_image()
  if not im or im.is_empty():return {}
  var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(im.get_data())
  rows[role]={"id":t.get_instance_id(),"size":[im.get_width(),im.get_height()],"format":im.get_format(),"mips":im.get_mipmap_count(),"compressed":im.is_compressed(),"payload_sha":h.finish().hex_encode()}
 return {"triangles":mesh.surface_get_array_index_len(0)/3,"shader_sha":m.shader.code.sha256_text(),"wind":m.get_shader_parameter("wind_strength"),"alpha_cutoff":m.get_shader_parameter("alpha_cutoff"),"use_alpha":m.get_shader_parameter("use_alpha"),"field_saturation":m.get_shader_parameter("field_saturation"),"field_value":m.get_shader_parameter("field_value"),"textures":rows}
func hide_selected()->bool:
 hidden={}
 for key in field.batches:
  if not str(key).begins_with("corn-row-"):continue
  var m:MultiMesh=field.batches[key][0];var expected:=source_transform(key)
  for i in m.visible_instance_count:
   var t:=m.get_instance_transform(i)
   if t.is_equal_approx(expected):
    if not hidden.is_empty():return false
    hidden={"key":key,"index":i,"transform":t}
 if hidden.is_empty():return false
 var obj:MultiMesh=field.batches[hidden.key][0]
 # Exactly one logical row hidden from actual current owner; standalone uses same canonical near transform.
 obj.set_instance_transform(hidden.index,Transform3D(hidden.transform.basis,hidden.transform.origin+Vector3.DOWN*1000.))
 chosen_mesh.global_transform=field.global_transform*source_transform("corn-row-0")
 chosen_mesh.visible=true;return true
func show_selected()->bool:
 if not is_instance_valid(chosen_mesh):return false
 chosen_mesh.visible=false
 if hidden.is_empty():return true
 var m:MultiMesh=field.batches[hidden.key][0];m.set_instance_transform(hidden.index,hidden.transform)
 var ok:=m.get_instance_transform(hidden.index).is_equal_approx(hidden.transform);hidden={};return ok
func floor_at(xz:Vector2)->Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,2.5,xz.y),Vector3(xz.x,-1.,xz.y));q.exclude=[player.get_rid()]
 var h:=get_world_3d().direct_space_state.intersect_ray(q)
 if h.is_empty() or h.normal.y<.8 or h.position.y>.5:return {}
 return h
func camera_for(dist:float)->Dictionary:
 var aim:Vector3=field.global_transform*selected.point+Vector3.UP*1.35
 for angle in [0.,.45,-.45,.85,-.85,1.57,-1.57,PI]:
  var dir:=Vector2(0,-1).rotated(angle);var h:=dist;var eye:=Vector3.ZERO;var good:=true
  for i in range(5):
   var xz:=Vector2(aim.x,aim.z)+dir*h;var floor:=floor_at(xz)
   if floor.is_empty():good=false;break
   eye=Vector3(xz.x,floor.position.y+1.55,xz.y)
   if absf(eye.y-aim.y)>=dist:good=false;break
   h=sqrt(dist*dist-pow(eye.y-aim.y,2))
  if not good or absf(eye.distance_to(aim)-dist)>.002:continue
  var ray:=PhysicsRayQueryParameters3D.create(eye,aim);ray.exclude=[player.get_rid()]
  if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  return {"eye":eye,"aim":aim,"distance":eye.distance_to(aim)}
 return {}
func restore_source()->bool:
 var ok:=true
 if is_instance_valid(chosen_mesh):ok=show_selected()
 if is_instance_valid(field) and not source_save.is_empty():
  ok=restore_batches(source_save) and ok;field_restore(field_save)
 if cam_saved and is_instance_valid(cam139):cam139.transform=cam_original_local
 return ok
func reject(reason:String)->bool:
 var ok:=restore_source();return fail139("A153 "+reason+" restored="+str(ok))
func stable(terrain:Dictionary,physical:Dictionary,vehicles:Dictionary,lit:Dictionary,sky:Dictionary,cam:Transform3D,pp:Transform3D,pu:int)->bool:
 return terrain_receipt()==terrain and snapshot139()==physical and vehicle_lod_receipt139()==vehicles and light_receipt()==lit and sky_receipt()==sky and canonical_crop()==canonical and cam139.global_transform==cam and probe139.global_transform==pp and probe139.update_mode==pu and probe139.reflection_mask==original_mask139 and get_tree().paused and get_viewport().scaling_3d_scale==1. and get_viewport().msaa_3d==Viewport.MSAA_DISABLED
func shot139(tag:String)->bool:
 if tag!="alternate-probe-on":
  if tag not in ["original-probe-on","original-probe-off","source-owner-magenta","alternate-probe-off","original-restored"]:return reject("unexpected parent stage")
  checkpoint139("a153-skip-terrain-only-shot-"+tag);return true
 if pair_done or scenario139!="daylight" or not get_tree().paused or tile139.is_visible_in_tree()!=accept.source_tile_visible_during_candidate:return reject("approved R5 stage unavailable")
 var terrain:=terrain_receipt()
 if terrain.is_empty():return reject("actual R5 owner unavailable")
 cam_original=cam139.global_transform;cam_original_local=cam139.transform;cam_original_parent=cam139.get_parent().get_instance_id();cam_saved=true
 if not exact_focus():return reject("exact mature source row/batch absent")
 source_save=batch_state();field_save=field_state();canonical=canonical_crop()
 var physical:=snapshot139();var vehicles:=vehicle_lod_receipt139();var lit:=light_receipt();var sky:=sky_receipt();var pp:=probe139.global_transform;var pu:=probe139.update_mode
 if lit.is_empty() or sky.is_empty() or physical.fixtures!=45 or not physical.facade.all_wall_surfaces_exact_material:return reject("A55/sky scope mismatch")
 if not prepare_meshes():return reject("exact original/candidate material gate")
 var src:=texture_receipt(source_mesh);var ctrl:=texture_receipt(control_mesh);var cand:=texture_receipt(candidate_mesh)
 if src.is_empty() or ctrl.is_empty() or cand.is_empty() or cand.textures.albedo_map.mips<1 or not cand.textures.albedo_map.compressed or src.triangles!=13936 or ctrl.triangles!=13936 or cand.triangles!=13936 or src.textures!=ctrl.textures or src.textures.normal_map!=cand.textures.normal_map or src.wind!=0. or ctrl.wind!=0. or cand.wind!=0. or src.alpha_cutoff!=cand.alpha_cutoff or src.field_value!=cand.field_value or src.field_saturation!=cand.field_saturation or src.shader_sha!=cand.shader_sha or src.shader_sha==ctrl.shader_sha:return reject("near owner shader/texture parity")
 var views:Array=[]
 for dist in [2.,6.]:
  var pick:=camera_for(dist)
  if pick.is_empty():return reject("actual safe crop eye camera unavailable")
  cam139.global_position=pick.eye;cam139.look_at(pick.aim,Vector3.UP)
  var cam:=cam139.global_transform
  # Refresh ONLY the existing crop owner for this camera, preserving its logical row/site ledger; restore exact buffers after both views.
  field.refresh()
  var per_view:=batch_state();var before:=batch_digest(per_view)
  if not hide_selected():return reject("one actual visible source crop row cannot be isolated")
  var source_owner:Dictionary=hidden.duplicate();var frozen:=batch_digest(batch_state())
  var pose:=chosen_mesh.global_transform
  var out:Array=[]
  for mode in ["original","mask","control","candidate"]:
   chosen_mesh.mesh=source_mesh if mode=="original" else marker_mesh if mode=="mask" else control_mesh if mode=="control" else candidate_mesh
   if not stable(terrain,physical,vehicles,lit,sky,cam,pp,pu) or chosen_mesh.global_transform!=pose or batch_digest(batch_state())!=frozen:return reject("fixed native scene parity before "+mode)
   var shot_tag:="a153-%dm-%s"%[int(dist),mode]
   if not await super.shot139(shot_tag):restore_source();return false
   var shot:Dictionary=shots139.back()
   if not exact_native_raster_size(shot) or shot.frames_observed<4 or not stable(terrain,physical,vehicles,lit,sky,cam,pp,pu) or chosen_mesh.global_transform!=pose or batch_digest(batch_state())!=frozen:return reject("native actual raster/owner parity "+mode)
   out.append(shot)
  if not show_selected() or batch_digest(batch_state())!=before:return reject("per-view source row restore")
  views.append({"distance_m":dist,"measured_distance":pick.distance,"forced_near_diagnostic":true,"canonical_row":selected,"owner_before":source_owner,"near_transform":str(pose),"views":out,"source_batch_receipt":before,"fixed_hidden_batch_receipt":frozen})
 var restored:=restore_source()
 var flags={"source_buffers":batch_digest(batch_state())==batch_digest(source_save),"source_metrics":field_state()==field_save,"source_canonical":canonical_crop()==canonical,"world_snapshot":snapshot139()==physical,"terrain":terrain_receipt()==terrain,"vehicles":vehicle_lod_receipt139()==vehicles,"lighting":light_receipt()==lit,"sky":sky_receipt()==sky,"camera_local":cam139.transform==cam_original_local,"camera_global":cam139.global_transform==cam_original,"camera_parent":cam139.get_parent().get_instance_id()==cam_original_parent,"isolated_row_hidden":not chosen_mesh.visible,"restore":restored}
 write139("a153-restoration.json",{"flags":flags})
 if flags.values().has(false):return reject("exact source restore "+str(flags))
 pair_done=true
 var ok:=write139("a153-maize-proof.json",{"actual_world":true,"qa_only":true,"accepted_stage_ref":accept.source_ref,"accepted_terrain_receipt_sha256":acceptance_sha,"candidate_scope":"one canonical mature crop row 2m/6m forced near, no other LOD changes; crop terrain outside accepted courtyard patch","source_restored":true,"canonical":canonical,"source":src,"control":ctrl,"candidate":cand,"views":views,"exact_near_triangles":13936,"physical_control":"original A54 geometry, near-only emission zero and no upward normal forcing, original A54 backlight and all other parameters retained; photo candidate uses unchanged A54 original shader plus photo and leaf geometry; source wind frozen for isolated row; same cast shadow OFF for all","owner_preflight":owner_preflight,"grass_sky":"R5 grass/sky unchanged, A145 runtime appearance not integrated in this branch","visual_acceptance_pending":true})
 if ok:print("A153_ACTUAL_MAIZE_PAIR_CAPTURED_REVIEW_REQUIRED")
 return ok
