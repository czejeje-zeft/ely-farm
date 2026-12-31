extends "res://vegetation_light_qa.gd"
# Isolated representative actual GL policy lane. Same real world/scene;
# ordinary R2 runner captures New and approved historical environment/pose.
# External authoritative WorldLightSnapshot and reviewed physical card
# registry are mandatory, no hidden fallback or global env writes.
const POLICY=preload("res://vegetation_lighting_policy_runtime_color.gd")
const MARKER=preload("res://vegetation_light_qa.gd")
const SAME_OWNER=preload("res://same_owner_far_probe.gd")
var policy:RefCounted=POLICY.new()
var exact_slots:Array[Dictionary]=[]
var pilot_far:Array[Node3D]=[]
var immutable_materials:Array=[]
var registry_active:RefCounted
var physical_before:Dictionary={}
func all_pilot_slots(w:Node)->void:
 exact_slots.clear();pilot_far.clear()
 # Exact visible foreground from established A113 picked owner batch.
 for e in targets:
  if str(e.category).begins_with("cal"):
   exact_slots.append({"node":e.node,"surface":e.surface,"material":e.material,"source":"res://assets/generated/plant-a12/calathea_orbifolia_01_a-mid.glb","profile":"foreground_a113","tier":"near","category":e.category})
 # All private courtyard Island02 actual owners, both loaded source LODs.
 # Only active natural far cards replaced. No shade proxy or other assets.
 for t in w.home.dynamic_trees:
  if t.species!="island_tree_02":continue
  assert(t.near_model and t.mid_model and t.far_model)
  if t.far_model.is_visible_in_tree():pilot_far.append(t)
  for spec in [{"tier":"near","model":t.near_model},{"tier":"mid","model":t.mid_model}]:
   var part:Node3D=spec.model
   var source:String=part.scene_file_path
   assert(source.ends_with("island_tree_02-mid.glb") if spec.tier=="mid" else source.ends_with("island_tree_02-eco.glb") or source.ends_with("island_tree_02-detail.glb"))
   var count:=0
   for n in part.find_children("*","MeshInstance3D",true,false):
    for i in range(n.mesh.get_surface_count()):
     var m:Material=n.get_active_material(i);assert(m is StandardMaterial3D)
     exact_slots.append({"node":n,"surface":i,"material":m,"source":source,"profile":"private_courtyard_a26","tier":spec.tier,"root":str(t.get_path()),"owner_lod_state":t.state,"active":part.is_visible_in_tree()});count+=1
   assert(count==3)
 assert(pilot_far.size()>0,"Actual source-matched far card must exist; no forced LOD")
func full_slot_witness()->Array:
 var a:Array=[]
 for e in exact_slots:
  var active:=active_mat(e.node,e.surface)
  a.append({"node":node_witness(e.node),"surface":e.surface,"tier":e.tier,"active":e.node.is_visible_in_tree(),"source":e.source,"root":e.get("root",""),"material":material_witness(active)})
 return a
func near_roles_apply(mode:String)->Array:
 var out:Array=[]
 # All clones prepared before first swap; fail closed on descriptor/source
 # mismatch without partial application. Shared source descriptor cache.
 var staged:Array=[]
 for e in exact_slots:
  var d:Dictionary=policy.descriptor(e.source,e.material.resource_name,e.profile)
  var clone:StandardMaterial3D=policy.near_material(e.material,d,mode)
  assert(clone.resource_name==e.material.resource_name)
  var proof:Dictionary=clone.get_meta("world_light_policy")
  assert(proof.world_snapshot==policy.verify_bound_world() and proof.source.source_asset==e.source)
  staged.append({"entry":e,"clone":clone,"receipt":proof})
 for r in staged:
  swap(r.entry,r.clone)
  out.append({"owner":str(r.entry.node.get_path()),"tier":r.entry.tier,"surface":r.entry.surface,"active":r.entry.node.is_visible_in_tree(),"receipt":val(r.receipt)})
 return out
