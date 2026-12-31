extends "res://vegetation_light_qa.gd"
# Isolated native clear same-owner lit/unlit experiment. Only visibility or
# diagnostic material overrides of the identified actual source owner change.
# This does not force production LOD, replace geometry, reparent, move source,
# change shadows/colliders, or claim normal/photoreal acceptance.
const ADAPTER=preload("res://vegetation_light_qa.gd")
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
 for i in [1,3]:assert(own.parts[i]==saved.owner.parts[i],"Mid or shadow-only source must remain byte-exact")
 # Only the genuine Eco/far visibility and temporary diagnostic material
 # may differ. Their transform and mesh identities must remain exact.
 for i in [0,2]:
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
func run_probe(w:Node,out:String,owner:Node3D,bound:Dictionary,authority:RefCounted,cap:Callable,physical:Callable,lit_card:Dictionary)->Dictionary:
 capture_callback=cap;state_callback=physical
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
 assert(lit_card.id=="clear-B-source" and lit_card.png_sha256==FileAccess.get_sha256(out.path_join(lit_card.id+".png")))
 var cam:=get_viewport().get_camera_3d()
 assert(cam.global_position.distance_to(Vector3(-69.44052,1.616868,-77.75))<.0001 and absf(cam.fov-72.)<.0001)
 var saved:Dictionary={"owner":tree_witness(t),"others":others(w,t),"physical":physical.call(),"authority":authority.receipt(),"colliders":collider_witness(w)}
 # All source meshes are existing children of target owner, no new geometry.
 var slots:Array=[]
 for n in t.near_model.find_children("*","MeshInstance3D",true,false):
  for i in range(n.mesh.get_surface_count()):
   var sm:=active_mat(n,i) as StandardMaterial3D
   assert(sm and sm.has_meta("world_light_policy") and n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
   var p:Dictionary=sm.get_meta("world_light_policy")
   assert(p.mode==mr.mode and p.world_snapshot==mr.world_snapshot and p.source.source_asset==mr.source and not sm.emission_enabled)
   var name:String=p.role;assert(name in ["bark","leaf","branch"])
   var j:int=["bark","leaf","branch"].find(name)
   assert(absf(float(p.source_f0)-float(mr.source_f0[j]))<.000001 and absf(float(p.effective_f0)-float(mr.effective_f0[j]))<.000001)
   slots.append({"node":n,"surface":i,"category":"island_near_"+("trunk" if name=="bark" else name)})
 assert(slots.size()==3 and card.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 var report_out:Dictionary={"scope":"single actual hidden Eco source vs natural view1 card, same root/pose/world; no truth-normal/visual/production acceptance","owner":saved.owner,"snapshot":saved.authority,"card_lit_row":lit_card,"source_angle_rad":m.get_shader_parameter("source_angle"),"actual_camera":str(cam.global_transform),"normal_oracle_verified":false,"world_normal_and_NdotL_deferred_unverified":true,"source_mesh_and_card_cast_shadow_off_unchanged":true,"shadow_proxy_unchanged":true,"cpu_normal_oracle_scope":"separate source decode; native filtered sampled normal unverified"}
 target(card,0,"island_far_other")
 report_out.card_mask=await local_marker(w,out,"clear-same-owner-card-mask")
 proof(w,t,authority,saved);report_out.card_unlit=await unlit(w,out,"clear-same-owner-card-unlit");proof(w,t,authority,saved)
 # Visibility only in QA while actual LOD state2 remains unchanged. No call
 # to update_distance, no forcing runtime LOD system, no altered shadow proxy.
 targets.clear();target_keys.clear()
 t.far_model.hide();t.near_model.show();assert(not card.is_visible_in_tree() and t.near_model.is_visible_in_tree() and t.state==2)
 for e in slots:target(e.node,e.surface,e.category)
 proof(w,t,authority,saved);await render_shot(w,out,"clear-same-owner-eco-lit");proof(w,t,authority,saved)
 report_out.eco_mask=await local_marker(w,out,"clear-same-owner-eco-mask")
 proof(w,t,authority,saved);report_out.eco_unlit=await unlit(w,out,"clear-same-owner-eco-unlit");proof(w,t,authority,saved)
 targets.clear();target_keys.clear();t.near_model.hide();t.far_model.show()
 assert(tree_witness(t)==saved.owner,"Same-owner source/card/proxy state not exactly restored")
 proof(w,t,authority,saved);await render_shot(w,out,"clear-same-owner-card-restored");proof(w,t,authority,saved)
 assert(tree_witness(t)==saved.owner and standard_saved.is_empty())
 report_out["rows"]=rows.duplicate(true);report_out["same_world_and_owner_exact_restored"]=true;report_out["all_other_tree_owners_exact"]=true
 report_out["physics_authority_same"]=true;report_out["native_mesh_vs_billboard_masks_may_differ"]=true
 return report_out
