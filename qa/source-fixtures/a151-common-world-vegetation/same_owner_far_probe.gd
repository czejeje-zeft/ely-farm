extends "res://vegetation_light_qa.gd"
# Isolated native clear same-owner lit/unlit experiment. Only visibility or
# diagnostic material overrides of the identified actual source owner change.
# This does not force production LOD, replace geometry, reparent, move source,
# change shadows/colliders, or claim normal/photoreal acceptance.
const ADAPTER=preload("res://vegetation_light_qa.gd")
const LOD_QUALITY=preload("res://family_lod_eligibility.gd")
func tree_witness(owner:Node3D)->Dictionary:
 var a:Array=[]
 for role in ["near_model","mid_model","far_model","shade_model"]:
  var part:Node3D=owner.get(role)
  assert(part)
  var nodes:Array=[]
  for n in part.find_children("*","GeometryInstance3D",true,false):
   if not mesh_for(n):continue
   var mats:Array=[]
   for i in range(mesh_for(n).get_surface_count()):mats.append(material_witness(active_mat(n,i)))
   nodes.append({"node":node_witness(n),"local_visible":n.visible,"source_scene":scene_owner(n),"surface_materials":mats})
  a.append({"role":role,"id":str(part.get_instance_id()),"path":str(part.get_path()),"transform":str(part.global_transform),"visible":part.visible,"visible_tree":part.is_visible_in_tree(),"source_scene":part.scene_file_path,"nodes":nodes})
 return {"root":str(owner.get_path()),"id":str(owner.get_instance_id()),"state":int(owner.state),"transform":str(owner.global_transform),"species":str(owner.species),"height":float(owner.height),"high":bool(owner.high),"parts":a}
func others(w:Node,owner:Node3D)->Array:
 var out:Array=[]
 for t in w.home.dynamic_trees:
  if t==owner:continue
  # Unchanged original source identities; no shader readback-induced mutation.
  var p:Array=[]
  for role in ["near_model","mid_model","far_model","shade_model"]:
   var n:Node3D=t.get(role)
   if not n:p.append(null);continue
   var records:Array=[]
   for child in n.find_children("*","GeometryInstance3D",true,false):
    if not mesh_for(child):continue
    var ids:Array=[]
    for i in range(mesh_for(child).get_surface_count()):ids.append(str(active_mat(child,i).get_instance_id()) if active_mat(child,i) else "")
    records.append([node_witness(child),ids])
   p.append([str(n.get_instance_id()),str(n.global_transform),n.visible,n.is_visible_in_tree(),records])
  out.append([str(t.get_instance_id()),str(t.global_transform),int(t.state),p])
 return out
func collider_witness(w:Node)->Array:
 var out:Array=[]
 for n in w.geometry.find_children("*","CollisionShape3D",true,false):
  var c:=n as CollisionShape3D;var b:=c.get_parent() as StaticBody3D
  if not b:continue
  assert(c.shape)
  out.append([str(c.get_path()),str(c.get_instance_id()),str(c.shape.get_instance_id()),str(c.global_transform),c.disabled,b.collision_layer,b.collision_mask])
 assert(out.size()==1003)
 return out
func proof(w:Node,t:Node3D,authority:RefCounted,saved:Dictionary)->void:
 assert(authority.verify_authoritative(w) and authority.receipt()==saved.authority and w.get_meta("world_light_snapshot_qa")==authority)
 assert(state_callback.call()==saved.physical,"Same owner diagnostic physical/world state changed")
 assert(others(w,t)==saved.others,"Unrelated tree owner changed")
 assert(collider_witness(w)==saved.colliders,"Actual source collider identities changed")
 assert(t.state==2 and str(t.global_transform)==saved.owner.transform and t.species==saved.owner.species and t.height==saved.owner.height)
 var own:Dictionary=tree_witness(t)
 assert(own.parts[3]==saved.owner.parts[3],"Shadow-only source must remain byte-exact")
 # Only genuine Eco/MID/far visibility and temporary diagnostic material
 # may differ. Their transform and mesh identities must remain exact.
 assert(int(t.near_model.visible)+int(t.mid_model.visible)+int(t.far_model.visible)==1,"Exactly one same-owner visual representation required")
 for i in [0,1,2]:
  var x:Dictionary=own.parts[i];var y:Dictionary=saved.owner.parts[i]
  for key in ["role","id","path","transform","source_scene"]:assert(x[key]==y[key])
  assert(x.nodes.size()==y.nodes.size())
  for j in range(x.nodes.size()):
   var xx:Dictionary=x.nodes[j].node;var yy:Dictionary=y.nodes[j].node
   for key in ["node","transform","mesh","cast_shadow","layers"]:assert(xx[key]==yy[key])