func actual_registry_apply(w:Node,mode:String,factory:Callable)->Array:
 registry_active=factory.call(policy,mode)
 assert(is_instance_valid(registry_active) and registry_active.has_method("reconcile") and registry_active.has_method("restore_all"))
 var out:Array=[]
 for t in pilot_far:
  var r:Dictionary=registry_active.reconcile(t,w.tree_light_a122,get_viewport().get_camera_3d())
  if not r.get("migrated",false):
   out.append({"root":str(t.get_path()),"family":t.species,"failure":val(r)})
   continue
  assert(r.policy.world_snapshot==policy.verify_bound_world() and r.policy.mode==mode,"Far material did not consume same authoritative snapshot/mode")
  var bound:Dictionary=registry_active.owners[t.get_instance_id()]
  var card:MeshInstance3D=bound.card
  var material:ShaderMaterial=bound.material
  assert(card and card.is_visible_in_tree() and card.material_override==material and material.shader.resource_path=="res://family_card_world_light_v1.gdshader")
  assert(float(r.policy.emission)==0. and not "EMISSION=" in material.shader.code.replace(" ","").replace("\n",""))
  out.append({"root":str(t.get_path()),"family":t.species,"actual_lod_state":t.state,"registry":val(r),"actual_owner_instance_id":str(t.get_instance_id()),"actual_owner_transform":str(t.global_transform),"actual_card_path":str(card.get_path()),"actual_card_instance_id":str(card.get_instance_id()),"actual_card_transform":str(card.global_transform),"actual_view":int(bound.view),"actual_source_angle":material.get_shader_parameter("source_angle"),"actual_shader_path":material.shader.resource_path,"actual_shader_sha256":FileAccess.get_sha256(material.shader.resource_path),"source_material_zero_emission":true,"normal_oracle_unverified":true,"pooled_far_mask_not_per_instance":true})
 return out
func policy_restore(before:Dictionary)->void:
 if is_instance_valid(registry_active):
  registry_active.restore_all();registry_active=null
 restore();assert_restored(before)
 assert(full_slot_witness()==immutable_materials,"Inactive or active near/mid source identity not restored")
 assert(policy.verify_bound_world()==report.world_snapshot)
 assert(state_callback.call()==physical_before)
func marker_capture(w:Node,out:String,tag:String,record_key:String)->void:
 var marker:=MARKER.new();add_child(marker)
 marker.capture_callback=capture_callback
 for e in targets:marker.target(e.node,e.surface,e.category)
 var before_marker:Array=[]
 for e in marker.targets:
  before_marker.append({"node":marker.node_witness(e.node),"surface":e.surface,"material":marker.material_witness(e.material)})
 for e in marker.targets:
  var m:Material=e.material
  marker.swap(e,marker.shader_clone(e,true) if m is ShaderMaterial else marker.standard_debug(m,e.category,true))
 var palette:Node3D=marker.marker_palette(w)
 await render_shot(w,out,tag)
 var coords:Array=[]
 for e in marker.marker_world:
  var p:Dictionary=marker.project_to_raster(get_viewport().get_camera_3d(),e.world,Vector2i(1280,700));p["category"]=e.category;coords.append(p)
 palette.free();marker.marker_world.clear();marker.restore()
 var after_marker:Array=[]
 for e in marker.targets:
  after_marker.append({"node":marker.node_witness(e.node),"surface":e.surface,"material":marker.material_witness(marker.active_mat(e.node,e.surface))})
 assert(before_marker==after_marker and marker.standard_saved.is_empty())
 report[record_key]={"palette_sites":coords,"owner_projection_guard":marker.owner_projection(),"actual_native_depth_mask":true}
 marker.free()
func checkpoint(out:String,stage:String,status:String)->void:
 report["partial_status"]=status;report["rows"]=rows.duplicate(true)
 var f:=FileAccess.open(out.path_join(stage+"-shared-vegetation-partial.json"),FileAccess.WRITE);assert(f)
 f.store_string(JSON.stringify(report,"\t"));f.flush();f.close()
