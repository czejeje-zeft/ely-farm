extends "res://estate_a139_world_courtyard_qa.gd"
## Diagnostic-only in-game R5 vs R6 exterior micro-relief. Parent exact source/restore gates remain.
const R6Grid=preload("res://a139_r6_relief_grid.gd")
var r6_done:bool=false
var r6_node:Node3D
var r6_original_pose:Transform3D
var r6_prior_terrain:Node3D
var r6_prior_layers:int
var r6_saved:Dictionary={}
var r6_contact_rows:Array=[]
func r6_contact_disk(p:Vector2,radius:float,tag:String,disks:Array)->void:
 if radius<=0.:return
 if p.x+radius+.8<TILE.position.x or p.x-radius-.8>TILE.end.x or p.y+radius+.8<TILE.position.y or p.y-radius-.8>TILE.end.y:return
 disks.append({"center":p,"radius":radius});r6_contact_rows.append({"xz":[p.x,p.y],"radius_m":radius,"source":tag})
func r6_contacts()->Dictionary:
 var g:=R6Grid.new();var box:AABB=a57139.global_transform*a57139.get_aabb();var protected:=Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
 var disks:Array=[];var stream:Dictionary={};var lawn_count:int=0;var tree_count:int=0;var stone_count:int=0;var stream_rows:Array=[]
 if not stream_a54.previous or lawn_a54.sites.size()!=1677 or home.dynamic_trees.size()!=8:return {}
 # Complete eligible world lattice, not just currently visible instances. Same exact source patch predicate.
 for iz in range(floori((TILE.position.y-1.)/.5),ceili((TILE.end.y+1.)/.5)):
  for ix in range(floori((TILE.position.x-1.)/.5),ceili((TILE.end.x+1.)/.5)):
   var cell:=Vector2i(ix,iz);var p:Vector2=(Vector2(cell)+Vector2(.5,.5))*.5
   if stream_a54.previous.patch_allowed(p):stream[cell]=true;stream_rows.append([ix,iz])
 for q in lawn_a54.sites:
  var w:Vector3=lawn_a54.to_global(q.position);var p:=Vector2(w.x,w.z);lawn_count+=1
  # Full rotated square root footprint (.5m), including edge roots, but no redundant internal masks.
  if not g.closed(protected,p) or g.edge_inside(protected,p)<.75:r6_contact_disk(p,.355,"actual_A54_lawn_site_%d"%lawn_count,disks)
 for tree:TreeA26 in home.dynamic_trees:
  var root:=tree.global_position;var p:=Vector2(root.x,root.z);var radius:float=maxf(tree.root_radius,tree.trunk_collision_radius);var ground_vertices:int=0
  for n in tree.find_children("*","MeshInstance3D",true,false):
   var mi:=n as MeshInstance3D
   if not mi.mesh:continue
   for si in mi.mesh.get_surface_count():
    var a:Array=mi.mesh.surface_get_arrays(si)
    if a.size()!=Mesh.ARRAY_MAX or not a[Mesh.ARRAY_VERTEX] is PackedVector3Array:continue
    for v:Vector3 in a[Mesh.ARRAY_VERTEX]:
     var world:Vector3=mi.to_global(v)
     if world.y<=root.y+.30 and world.y>=root.y-.25:
      radius=maxf(radius,p.distance_to(Vector2(world.x,world.z)));ground_vertices+=1
  if ground_vertices==0 or radius<=0.:return {}
  tree_count+=1;r6_contact_disk(p,radius+.15,"actual_tree_root_vertex_envelope_"+str(tree.get_path()),disks)
 for site:Vector3 in home.stone_positions:
  var holder:Node3D
  for obj in home.garden.get_children():
   if obj is Node3D and obj.position.distance_to(site)<.01:holder=obj;break
  if not holder:return {}
  var w:Vector3=holder.global_position;var p:=Vector2(w.x,w.z);var radius:float=0.
  for obj in holder.find_children("*","MeshInstance3D",true,false):
   var m:=obj as MeshInstance3D
   if not m.mesh:continue
   var b:AABB=m.global_transform*m.get_aabb()
   for xx in [b.position.x,b.end.x]:
    for zz in [b.position.z,b.end.z]:radius=maxf(radius,p.distance_to(Vector2(xx,zz)))
  if radius<=0.:return {}
  stone_count+=1;r6_contact_disk(p,radius+.10,"actual_steppingstone_mesh_envelope_"+str(holder.get_path()),disks)
 # Additional low garden meshes (shrubs, planters, path edges) outside protected A57.
 # Dynamic trees and steps already have conservative dedicated root contact disks.
 for obj in home.garden.find_children("*","MeshInstance3D",true,false):
  var m:=obj as MeshInstance3D
  if not m.mesh or not m.is_visible_in_tree() or m==a57139 or str(m.name) in ["A59ActualMicro2cmMesh","A59ActualMedium6cmMesh"]:continue
  var tree_owner:bool=false
  for t:TreeA26 in home.dynamic_trees:
   if t.is_ancestor_of(m):tree_owner=true;break
  if tree_owner:continue
  var b:AABB=m.global_transform*m.get_aabb()
  if b.position.y>R6Grid.BASE+.15 or b.end.y<R6Grid.BASE-.1:continue
  var rr:=Rect2(b.position.x,b.position.z,b.size.x,b.size.z)
  if g.closed(protected,rr.position) and g.closed(protected,rr.end):continue
  # Preserve visible contact footprint; no guessed clipping of extra mesh ownership.
  var p:Vector2=rr.get_center();r6_contact_disk(p,rr.size.length()*.5+.08,"actual_low_garden_mesh_"+str(m.get_path()),disks)
 if stream_rows.is_empty() or lawn_count!=1677 or tree_count!=8 or stone_count!=home.stone_positions.size():return {}
 var receipt:Dictionary={"actual_source_stream_predicate":"stream_a54.previous.patch_allowed", "eligible_stream_cells":stream_rows,"eligible_stream_count":stream_rows.size(),"lawn_sites_exact":lawn_count,"dynamic_tree_root_count":tree_count,"stone_contact_count":stone_count,"contact_disks":r6_contact_rows,"source_stream_base_y_m":.045,"source_stream_existing_gap_not_claimed_fixed":true,"zero_vertex_padding_m":R6Grid.CELL_DIAGONAL,"zero_boundary_band_m":R6Grid.SPACING}
 if not write139("r6-contact-source.json",receipt):return {}
 return {"stream_cells":stream,"disks":disks,"receipt":receipt}