func local_marker(w:Node,out:String,tag:String)->Dictionary:
 var a:=ADAPTER.new();add_child(a)
 a.capture_callback=capture_callback
 for e in targets:a.target(e.node,e.surface,e.category)
 var before:Array=[]
 for e in a.targets:before.append({"owner":a.node_witness(e.node),"surface":e.surface,"material":a.material_witness(e.material)})
 for e in a.targets:a.swap(e,a.shader_clone(e,true) if e.material is ShaderMaterial else a.standard_debug(e.material,e.category,true))
 var palette:=a.marker_palette(w)
 await a.render_shot(w,out,tag)
 var sites:Array=[]
 for e in a.marker_world:
  var p:=a.project_to_raster(get_viewport().get_camera_3d(),e.world,Vector2i(1280,700));p.category=e.category;sites.append(p)
 palette.free();a.marker_world.clear();a.restore()
 var after:Array=[]
 for e in a.targets:after.append({"owner":a.node_witness(e.node),"surface":e.surface,"material":a.material_witness(a.active_mat(e.node,e.surface))})
 assert(before==after and a.standard_saved.is_empty(),"Same-owner marker exact restoration failed")
 var result:Dictionary={"palette_sites":sites,"owner_projection_guard":a.owner_projection(),"row":a.rows[-1],"native_depth_owner_mask":true,"before_after_exact":true}
 a.free();return result
func unlit(w:Node,out:String,tag:String)->Dictionary:
 var b:=snapshot()
 for e in targets:
  var mat:Material=e.material
  if mat is ShaderMaterial:
   assert(mat.shader.resource_path=="res://family_card_world_light_v1.gdshader" and not "EMISSION=" in mat.shader.code.replace(" ","").replace("\n",""))
   swap(e,shader_clone(e,false))
  else:
   assert(mat is StandardMaterial3D and not mat.emission_enabled)
   var q:=mat.duplicate() as StandardMaterial3D
   q.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;q.disable_fog=true;q.emission_enabled=false
   swap(e,q)
 var palette:=marker_palette(w)
 await render_shot(w,out,tag)
 var coords:Array=[]
 for e in marker_world:
  var p:=project_to_raster(get_viewport().get_camera_3d(),e.world,Vector2i(1280,700));p.category=e.category;coords.append(p)
 palette.free();marker_world.clear();restore();assert_restored(b)
 return {"palette_sites":coords,"row":rows[-1],"unlit_exact_diagnostic_restore":true,"encoding_native_palette_only_not_physical_reflectance":true}
