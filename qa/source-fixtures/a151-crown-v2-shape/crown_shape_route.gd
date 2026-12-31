extends "res://vegetation_gl_route.gd"
# One existing #6 near child mesh only. Source material resources, root, collider,
# original shadow proxy, mid/far, lights, sky, terrain, grass and A55 unchanged.
const ECO="res://assets/generated/tree-a26/island_tree_02-eco.glb"
const SHAPE="res://assets/generated/tree-a26/island_tree_02-crown-v2-qa.glb"
const ECO_SHA="9ae8a98e4093ba713706951bbb5648cc4631b6c110af5f752ca8e356238cd558"
const SHAPE_SHA="0a722a8f980dbf4e603b7c52b7de6416ebfbc11e80aa39c8ef1112303e9e038a"
const SOURCE_TRI={"trunk":21999,"leaf":51226,"branch":35295}
const SHAPE_TRI={"trunk":21999,"leaf":68756,"branch":48198}
const ALBEDO={"a26-shared-2ca2706adc5bde6bc46f-material.jpg":"trunk","a26-shared-9b80d530ea9c61a6c946-alpha.png":"leaf","a26-shared-52cb2c660983836249e3-material.jpg":"branch"}
var marker:Node
var exact_tree:Node3D
var exact_child:MeshInstance3D
var old_mesh:Mesh
var shape_mesh:Mesh
var old_overrides:Array[Material]=[]
var exact_mats:Dictionary={}
func category(m:StandardMaterial3D)->String:
 assert(m and m.albedo_texture)
 var tex:String=m.albedo_texture.resource_path.get_file()
 assert(ALBEDO.has(tex),"Unrecognized exact source albedo: "+tex)
 return ALBEDO[tex]
func counts(m:Mesh)->Dictionary:
 var out:Dictionary={}
 for i in range(m.get_surface_count()):
  var c:=category(m.surface_get_material(i) as StandardMaterial3D)
  out[c]=int(out.get(c,0))+m.surface_get_array_index_len(i)/3
 return out
func owner_child(n:Node3D)->MeshInstance3D:
 var a:=n.find_children("*","MeshInstance3D",true,false)
 assert(a.size()==1,"Exact source one MeshInstance3D")
 return a[0] as MeshInstance3D
func collider6()->Dictionary:
 var cs:=exact_tree.find_children("*","CollisionShape3D",true,false)
 assert(cs.size()==1)
 var c:=cs[0] as CollisionShape3D;var p:=c.get_parent() as StaticBody3D;var shape:=c.shape as CylinderShape3D
 assert(p and shape and absf(shape.height-2.2)<.0001 and absf(shape.radius-exact_tree.trunk_collision_radius)<.0001 and not c.disabled)
 return {"body_id":str(p.get_instance_id()),"node_id":str(c.get_instance_id()),"shape_id":str(shape.get_instance_id()),"path":str(c.get_path()),"transform":str(c.global_transform),"layer":p.collision_layer,"mask":p.collision_mask,"height":shape.height,"radius":shape.radius,"disabled":c.disabled}
func fixed_child(n:GeometryInstance3D)->Dictionary:
 return {"id":str(n.get_instance_id()),"path":str(n.get_path()),"transform":str(n.global_transform),"local":str(n.transform),"cast_shadow":n.cast_shadow,"layers":n.layers,"visible":n.is_visible_in_tree(),"visibility_range":[n.visibility_range_begin,n.visibility_range_end],"global_override":val(n.material_override)}
func all_trees(w:Node,omit_only_exact_mesh:bool=false)->Array:
 var out:Array=[]
 for t in w.home.dynamic_trees:
  var d:Dictionary={"id":str(t.get_instance_id()),"path":str(t.get_path()),"species":t.species,"height":t.height,"high":t.high,"transform":str(t.global_transform),"state":t.state,"shadow_active":t.shadow_active,"transitions":t.transitions,"triangle_metadata":t.tri_counts.duplicate(true),"models":[]}
  for model in [t.near_model,t.mid_model,t.far_model,t.shade_model]:
   assert(is_instance_valid(model))
   var model_row:Dictionary={"id":str(model.get_instance_id()),"transform":str(model.global_transform),"visible":model.is_visible_in_tree(),"source":model.scene_file_path,"mesh_nodes":[]}
   for n in model.find_children("*","GeometryInstance3D",true,false):
    var mi:=n as GeometryInstance3D;var mesh:Mesh=marker.mesh_for(mi)
    if mesh==null:continue
    var row:=fixed_child(mi)
    if not (omit_only_exact_mesh and mi==exact_child):
     row["mesh_id"]=str(mesh.get_instance_id());row["surfaces"]=[]
     for i in range(mesh.get_surface_count()):
      var material:Material=marker.active_mat(mi,i)
      row.surfaces.append({"triangles":mesh.surface_get_array_index_len(i)/3,"material":val(material),"override":val(mi.get_surface_override_material(i)) if mi is MeshInstance3D else null})
    model_row.mesh_nodes.append(row)
   d.models.append(model_row)
  out.append(d)
 return out