func r6_save_field(field:Node3D,stream:bool)->Dictionary:
 var batches:Dictionary={}
 for key in field.batches:
  var mm:MultiMesh=field.batches[key];batches[key]={"buffer":mm.buffer.duplicate(),"visible":mm.visible_instance_count}
 var stats:Dictionary={}
 for p in (["last","lastdir","drawn","triangle_count","timer"] if stream else ["last","last_dir","counts","triangles","selection_ms","timer"]):
  var v:Variant=field.get(p);stats[p]=v.duplicate() if v is Array else v
 return {"batches":batches,"stats":stats}
func r6_restore_field(field:Node3D,data:Dictionary)->bool:
 for key in data.batches:
  var mm:MultiMesh=field.batches[key];mm.buffer=data.batches[key].buffer;mm.visible_instance_count=data.batches[key].visible
 for key in data.stats:field.set(key,data.stats[key])
 return true
func r6_field_exact(field:Node3D,data:Dictionary)->bool:
 for key in data.batches:
  var mm:MultiMesh=field.batches[key]
  if mm.buffer!=data.batches[key].buffer or mm.visible_instance_count!=data.batches[key].visible:return false
 for key in data.stats:
  if field.get(key)!=data.stats[key]:return false
 return true
func r6_restore()->void:
 if is_instance_valid(r6_node):r6_node.queue_free()
 if is_instance_valid(r6_prior_terrain):r6_prior_terrain.render_layers=r6_prior_layers;r6_prior_terrain.show()
 if not r6_saved.is_empty():
  cam139.global_transform=r6_original_pose
  r6_restore_field(lawn_a54,r6_saved.lawn);r6_restore_field(stream_a54,r6_saved.stream)
 await get_tree().process_frame
 await get_tree().physics_frame
func r6_fail(reason:String)->bool:
 await r6_restore();return fail139("R6 "+reason)