func native_cost(w:Node,t:Node3D,authority:RefCounted,saved:Dictionary)->Dictionary:
 # Same native GL software renderer/pose, 2 warm frames then seven measured
 # frame intervals. Not GPU timers or a physical Android speed claim.
 assert(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility")
 for i in range(2):await RenderingServer.frame_post_draw
 var samples:Array=[]
 for i in range(7):
  var started:=Time.get_ticks_usec();await RenderingServer.frame_post_draw
  samples.append({"frame_wall_ms":float(Time.get_ticks_usec()-started)/1000.,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"process_s":Performance.get_monitor(Performance.TIME_PROCESS),"physics_s":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS),"fps":Performance.get_monitor(Performance.TIME_FPS),"video_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)})
 proof(w,t,authority,saved)
 return {"native_GL_repeated_samples":samples,"warmup_frames":2,"frame_count":7,"adapter":RenderingServer.get_video_adapter_name(),"gpu_cpu_split_unavailable":true,"physical_android_unmeasured":true}
func geometry_slots(part:Node3D,role_prefix:String,mr:Dictionary,triangles:int,sha256:String)->Array:
 assert(FileAccess.get_sha256(part.scene_file_path)==sha256)
 var slots:Array=[];var tris:int=0
 for n in part.find_children("*","MeshInstance3D",true,false):
  for i in range(n.mesh.get_surface_count()):
   var sm:=active_mat(n,i) as StandardMaterial3D
   assert(sm and sm.has_meta("world_light_policy") and n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
   var p:Dictionary=sm.get_meta("world_light_policy")
   assert(p.mode==mr.mode and p.world_snapshot==mr.world_snapshot and p.source.source_asset==part.scene_file_path and not sm.emission_enabled)
   var name:String=p.role;assert(name in ["bark","leaf","branch"])
   var j:int=["bark","leaf","branch"].find(name)
   assert(absf(float(p.source_f0)-float(mr.source_f0[j]))<.000001 and absf(float(p.effective_f0)-float(mr.effective_f0[j]))<.000001)
   assert(sm.backlight_enabled and sm.backlight.is_equal_approx(Color(.12,.20,.09,1.)) if name=="leaf" else not sm.backlight_enabled)
   assert(sm.albedo_texture and sm.normal_enabled and sm.normal_texture and sm.roughness_texture)
   assert(sm.albedo_texture.resource_path.get_file()==p.source.albedo.source_uri and sm.normal_texture.resource_path.get_file()==p.source.normal.source_uri and sm.roughness_texture.resource_path.get_file()==p.source.orm.source_uri)
   tris+=n.mesh.surface_get_array_index_len(i)/3
   slots.append({"node":n,"surface":i,"category":role_prefix+("trunk" if name=="bark" else name)})
 assert(slots.size()==3 and tris==triangles,"Exact source triangle contract changed")
 return slots
func run_probe(w:Node,out:String,stage:String,owner:Node3D,bound:Dictionary,authority:RefCounted,cap:Callable,physical:Callable,lit_card:Dictionary)->Dictionary:
 capture_callback=cap;state_callback=physical
 assert(stage in ["clear","overcast"],"Night probe unchanged")
 var sample:Dictionary=w.simulation_climate.sample()
 var stamp:int=1811244600 if stage=="clear" else 1809183600
 var source_index:int=29771 if stage=="clear" else 29199
 var clouds:float=13.5 if stage=="clear" else 94.
 assert(int(sample.nominal_local_unix)==stamp and int(sample.source_index)==source_index and absf(float(sample.cloud_cover_pct)-clouds)<.001)
 var t:=owner;var card:MeshInstance3D=bound.card;var m:ShaderMaterial=bound.material
 assert(t.species=="island_tree_02" and absf(t.height-5.8)<.0001 and t.global_position.distance_to(Vector3(-83.3,-.07,-93.2))<.0001)
 assert(t.state==2 and not t.high and not t.near_model.visible and not t.mid_model.visible and t.far_model.visible and card.is_visible_in_tree())
 assert(t.near_model.scene_file_path=="res://assets/generated/tree-a26/island_tree_02-eco.glb" and FileAccess.get_sha256(t.near_model.scene_file_path)=="9ae8a98e4093ba713706951bbb5648cc4631b6c110af5f752ca8e356238cd558")
 assert(t.near_model.global_position.distance_to(Vector3(-83.26266,-.041014,-93.18443))<.0001 and t.near_model.scale.distance_to(Vector3.ONE*1.703881)<.0001)
 assert(card.global_position.distance_to(Vector3(-83.3,2.83,-93.2))<.0001 and card.mesh is QuadMesh and card.mesh.size.distance_to(Vector2.ONE*11.122854)<.0001)
 assert(card.material_override==m and int(bound.view)==1 and absf(float(m.get_shader_parameter("source_angle"))-PI*.5)<.0001)
 assert(m.get_shader_parameter("leaf_backlight")==Color(.12,.20,.09,1.) and m.get_shader_parameter("leaf_backlight") is Color)
 var mr:Dictionary=m.get_meta("world_light_policy")
 assert(mr.mode=="gl_source_uncompensated" and mr.world_snapshot==authority.receipt() and mr.source==t.near_model.scene_file_path)
 assert(lit_card.id==stage+"-B-source" and lit_card.png_sha256==FileAccess.get_sha256(out.path_join(lit_card.id+".png")))
 var cam:=get_viewport().get_camera_3d()
 assert(cam.global_position.distance_to(Vector3(-69.44052,1.616868,-77.75))<.0001 and absf(cam.fov-72.)<.0001)
 var saved:Dictionary={"owner":tree_witness(t),"others":others(w,t),"physical":physical.call(),"authority":authority.receipt(),"colliders":collider_witness(w)}
 # All source meshes are existing children of target owner, no new geometry.
 var slots:Array=geometry_slots(t.near_model,"island_near_",mr,108520,"9ae8a98e4093ba713706951bbb5648cc4631b6c110af5f752ca8e356238cd558")
 assert(t.mid_model.scene_file_path=="res://assets/generated/tree-a26/island_tree_02-mid.glb" and t.mid_model.global_transform==t.near_model.global_transform)
 var mid_slots:Array=geometry_slots(t.mid_model,"island_mid_",mr,53903,"9070ae75493b40325bb738698259dbb4d702e14b9ee5c03ee0f0bd3098fa7de9")
 assert(card.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 var lod_quality:=LOD_QUALITY.new();var eco_bounds:=lod_quality.projected_bounds(cam,t.near_model);var mid_bounds:=lod_quality.projected_bounds(cam,t.mid_model);var card_bounds:=lod_quality.projected_bounds(cam,t.far_model)
 var far_source:Node3D=t.far_model.get_child(0);var local_cam:=far_source.to_local(cam.global_position)
 var relative_angle:=fposmod(atan2(local_cam.x,local_cam.z),TAU)
 var angle_error:=absf(rad_to_deg(wrapf(relative_angle-float(m.get_shader_parameter("source_angle")),-PI,PI)))
 assert(absf(angle_error-48.106189)<.02)
 var policy_sha:=FileAccess.get_sha256("res://vegetation_lighting_policy_runtime_color.gd")
 var context:Dictionary={"family":t.species,"source_sha256":"9ae8a98e4093ba713706951bbb5648cc4631b6c110af5f752ca8e356238cd558","renderer":"gl_compatibility","material_policy_sha256":policy_sha,"world_profile":stage+"_historical_"+str(stamp)+"_"+str(source_index),"projected_height_px":eco_bounds.source_projected_height_px,"projected_visible_area_px2":eco_bounds.visible_px[2]*eco_bounds.visible_px[3],"near_plane_intersection":eco_bounds.near_plane_intersection}
 var contexts:Dictionary={}
 for tier in ["eco","mid","card"]:
  var c:Dictionary=context.duplicate(true);c.representation_sha256=context.source_sha256 if tier=="eco" else ("9070ae75493b40325bb738698259dbb4d702e14b9ee5c03ee0f0bd3098fa7de9" if tier=="mid" else str(bound.key).get_slice(":",2))
  assert(str(c.representation_sha256).length()==64);c.source_view_angle_error_deg=angle_error if tier=="card" else 0.;contexts[tier]=c
 # Actual source frame demonstrates card projection error. At this unqualified
 # conspicuous view retain exact source geometry, then test candidate MID.
 # No new screen threshold guessed and no production acceptance inferred.
 var selected:Dictionary=lod_quality.choose(contexts, {}, "card", true);assert(selected.tier=="eco")
 var report_out:Dictionary={"scope":"actual hidden Eco/MID source vs natural view1 card, same root/pose/world; no truth-normal/visual/production acceptance","owner":saved.owner,"snapshot":saved.authority,"phase":stage,"historical_source_index":source_index,"historical_nominal_local_unix":stamp,"historical_cloud_pct":clouds,"card_lit_row":lit_card,"source_angle_rad":m.get_shader_parameter("source_angle"),"actual_camera":str(cam.global_transform),"normal_oracle_verified":false,"lod_eligibility":selected,"lod_contexts":contexts,"actual_source_view_angle_error_deg":angle_error,"source_projected_bounds":eco_bounds,"mid_projected_bounds":mid_bounds,"card_projected_bounds":card_bounds,"exact_source_triangles":{"eco":108520,"mid":53903,"card":2},"mid_candidate_only":true,"world_normal_and_NdotL_deferred_unverified":true,"source_mesh_and_card_cast_shadow_off_unchanged":true,"shadow_proxy_unchanged":true,"cpu_normal_oracle_scope":"separate source decode; native filtered sampled normal unverified"}
 report_out.card_native_cost=await native_cost(w,t,authority,saved)
 target(card,0,"island_far_other")
 report_out.card_mask=await local_marker(w,out,stage+"-same-owner-card-mask")
 proof(w,t,authority,saved);report_out.card_unlit=await unlit(w,out,stage+"-same-owner-card-unlit");proof(w,t,authority,saved)
 # Visibility only in QA while actual LOD state2 remains unchanged. No call
 # to update_distance, no forcing runtime LOD system, no altered shadow proxy.
 targets.clear();target_keys.clear()
 t.far_model.hide();t.near_model.show();assert(not card.is_visible_in_tree() and t.near_model.is_visible_in_tree() and t.state==2)
 for e in slots:target(e.node,e.surface,e.category)
 proof(w,t,authority,saved);report_out.eco_native_cost=await native_cost(w,t,authority,saved);await render_shot(w,out,stage+"-same-owner-eco-lit");proof(w,t,authority,saved)
 report_out.eco_mask=await local_marker(w,out,stage+"-same-owner-eco-mask")
 proof(w,t,authority,saved);report_out.eco_unlit=await unlit(w,out,stage+"-same-owner-eco-unlit");proof(w,t,authority,saved)
 targets.clear();target_keys.clear();t.near_model.hide();t.mid_model.show()
 assert(not t.near_model.is_visible_in_tree() and t.mid_model.is_visible_in_tree() and not card.is_visible_in_tree() and t.state==2)
 for e in mid_slots:target(e.node,e.surface,e.category)
 proof(w,t,authority,saved);report_out.mid_native_cost=await native_cost(w,t,authority,saved);await render_shot(w,out,stage+"-same-owner-mid-lit");proof(w,t,authority,saved)
 report_out.mid_mask=await local_marker(w,out,stage+"-same-owner-mid-mask")
 proof(w,t,authority,saved);report_out.mid_unlit=await unlit(w,out,stage+"-same-owner-mid-unlit");proof(w,t,authority,saved)
 targets.clear();target_keys.clear();t.mid_model.hide();t.far_model.show()
 assert(tree_witness(t)==saved.owner,"Same-owner source/card/proxy state not exactly restored")
 proof(w,t,authority,saved);await render_shot(w,out,stage+"-same-owner-card-restored");proof(w,t,authority,saved)
 assert(tree_witness(t)==saved.owner and standard_saved.is_empty())
 report_out["rows"]=rows.duplicate(true);report_out["same_world_and_owner_exact_restored"]=true;report_out["all_other_tree_owners_exact"]=true
 report_out["physics_authority_same"]=true;report_out["native_mesh_vs_billboard_masks_may_differ"]=true
 return report_out