func run_shared_policy_stage(w:Node,out:String,stage:String,cap:Callable,physical:Callable,authority:RefCounted,shader_sha:String,registry_factory:Callable,world_validator:Callable,baseline_row:Dictionary)->Dictionary:
 assert(stage in ["clear","overcast","moon-down"] and DisplayServer.get_name()!="headless")
 assert(cap.is_valid() and physical.is_valid() and registry_factory.is_valid() and world_validator.is_valid())
 capture_callback=cap;state_callback=physical
 targets.clear();target_keys.clear();rows.clear();report.clear()
 # Same archive-matched actual pose for near/mid/far in one ordinary world.
 assert(get_viewport().get_camera_3d().global_position.distance_to(Vector3(-69.44052,1.616868,-77.75))<.0001)
 assert(absf(get_viewport().get_camera_3d().fov-72.)<.0001)
 policy.bind_world_snapshot(w,authority,shader_sha)
 report["world_snapshot"]=policy.verify_bound_world()
 report["approximate_gl_appearance_only"]=true;report["source_physics_untuned"]=true;report["claim_global_visual_acceptance"]=false
 # Actual immutable old state and masks first, even if candidate gate fails.
 physical_before=physical.call()
 assert(baseline_row.id==stage+"-A" and baseline_row.png_sha256==FileAccess.get_sha256(out.path_join(stage+"-A.png")))
 rows.append(baseline_row);checkpoint(out,stage,"A_raw")
 await render_shot(w,out,stage+"-A2");checkpoint(out,stage,"A2_raw")
 collect_cals(w);collect_island(w);all_pilot_slots(w)
 report["source_readbacks"]=source_readbacks();immutable_materials=full_slot_witness()
 report["all_source_slots"]=immutable_materials;report["actual_pilot_far_count"]=pilot_far.size()
 var before:=snapshot();report["before"]=before
 await marker_capture(w,out,stage+"-A-owner","A_owner");checkpoint(out,stage,"A_owner_raw")
 assert_restored(before);assert(full_slot_witness()==immutable_materials and policy.verify_bound_world()==report.world_snapshot)
 report["world_rule_baseline"]=world_validator.call(w,stage+"-A","baseline")
 # Same source rule in both geometry and naturally active far. Separate
 # physical-source B and optional approximate class C. Neither is acceptance.
 var modes:Array=[POLICY.SOURCE_MODE,POLICY.REVIEW_MODE] if stage!="moon-down" else [POLICY.REVIEW_MODE]
 for mode in modes:
  var label:="B-source" if mode==POLICY.SOURCE_MODE else "C-calibrated"
  var attempts:Dictionary={"near_mid":near_roles_apply(mode)}
  report[label]=attempts
  checkpoint(out,stage,label+"_near_mid_pre_far")
  attempts["far"]=actual_registry_apply(w,mode,registry_factory)
  var failures:Array=attempts.far.filter(func(r):return r.has("failure"))
  if not failures.is_empty():
   policy_restore(before);checkpoint(out,stage,label+"_far_unqualified_exact_restored")
   assert(false,"Exact actual far policy unqualified; raw A saved and original state restored")
  assert(state_callback.call()==physical_before and policy.verify_bound_world()==report.world_snapshot)
  await render_shot(w,out,stage+"-"+label);checkpoint(out,stage,label+"_raw")
  attempts["world_rule_receipt"]=world_validator.call(w,stage+"-"+label,mode)
  if stage in ["clear","overcast"] and mode==POLICY.SOURCE_MODE:
   assert(pilot_far.size()==1 and registry_active.owners.size()==1,"Exact naturally active single same-source far owner required")
   var t:Node3D=pilot_far[0]
   var bound:Dictionary=registry_active.owners[t.get_instance_id()]
   var native_probe:=SAME_OWNER.new();add_child(native_probe)
   report[stage+"_same_owner_source"]=await native_probe.run_probe(w,out,stage,t,bound,authority,capture_callback,state_callback,rows[-1])
   native_probe.free()
   checkpoint(out,stage,"B-source_same_owner_exact_restored")
  if mode==POLICY.REVIEW_MODE:
   await marker_capture(w,out,stage+"-"+label+"-owner","C_owner");checkpoint(out,stage,label+"_owner")
  policy_restore(before);checkpoint(out,stage,label+"_exact_restored")
 await render_shot(w,out,stage+"-restored");policy_restore(before)
 report["source_resources_and_actual_world_snapshot_restored"]=true
 report["visual_acceptance_not_claimed"]=true
 checkpoint(out,stage,"complete_shared_policy_actual_candidate_only")
 return report.duplicate(true)