func r6_clear(eye:Vector3,target:Vector3)->bool:
 var q:=PhysicsRayQueryParameters3D.create(eye,target);q.exclude=[player.get_rid()]
 return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func r6_choose(rows:Array)->Dictionary:
 var g:=R6Grid.new();var protected:=Rect2(-88,-107,31,31.5)
 for row in rows:
  var p:=Vector2(row.xz[0],row.xz[1]);var aim:=Vector3(p.x,.15,p.y)
  if g.dist_rect(protected,p)<.65 or g.edge_inside(TILE,p)<.65:continue
  for j in range(12):
   var angle:float=float(j)*TAU/12.;var d:=Vector3(cos(angle),0.,sin(angle));var eye2:=aim+Vector3.UP*1.5+d*sqrt(4.-2.25);var eye8:=aim+Vector3.UP*1.5+d*sqrt(64.-2.25)
   if not r6_clear(eye2,aim) or not r6_clear(eye8,aim):continue
   return {"target":aim,"eye2":eye2,"eye8":eye8,"relief_m":row.displacement_m}
 return {}
func r6_capture(tag:String)->Dictionary:
 if not await super.shot139(tag):return {}
 # Keep inherited R5 exact six-shot receipt intact. Extra raw PNGs separately proven.
 var row:Dictionary=shots139.pop_back();if not write139("shots.json",shots139):return {}
 return row