func material_receipt()->Array:
 var rows0:Array=[]
 for i in range(exact_child.mesh.get_surface_count()):
  var m:=exact_child.get_active_material(i) as StandardMaterial3D
  var c:=category(m)
  assert(m==exact_mats[c],"Different physical material resource on #6")
  rows0.append({"surface":i,"category":c,"triangles":exact_child.mesh.surface_get_array_index_len(i)/3,"material":marker.material_witness(m)})
 return rows0
func source_static(w:Node)->Dictionary:
 var grass_full:Dictionary=w.grass_a150.fixed_receipt();var gs:Dictionary={}
 for k in ["sites_sha256","mask_sha256","height_grid_sha256"]:gs[k]=grass_full[k]
 var facade:Dictionary=w.home.house.facade_a55_proof();var terrain:Dictionary=w.terrain_a151.geometry_receipt()
 assert(facade==original_world_protected.facade and gs==original_world_protected.grass_source_static and terrain==original_world_protected.source_terrain_geometry)
 var collision:=collision_receipt(w);assert(collision==fixed_collision)
 return {"collision":collision,"collider6":collider6(),"facade":facade,"terrain":terrain,"grass":gs,"lights":w.lights_a55.entries.size(),"fixtures":w.lights_a55.fixture_count}
func bind_exact(w:Node)->void:
 assert(w.home.dynamic_trees.size()>6)
 exact_tree=w.home.dynamic_trees[6] as Node3D
 assert(exact_tree.species=="island_tree_02" and not exact_tree.high and absf(exact_tree.height-5.5)<.0001 and exact_tree.state==0)
 assert(exact_tree.global_position.distance_to(Vector3(-78.,-.07,-75.))<.0001 and absf(angle_difference(exact_tree.rotation.y,11.34))<.0001)
 assert(exact_tree.near_model.scene_file_path==ECO and exact_tree.near_model.is_visible_in_tree() and not exact_tree.mid_model.is_visible_in_tree() and not exact_tree.far_model.is_visible_in_tree())
 exact_child=owner_child(exact_tree.near_model)
 assert(exact_child.global_position.distance_to(Vector3(-78.00194,-.042513,-74.96168))<.0001 and exact_child.material_override==null and exact_child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 old_mesh=exact_child.mesh;assert(old_mesh.get_surface_count()==3 and counts(old_mesh)==SOURCE_TRI)
 old_overrides.clear();exact_mats.clear()
 for i in range(old_mesh.get_surface_count()):
  var m:=exact_child.get_active_material(i) as StandardMaterial3D;var c:=category(m)
  assert(c==["trunk","leaf","branch"][i]);old_overrides.append(exact_child.get_surface_override_material(i));exact_mats[c]=m
  if c=="leaf":assert(m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and absf(m.alpha_scissor_threshold-.34)<.0001 and m.backlight_enabled)
 assert(FileAccess.get_sha256(ECO)==ECO_SHA and FileAccess.get_sha256(SHAPE)==SHAPE_SHA)
 var pack:=load(SHAPE) as PackedScene;assert(pack)
 var source_instance:=pack.instantiate() as Node3D;assert(source_instance)
 var n:=owner_child(source_instance);assert(n.transform==exact_child.transform,"Imported child axes/offset mismatch")
 shape_mesh=n.mesh;assert(shape_mesh.get_surface_count()==5 and counts(shape_mesh)==SHAPE_TRI)
 var src_aabb:=old_mesh.get_aabb();var new_aabb:=shape_mesh.get_aabb()
 assert(src_aabb.grow(.0001).encloses(new_aabb) and absf(src_aabb.position.y-new_aabb.position.y)<.0001)
 source_instance.free()
 report["exact_asset"]={"eco_sha":ECO_SHA,"shape_sha":SHAPE_SHA,"root":str(exact_tree.global_transform),"child":fixed_child(exact_child),"source_bounds":str(src_aabb),"shape_bounds":str(new_aabb),"source_triangles":SOURCE_TRI,"shape_triangles":SHAPE_TRI,"source_materials":material_receipt(),"shadow_proxy_unchanged":true,"no_mid_far_rollout":true,"runtime_source_light_uncorrected":true}
func apply_shape()->void:
 assert(exact_child.mesh==old_mesh and exact_tree.state==0)
 exact_child.mesh=shape_mesh
 for i in range(shape_mesh.get_surface_count()):
  var c:=category(shape_mesh.surface_get_material(i) as StandardMaterial3D)
  exact_child.set_surface_override_material(i,exact_mats[c])
  assert(exact_child.get_active_material(i)==exact_mats[c])
 assert(counts(exact_child.mesh)==SHAPE_TRI)
func restore_shape()->void:
 assert(exact_child.mesh==shape_mesh)
 exact_child.mesh=old_mesh
 for i in range(old_mesh.get_surface_count()):
  exact_child.set_surface_override_material(i,old_overrides[i]);assert(exact_child.get_surface_override_material(i)==old_overrides[i])
 assert(exact_child.mesh==old_mesh and counts(exact_child.mesh)==SOURCE_TRI)
func capture_shape(w:Node,tag:String,entry:Dictionary,key:String)->Dictionary:
 var row:=await capture(w,path_out,tag);baseline_gate(row)
 assert(row.png_sha256==FileAccess.get_sha256(path_out.path_join(tag+".png")))
 entry[key]=row;report["last_shape_checkpoint"]=tag;flush_report()
 return row
func marker_shot(w:Node,tag:String,entry:Dictionary,key:String)->void:
 var before:=material_receipt()
 marker.targets.clear();marker.target_keys.clear()
 for i in range(exact_child.mesh.get_surface_count()):
  var m:=exact_child.get_active_material(i) as StandardMaterial3D
  marker.target(exact_child,i,"island6_"+category(m))
 var guard:Dictionary=marker.owner_projection()
 for e in marker.targets:marker.swap(e,marker.standard_debug(e.material,e.category,true))
 var palette:Node3D=marker.marker_palette(w);assert(palette)
 await capture_shape(w,tag,entry,key)
 var palette_sites:Array=[];var cam:=get_viewport().get_camera_3d()
 for e in marker.marker_world:
  var q:Dictionary=marker.project_to_raster(cam,e.world,Vector2i(1280,700));q["category"]=e.category;palette_sites.append(q)
 palette.free();marker.marker_world.clear();marker.restore()
 assert(marker.standard_saved.is_empty() and material_receipt()==before)
 entry[key+"_palette"]=palette_sites;entry[key+"_guard"]=guard;flush_report()
func stage(w:Node,kind:String,stamp:int,index:int,cloud:float)->void:
 historical(w,stamp,index,cloud);await pose6(w)
 bind_exact(w)
 var entry:Dictionary={"stage":kind,"actual_historical_sample":w.simulation_climate.sample(),"same_source_material_resources":true,"shape_only_not_light_correction":true,"status":"started"}
 report.shape_stages[kind]=entry
 var base_phys:=physical(w);var static0:=source_static(w);var full0:=all_trees(w);var outside0:=all_trees(w,true)
 entry["same_owner_before"]=fixed_child(exact_child);entry["other_tree_owner_sha256"]=JSON.stringify(outside0).sha256_text();entry["source_static_before"]=static0
 entry["original_materials"]=material_receipt()
 await capture_shape(w,kind+"-A",entry,"A");await capture_shape(w,kind+"-A2",entry,"A2")
 assert(physical(w)==base_phys and all_trees(w)==full0)
 await marker_shot(w,kind+"-A-owner",entry,"A_owner")
 assert(physical(w)==base_phys and all_trees(w)==full0)
 apply_shape();entry["candidate_materials"]=material_receipt()
 assert(fixed_child(exact_child)==entry.same_owner_before and all_trees(w,true)==outside0 and source_static(w)==static0 and physical(w)==base_phys)
 await capture_shape(w,kind+"-B",entry,"B");await capture_shape(w,kind+"-B2",entry,"B2")
 await marker_shot(w,kind+"-B-owner",entry,"B_owner")
 assert(all_trees(w,true)==outside0 and source_static(w)==static0 and physical(w)==base_phys)
 restore_shape();assert(all_trees(w)==full0 and physical(w)==base_phys and source_static(w)==static0 and material_receipt()==entry.original_materials)
 await capture_shape(w,kind+"-restored",entry,"restored")
 await marker_shot(w,kind+"-restored-owner",entry,"restored_owner")
 assert(all_trees(w)==full0 and physical(w)==base_phys and source_static(w)==static0 and material_receipt()==entry.original_materials)
 entry["restored_exact_owner_materials_mesh_and_protected_state"]=true;entry["status"]="complete_shape_diagnostic_only";flush_report()
func live_checkpoint(w:Node)->Dictionary:
 var clock:Dictionary=w.simulation_climate.clock.state();var runtime:Dictionary=w.shared_runtime.state();var tools:Dictionary=w.shared_runtime.tool_inventory_state()
 assert(not w.lookdev_mode and w.simulation_climate.running and not w.simulation_climate.clock.paused and runtime.version==5 and tools.version==2)
 assert(w.shared_runtime.director.last_game_ms==clock.elapsed_game_ms)
 return {"clock":clock.duplicate(true),"runtime":runtime.duplicate(true),"tools":tools.duplicate(true),"climate_state":w.simulation_climate.state().duplicate(true),"sample":w.simulation_climate.sample().duplicate(true),"receipt":w.simulation_climate.last_receipt.duplicate(true),"moisture":w.moisture.state().duplicate(true),"lookdev":w.lookdev_mode,"running":w.simulation_climate.running,"process":w.is_processing(),"physics":w.is_physics_processing(),"director_mode":w.climate_director.process_mode,"lights_mode":w.lights_a55.process_mode,"pov":w.player.third_person,"control":w.player.control_enabled,"player":w.player.global_transform,"velocity":w.player.velocity,"yaw":w.player.yaw,"pitch":w.player.pitch,"first_camera":w.player.first_camera.transform,"third_camera":w.player.third_camera.transform,"window_mode":get_window().mode,"window_size":get_window().size,"scale":get_viewport().scaling_3d_scale,"msaa":get_viewport().msaa_3d}
func restore_unstaged_live(w:Node,saved:Dictionary)->void:
 # Never adjust the director to the staged historical clock; only restore
 # the actual captured live S0 clock and observe the real receipt chain.
 assert(w.lookdev_mode and not w.simulation_climate.running and w.shared_runtime.director.last_game_ms==saved.clock.elapsed_game_ms)
 assert(w.shared_runtime.state().is_empty(),"Expected staged historical/S4 separation")
 assert(w.moisture.state()==saved.moisture and w.simulation_climate.last_receipt==saved.receipt)
 assert(w.simulation_climate.clock.restore(saved.clock));w.simulation_climate._sync()
 assert(w.simulation_climate.clock.state()==saved.clock and w.simulation_climate.state()==saved.climate_state and w.simulation_climate.sample()==saved.sample)
 assert(w.shared_runtime.state()==saved.runtime and w.shared_runtime.tool_inventory_state()==saved.tools and w.shared_runtime.director.last_game_ms==w.simulation_climate.clock.game_ms)
 report["unstaged_exact_clock_and_runtime_before_resume"]={"clock":saved.clock,"director_game_ms":w.shared_runtime.director.last_game_ms,"runtime_version":w.shared_runtime.state().version,"runtime_sha256":JSON.stringify(w.shared_runtime.state()).sha256_text(),"climate_receipt_unchanged":true,"goods_and_tools_exact":true,"director_unmodified":true};flush_report()
 w.player.global_transform=saved.player;w.player.velocity=saved.velocity;w.player.yaw=saved.yaw;w.player.pitch=saved.pitch
 w.player.set_pov(saved.pov);w.player.first_camera.transform=saved.first_camera;w.player.third_camera.transform=saved.third_camera
 get_window().mode=saved.window_mode;get_window().size=saved.window_size;get_viewport().scaling_3d_scale=saved.scale;get_viewport().msaa_3d=saved.msaa
 w.climate_director.apply_sample();w.geometry.update_weather_appearance(w.simulation_climate.sample());w.apply_a55_sample(w.simulation_climate.sample())
 # Re-evaluate live camera streaming from its original position, not a visual stage.
 w.lawn_a54.refresh(true);w.stream_a54.refresh(true);w.micro60.refresh(true);w.gm66.refresh(true);w.gravel66.refresh(true);w.trees86.refresh(true)
 assert(w.shared_runtime.state()==saved.runtime and w.moisture.state()==saved.moisture)
 w.player.set_control(saved.control);w.lookdev_mode=saved.lookdev;w.climate_director.process_mode=saved.director_mode;w.lights_a55.process_mode=saved.lights_mode
 w.simulation_climate.running=saved.running;w.set_process(saved.process);w.set_physics_process(saved.physics)
 var prior_ms:int=w.simulation_climate.clock.game_ms
 await frames(8)
 assert(w.simulation_fault.is_empty() and not w.lookdev_mode and w.simulation_climate.running and w.simulation_climate.clock.game_ms>prior_ms,"Actual unstaged clock did not advance")
 assert(w.shared_runtime.director.last_game_ms==w.simulation_climate.clock.game_ms and w.shared_runtime.state().version==5 and w.shared_runtime.tool_inventory_state().version==2)
 var receipt:Dictionary=w.simulation_climate.last_receipt
 assert(int(receipt.from_ms)>=prior_ms and int(receipt.to_ms)==w.simulation_climate.clock.game_ms and not FileAccess.file_exists(SAVE))
 report["actual_unstaged_live_clock_receipt"]={"restored_ms":prior_ms,"advanced_ms":w.simulation_climate.clock.game_ms,"director_game_ms":w.shared_runtime.director.last_game_ms,"last_actual_receipt":receipt,"runtime_version":w.shared_runtime.state().version,"simulation_fault":w.simulation_fault,"no_save":true};flush_report()
func run()->void:
 assert(DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="gl_compatibility")
 assert(ProjectSettings.get_setting("application/run/main_scene")==MENU and not FileAccess.file_exists(SAVE))
 path_out=OS.get_environment("ELY_A151_OUT");assert(not path_out.is_empty());DirAccess.make_dir_recursive_absolute(path_out)
 report["actual_backend"]="gl_compatibility";report["normal_new"]=false;report["save_continue_not_retested"]=true;report["no_rain_replay"]=true;report["shape_only_not_final_photoreal"]=true;report["shape_stages"]={}
 var menu:=await wait_scene(MENU);assert(menu and menu.continue_game.disabled);await click(menu.new_game);var w:=await wait_scene(WORLD);assert(w)
 await frames(4);grass_gate(w,true);var first:Dictionary=w.simulation_climate.clock.state();await frames(4);assert(w.simulation_climate.clock.state().elapsed_game_ms>first.elapsed_game_ms)
 original_world_protected=canonical_protected(w);fixed_collision=original_world_protected.collision
 var saved:=live_checkpoint(w)
 report["normal_new"]=true;report["initial_protected"]=original_world_protected;report["previsual_actual_live_clock"]=saved.clock;report["previsual_runtime_sha256"]=JSON.stringify(saved.runtime).sha256_text();flush_report()
 w.lookdev_mode=true;w.simulation_climate.running=false;w.set_process(false);w.set_physics_process(false);w.climate_director.process_mode=Node.PROCESS_MODE_DISABLED;w.lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 w.player.set_pov(false);w.player.set_control(false);get_window().mode=Window.MODE_WINDOWED;get_window().size=Vector2i(1280,700);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 marker=ADDON.new();add_child(marker)
 await stage(w,"clear",1811244600,29771,13.5)
 await stage(w,"overcast",1809183600,29199,94.)
 await restore_unstaged_live(w,saved)
 # Full original R2 canonical guard after the actual live clock and receipts resume.
 var final_protected:=canonical_protected(w);assert(final_protected==original_world_protected and not FileAccess.file_exists(SAVE))
 report["final_protected"]=final_protected;report["exact_protected_state_restored"]=true;report["actual_unstaged_live_restore_verified"]=true;flush_report()
 marker.queue_free();print("A151_CROWN_V2_SHAPE_ACTUAL_DIAGNOSTIC_COMPLETE");get_tree().quit(0)