func shot139(tag:String)->bool:
 if not await super.shot139(tag):return false
 if tag!="alternate-probe-on" or scenario139!="daylight" or r6_done:return true
 if not get_tree().paused or tile139.is_visible_in_tree() or not is_instance_valid(alternate139):return fail139("R6 accepted parent candidate not active")
 var accepted_path:String=OS.get_environment("ELY_A139_R5_ACCEPTANCE")
 if accepted_path.is_empty() or not FileAccess.file_exists(accepted_path):return fail139("R6 exact reviewed R5 acceptance missing")
 var accept:Variant=JSON.parse_string(FileAccess.get_file_as_string(accepted_path));var binding:Variant=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("ELY_A139_WORLD_BINDING")))
 var source:Variant=JSON.parse_string(FileAccess.get_file_as_string(out139.path_join("world-source-receipt.json")))
 if not accept is Dictionary or not binding is Dictionary or not source is Dictionary:return fail139("R6 receipt parse")
 if accept.get("source_commit")!="dea5554de972cdc05bea5f297d20c6febb5949ff" or accept.get("source_receipt_sha256")!=FileAccess.get_sha256(out139.path_join("world-source-receipt.json")) or accept.get("height_sha256")!=binding.outputs.get("a139-world-pilot/height.rf") or accept.get("control_sha256")!=binding.outputs.get("a139-world-pilot/control.rf") or not accept.get("sw_day_seam_reviewed",false):return fail139("R6 exact accepted R5 source/geometry receipt mismatch")
 r6_prior_terrain=alternate139.get("terrain") as Node3D;if not is_instance_valid(r6_prior_terrain):return fail139("R6 exact Terrain3D owner missing")
 r6_prior_layers=r6_prior_terrain.render_layers;r6_original_pose=cam139.global_transform
 r6_saved={"lawn":r6_save_field(lawn_a54,false),"stream":r6_save_field(stream_a54,true)}
 var fixed:=snapshot139();var fixed_lod:=vehicle_lod_receipt139();var rays:=ray139([Vector2(-81.3,-72.),Vector2(-62.5,-63.),Vector2(-64.,-62.),Vector2(-74.7,-77.6),Vector2(-90.,-100.)]);var pp:Transform3D=probe139.global_transform;var mask:int=probe139.reflection_mask;var update:int=probe139.update_mode
 checkpoint139("r6-contact-source-start")
 var contacts:=r6_contacts();if contacts.is_empty():return await r6_fail("actual root/stone/stream contact source missing")
 checkpoint139("r6-contact-source-done")
 var script:Script=load("res://a139_r6_relief_adapter.gd") as Script
 if not script or not script.can_instantiate():return await r6_fail("native R6 relief adapter unavailable")
 r6_node=script.new();r6_node.process_mode=Node.PROCESS_MODE_ALWAYS;add_child(r6_node)
 checkpoint139("r6-grid-start")
 var candidate:Dictionary=await r6_node.call("install",cam139,r6_prior_terrain,source,binding,contacts)
 if not candidate.ok:
  write139("r6-rejected-grid.json",candidate);return await r6_fail("strict R6 native relief grid rejected")
 checkpoint139("r6-grid-done")
 var generated:Dictionary=r6_node.get("grid")
 for row in [["height",".rf"],["control",".rf"],["color",".rgba"]]:
  var dest:String=out139.path_join("r6-"+row[0]+row[1]);var file:=FileAccess.open(dest,FileAccess.WRITE)
  if not file:return await r6_fail("derived grid evidence write")
  file.store_buffer(generated[row[0]]);file.close()
  if FileAccess.get_sha256(dest)!=candidate[row[0]+"_sha256"]:return await r6_fail("derived grid evidence hash")
 var rt:Node3D=r6_node.get("terrain") as Node3D;if not is_instance_valid(rt):return await r6_fail("missing R6 alternate owner")
 var pick:=r6_choose(candidate.candidate_ground_targets);if pick.is_empty():return await r6_fail("no unobstructed real 2m/8m view of nonzero relief")
 var captures:Array=[];var positions:Array[Vector2]=[Vector2(pick.target.x,pick.target.z),Vector2(pick.eye2.x,pick.eye2.z),Vector2(pick.eye8.x,pick.eye8.z)]
 var contact_rays:=ray139(positions)
 # Compare at original wide and two real, matched cameras. Refresh source LOD buffers
 # once per camera, preserve every slot and restore before inherited state gates.
 for dist in [0,2,8]:
  if dist==0:cam139.global_transform=r6_original_pose
  else:
   cam139.global_position=pick.eye2 if dist==2 else pick.eye8;cam139.look_at(pick.target,Vector3.UP)
   lawn_a54.refresh(true);stream_a54.refresh(true)
  var pose:Transform3D=cam139.global_transform
  for active in [false,true]:
   if active:
    r6_prior_terrain.hide();r6_prior_terrain.render_layers=1<<31;rt.show();rt.render_layers=r6_prior_layers
   else:
    rt.hide();rt.render_layers=1<<31;r6_prior_terrain.show();r6_prior_terrain.render_layers=r6_prior_layers
   await get_tree().physics_frame
   if r6_prior_terrain.is_visible_in_tree()==active or rt.is_visible_in_tree()!=active or (cam139.cull_mask&(1<<31))!=0:return await r6_fail("terrain render isolation")
   if snapshot139()!=fixed or vehicle_lod_receipt139()!=fixed_lod or ray139(positions)!=contact_rays or probe139.global_transform!=pp or probe139.reflection_mask!=mask or probe139.update_mode!=update or cam139.global_transform!=pose:return await r6_fail("source protected state drift before actual crop")
   var shot:=await r6_capture("r6-%dm-%s"%[dist,"relief" if active else "r5-flat"])
   if shot.is_empty():return await r6_fail("native relief capture missing")
   if snapshot139()!=fixed or ray139(positions)!=contact_rays or cam139.global_transform!=pose:return await r6_fail("source protected state drift after actual crop")
   captures.append({"distance_m":dist,"relief":active,"shot":shot,"native_target_y":rt.data.get_height(Vector3(pick.target.x,0.,pick.target.z)) if active else r6_prior_terrain.data.get_height(Vector3(pick.target.x,0.,pick.target.z))})
 await r6_restore()
 if snapshot139()!=fixed or vehicle_lod_receipt139()!=fixed_lod or ray139([Vector2(-81.3,-72.),Vector2(-62.5,-63.),Vector2(-64.,-62.),Vector2(-74.7,-77.6),Vector2(-90.,-100.)])!=rays or ray139(positions)!=contact_rays or cam139.global_transform!=r6_original_pose or probe139.global_transform!=pp or probe139.reflection_mask!=mask or probe139.update_mode!=update or not r6_prior_terrain.is_visible_in_tree() or r6_prior_terrain.render_layers!=r6_prior_layers or is_instance_valid(r6_node) or not r6_field_exact(lawn_a54,r6_saved.lawn) or not r6_field_exact(stream_a54,r6_saved.stream):return fail139("R6 exact parent state restoration failed")
 if not write139("r6-proof.json",{"actual_world":true,"source_commit":accept.source_commit,"source_receipt_sha256":accept.source_receipt_sha256,"candidate":candidate,"contact_receipt_sha256":FileAccess.get_sha256(out139.path_join("r6-contact-source.json")),"target":str(pick.target),"target_relief_m":pick.relief_m,"same_camera_pair_rasters":true,"captures":captures,"source_geometry_and_collision_restored":true,"a55_and_a57_preserved":true,"source_grass_buffers_restored":true,"visual_acceptance":false,"night_not_tested_by_r6":true}):return false
 print("A139_R6_ACTUAL_DAYLIGHT_RELIEF_REVIEW_REQUIRED")
 r6_done=true;return true
