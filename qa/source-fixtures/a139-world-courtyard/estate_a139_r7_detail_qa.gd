extends "res://estate_a139_world_courtyard_qa.gd"
## R7 diagnostic only. Actual source-owner marker gate; no production edits.
const R7Mesh=preload("res://a139_r7_near_detail_mesh.gd")
const Overlay=preload("res://a139_r7_detail_overlay.gd")
class ContactMath:
 func closed(r:Rect2,p:Vector2)->bool:return p.x>=r.position.x and p.x<=r.end.x and p.y>=r.position.y and p.y<=r.end.y
 func edge_inside(r:Rect2,p:Vector2)->float:return minf(minf(p.x-r.position.x,r.end.x-p.x),minf(p.y-r.position.y,r.end.y-p.y))
var r7_contact_rows:Array=[]
var r7_original_local:Transform3D
var r7_original_world:Transform3D
var r7_original_parent:Transform3D
var r7_prior_terrain:Node3D
var r7_prior_layers:int
var r7_saved:Dictionary={}
var r7_overlay:Node3D
var r7_done:bool=false
func r7_contact_disk(p:Vector2,radius:float,tag:String,disks:Array)->void:
 if radius<=0.:return
 if p.x+radius+.8<TILE.position.x or p.x-radius-.8>TILE.end.x or p.y+radius+.8<TILE.position.y or p.y-radius-.8>TILE.end.y:return
 disks.append({"center":p,"radius":radius});r7_contact_rows.append({"xz":[p.x,p.y],"radius_m":radius,"source":tag})
func r7_contacts()->Dictionary:
 var g:=ContactMath.new();var box:AABB=a57139.global_transform*a57139.get_aabb();var protected:=Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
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
  if not g.closed(protected,p) or g.edge_inside(protected,p)<.75:r7_contact_disk(p,.355,"actual_A54_lawn_site_%d"%lawn_count,disks)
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
  tree_count+=1;r7_contact_disk(p,radius+.15,"actual_tree_root_vertex_envelope_"+str(tree.get_path()),disks)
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
  stone_count+=1;r7_contact_disk(p,radius+.10,"actual_steppingstone_mesh_envelope_"+str(holder.get_path()),disks)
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
  if b.position.y>.04+.15 or b.end.y<.04-.1:continue
  var rr:=Rect2(b.position.x,b.position.z,b.size.x,b.size.z)
  if g.closed(protected,rr.position) and g.closed(protected,rr.end):continue
  # Preserve visible contact footprint; no guessed clipping of extra mesh ownership.
  var p:Vector2=rr.get_center();r7_contact_disk(p,rr.size.length()*.5+.08,"actual_low_garden_mesh_"+str(m.get_path()),disks)
 if stream_rows.is_empty() or lawn_count!=1677 or tree_count!=8 or stone_count!=home.stone_positions.size():return {}
 var receipt:Dictionary={"actual_source_stream_predicate":"stream_a54.previous.patch_allowed", "eligible_stream_cells":stream_rows,"eligible_stream_count":stream_rows.size(),"lawn_sites_exact":lawn_count,"dynamic_tree_root_count":tree_count,"stone_contact_count":stone_count,"contact_disks":r7_contact_rows,"source_stream_base_y_m":.045,"source_stream_existing_gap_not_claimed_fixed":true,"zero_vertex_padding_m":.353553390593274,"zero_boundary_band_m":.25}
 if not write139("r7-contact-source.json",receipt):return {}
 return {"stream_cells":stream,"disks":disks,"receipt":receipt}
func r7_save_field(field:Node3D,stream:bool)->Dictionary:
 var batches:Dictionary={}
 for key in field.batches:
  var mm:MultiMesh=field.batches[key];batches[key]={"buffer":mm.buffer.duplicate(),"visible":mm.visible_instance_count}
 var stats:Dictionary={}
 for p in (["last","lastdir","drawn","triangle_count","timer"] if stream else ["last","last_dir","counts","triangles","selection_ms","timer"]):
  var v:Variant=field.get(p);stats[p]=v.duplicate() if v is Array else v
 return {"batches":batches,"stats":stats}
func r7_restore_field(field:Node3D,data:Dictionary)->bool:
 for key in data.batches:
  var mm:MultiMesh=field.batches[key];mm.buffer=data.batches[key].buffer;mm.visible_instance_count=data.batches[key].visible
 for key in data.stats:field.set(key,data.stats[key])
 return true
func r7_field_exact(field:Node3D,data:Dictionary)->bool:
 for key in data.batches:
  var mm:MultiMesh=field.batches[key]
  if mm.buffer.to_byte_array()!=data.batches[key].buffer.to_byte_array() or mm.visible_instance_count!=data.batches[key].visible:return false
 for key in data.stats:
  if field.get(key)!=data.stats[key]:return false
 return true
func r7_capture(tag:String)->Dictionary:
 if not await super.shot139(tag):return {}
 var row:Dictionary=shots139.pop_back();if not write139("shots.json",shots139):return {}
 return row
func r7_restore()->void:
 if is_instance_valid(r7_overlay):r7_overlay.queue_free()
 if is_instance_valid(r7_prior_terrain):r7_prior_terrain.render_layers=r7_prior_layers;r7_prior_terrain.show()
 if is_instance_valid(tile139):tile139.material_override=original139;tile139.hide()
 if not r7_saved.is_empty():
  # Restore exact local parent-space camera transform. Saved global assignment is NOT exact with transformed camera parent (R6 isolated reproduction).
  cam139.transform=r7_original_local;r7_restore_field(lawn_a54,r7_saved.lawn);r7_restore_field(stream_a54,r7_saved.stream)
 await get_tree().process_frame
 await get_tree().physics_frame
func r7_fail(reason:String)->bool:
 await r7_restore();return fail139("R7 "+reason)
func r7_camera_parent()->Transform3D:return (cam139.get_parent() as Node3D).global_transform
func r7_clear(eye:Vector3,target:Vector3)->bool:
 var q:=PhysicsRayQueryParameters3D.create(eye,target);q.exclude=[player.get_rid()]
 return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func r7_polygon()->PackedVector2Array:
 var poly:=PackedVector2Array()
 for p in [Vector2(-R7Mesh.HALF,-R7Mesh.HALF),Vector2(R7Mesh.HALF,-R7Mesh.HALF),Vector2(R7Mesh.HALF,R7Mesh.HALF),Vector2(-R7Mesh.HALF,R7Mesh.HALF)]:
  var w:Vector2=R7Mesh.CENTER+p;var q:=Vector3(w.x,R7Mesh.SOURCE_Y,w.y)
  if cam139.is_position_behind(q):return PackedVector2Array()
  var v:Vector2=cam139.unproject_position(q)
  if v.x<0. or v.y<0. or v.x>=1280. or v.y>=700.:return PackedVector2Array()
  poly.append(v)
 return poly
func r7_marker_stats(poly:PackedVector2Array,im:Image,min_pixels:int)->Dictionary:
 if poly.size()!=4 or not im or im.get_size()!=Vector2i(1280,700):return {"ok":false,"reason":"patch projection invalid"}
 var lo:=poly[0];var hi:=poly[0];var points:Array=[]
 for v:Vector2 in poly:lo=lo.min(v);hi=hi.max(v);points.append([v.x,v.y])
 var total:int=0;var marker:int=0
 for y in range(maxi(0,floori(lo.y)),mini(700,ceili(hi.y)+1)):
  for x in range(maxi(0,floori(lo.x)),mini(1280,ceili(hi.x)+1)):
   if not Geometry2D.is_point_in_polygon(Vector2(x+.5,y+.5),poly):continue
   total+=1;var c:Color=im.get_pixel(x,y)
   marker+=int(c.r>.588 and c.b>.588 and c.g<.314 and c.r-c.g>.275 and c.b-c.g>.275)
 var f:float=float(marker)/maxi(1,total)
 return {"ok":total>=min_pixels and marker>=min_pixels*.8 and f>=.8,"target_polygon":points,"projected_pixels":total,"owner_marker_pixels":marker,"owner_fraction":f,"minimum_projected_pixels":min_pixels}
func r7_source_marker(tag:String,min_pixels:int)->Dictionary:
 var poly:=r7_polygon();if poly.is_empty():return {"ok":false,"reason":"projected target patch out of frame"}
 var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.)
 r7_prior_terrain.hide();r7_prior_terrain.render_layers=1<<31;tile139.material_override=marker;tile139.show()
 await get_tree().physics_frame
 var shot:=await r7_capture(tag)
 var img:Image=get_viewport().get_texture().get_image()
 tile139.hide();tile139.material_override=original139;r7_prior_terrain.render_layers=r7_prior_layers;r7_prior_terrain.show()
 await get_tree().physics_frame
 if shot.is_empty():return {"ok":false,"reason":"source marker raster missing"}
 var stats:=r7_marker_stats(poly,img,min_pixels);stats["shot"]=shot;return stats
func r7_patch_marker(tag:String,min_pixels:int)->Dictionary:
 var poly:=r7_polygon();if poly.is_empty():return {"ok":false,"reason":"projected target patch out of frame"}
 var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.)
 var mi:MeshInstance3D=r7_overlay.interior;var mf:MeshInstance3D=r7_overlay.feather;var a:Material=mi.material_override;var b:Material=mf.material_override
 mi.material_override=marker;mf.material_override=marker;r7_overlay.show();await get_tree().physics_frame
 var shot:=await r7_capture(tag);var img:Image=get_viewport().get_texture().get_image()
 mi.material_override=a;mf.material_override=b;r7_overlay.hide();await get_tree().physics_frame
 if shot.is_empty():return {"ok":false,"reason":"patch marker raster missing"}
 var stats:=r7_marker_stats(poly,img,min_pixels);stats["shot"]=shot;return stats
func r7_refresh_camera(local_pose:Transform3D)->void:
 cam139.transform=local_pose;lawn_a54.refresh(true);stream_a54.refresh(true)
 await get_tree().physics_frame
func r7_source_exact(fixed:Dictionary,vehicles:Dictionary,points:Array[Vector2],rays:Array,probe_pose:Transform3D,mask:int,update:int,cam:Transform3D)->bool:
 return snapshot139()==fixed and vehicle_lod_receipt139()==vehicles and ray139(points)==rays and probe139.global_transform==probe_pose and probe139.reflection_mask==mask and probe139.update_mode==update and cam139.global_transform==cam and r7_camera_parent()==r7_original_parent and not tile139.is_visible_in_tree() and tile139.material_override==original139 and r7_prior_terrain.is_visible_in_tree() and r7_prior_terrain.render_layers==r7_prior_layers and get_tree().paused
func shot139(tag:String)->bool:
 if not await super.shot139(tag):return false
 if tag!="alternate-probe-on" or scenario139!="daylight" or r7_done:return true
 if not get_tree().paused or tile139.is_visible_in_tree() or not is_instance_valid(alternate139):return fail139("R7 parent R5 candidate not active")
 var accept_path:String=OS.get_environment("ELY_A139_R7_ACCEPTANCE")
 if accept_path.is_empty() or not FileAccess.file_exists(accept_path):return fail139("R7 reviewed R5 and actual terrain contact receipt missing")
 var accept:Variant=JSON.parse_string(FileAccess.get_file_as_string(accept_path));var binding:Variant=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("ELY_A139_WORLD_BINDING")));var source:Variant=JSON.parse_string(FileAccess.get_file_as_string(out139.path_join("world-source-receipt.json")))
 if not accept is Dictionary or not binding is Dictionary or not source is Dictionary or accept.source_commit!="dea5554de972cdc05bea5f297d20c6febb5949ff" or accept.source_receipt_sha256!=FileAccess.get_sha256(out139.path_join("world-source-receipt.json")) or accept.height_sha256!=binding.outputs.get("a139-world-pilot/height.rf") or accept.control_sha256!=binding.outputs.get("a139-world-pilot/control.rf"):return fail139("R7 exact reviewed R5 source identity mismatch")
 r7_prior_terrain=alternate139.get("terrain") as Node3D;if not is_instance_valid(r7_prior_terrain):return fail139("R7 missing accepted Terrain3D owner")
 r7_prior_layers=r7_prior_terrain.render_layers;r7_original_local=cam139.transform;r7_original_world=cam139.global_transform;r7_original_parent=r7_camera_parent()
 r7_saved={"lawn":r7_save_field(lawn_a54,false),"stream":r7_save_field(stream_a54,true)}
 var fixed:=snapshot139();var vehicles:=vehicle_lod_receipt139();var pp:Transform3D=probe139.global_transform;var mask:int=probe139.reflection_mask;var update:int=probe139.update_mode
 var points:Array[Vector2]=[R7Mesh.CENTER,R7Mesh.CENTER+Vector2(-.4,-.4),R7Mesh.CENTER+Vector2(.4,-.4),R7Mesh.CENTER+Vector2(-.4,.4),R7Mesh.CENTER+Vector2(.4,.4),Vector2(-62.5,-63.),Vector2(-74.7,-77.6)]
 var rays:=ray139(points)
 checkpoint139("r7-contact-start")
 var contacts:=r7_contacts()
 if contacts.is_empty() or FileAccess.get_sha256(out139.path_join("r7-contact-source.json"))!=accept.contact_receipt_sha256:return await r7_fail("exact actual previous root/stream/stone receipt mismatch")
 var b:=R7Mesh.new();if b.is_protected_contact(R7Mesh.CENTER,R7Mesh.HALF,contacts.receipt):return await r7_fail("whole patch intersects live protected contact")
 checkpoint139("r7-contact-done")
 var aim:=Vector3(R7Mesh.CENTER.x,.06,R7Mesh.CENTER.y);var d:Vector2=Vector2(r7_original_world.origin.x-aim.x,r7_original_world.origin.z-aim.z).normalized();var theta:float=atan2(d.y,d.x)
 var attempts:Array=[];var chosen:Array=[]
 # Bounded actual renderer owner test, not a ray-to-air assumption. Three directions max.
 for k in range(3):
  var angle:float=theta+float([0.,.63,-.63][k]);var dir:=Vector3(cos(angle),0.,sin(angle));var views:Array=[];var good:bool=true
  for distance in [2.,6.]:
   var height:float=1.10 if distance==2. else 1.6;var eye:Vector3=aim+Vector3.UP*height+dir*sqrt(distance*distance-height*height)
   if not r7_clear(eye,aim+Vector3.UP*.09):good=false;break
   cam139.global_position=eye;cam139.look_at(aim,Vector3.UP);lawn_a54.refresh(true);stream_a54.refresh(true);await get_tree().physics_frame
   var pose:Transform3D=cam139.global_transform
   var minimum:int=10000 if distance==2. else 1000
   var stats:=await r7_source_marker("r7-source-marker-attempt-%d-%dm"%[k,int(distance)],minimum)
   attempts.append({"attempt":k,"distance_m":distance,"stats":stats})
   if not stats.get("ok",false) or not r7_source_exact(fixed,vehicles,points,rays,pp,mask,update,pose):good=false;break
   views.append({"distance":distance,"pose":pose,"local_pose":cam139.transform,"source_marker":stats})
  if good and views.size()==2:chosen=views;break
 if not write139("r7-owner-attempts.json",attempts):return await r7_fail("owner proof write")
 if chosen.size()!=2:return await r7_fail("no actual exposed source ground view meets projected owner threshold; no relief raster")
 r7_overlay=Overlay.new();r7_overlay.process_mode=Node.PROCESS_MODE_ALWAYS;add_child(r7_overlay)
 var installed:Dictionary=r7_overlay.install(source,binding,contacts.receipt,tile139.layers,int(tile139.cast_shadow))
 if not installed.ok:write139("r7-rejected-mesh.json",installed);return await r7_fail("exact scan detail geometry/material source rejected")
 var rows:Array=[]
 for view in chosen:
  var distance:float=view.distance;await r7_refresh_camera(view.local_pose);var pose:Transform3D=cam139.global_transform
  if pose!=view.pose or cam139.transform!=view.local_pose:return await r7_fail("exact selected marker camera local/global restoration")
  if not r7_source_exact(fixed,vehicles,points,rays,pp,mask,update,pose):return await r7_fail("source drift at selected camera")
  # Confirm actual independent patch (not original terrain below it) visible at same camera.
  if not r7_overlay.show_variant(true):return await r7_fail("relief mesh visibility")
  var patch_marker:=await r7_patch_marker("r7-patch-marker-%dm"%int(distance),10000 if distance==2. else 1000)
  if not patch_marker.get("ok",false):return await r7_fail("actual near detail owner occluded despite source marker pass")
  var captures:Array=[]
  for variant in ["r5-source","flat-pbr","scan-relief"]:
   if variant=="r5-source":r7_overlay.hide()
   else:
    if not r7_overlay.show_variant(variant=="scan-relief"):return await r7_fail("mesh swap exact")
    r7_overlay.show()
   await get_tree().physics_frame
   if not r7_source_exact(fixed,vehicles,points,rays,pp,mask,update,pose):return await r7_fail("source state drift before native view")
   var shot:=await r7_capture("r7-%dm-%s"%[int(distance),variant]);if shot.is_empty():return await r7_fail("native detail raster missing")
   if not r7_source_exact(fixed,vehicles,points,rays,pp,mask,update,pose):return await r7_fail("source state drift after native view")
   captures.append(shot)
  rows.append({"distance_m":distance,"source_owner":view.source_marker,"patch_owner":patch_marker,"captures":captures})
 cam139.transform=r7_original_local;r7_restore_field(lawn_a54,r7_saved.lawn);r7_restore_field(stream_a54,r7_saved.stream)
 if not r7_overlay.show_variant(true):return await r7_fail("wide relief mesh")
 r7_overlay.show();await get_tree().physics_frame
 var wide:=await r7_capture("r7-wide-relief");if wide.is_empty():return await r7_fail("wide seam guard raster")
 var interim:Dictionary={"actual_world":true,"source_receipt_sha256":accept.source_receipt_sha256,"actual_contact_receipt_sha256":accept.contact_receipt_sha256,"geometry":installed,"views":rows,"wide":wide,"source_restoration_pending":true,"visual_acceptance":false}
 if not write139("r7-interim-proof.json",interim):return await r7_fail("actual proof archive before restoration")
 await r7_restore()
 var flags:Dictionary={"source_snapshot_exact":snapshot139()==fixed,"vehicles_exact":vehicle_lod_receipt139()==vehicles,"source_rays_exact":ray139(points)==rays,"camera_local_exact":cam139.transform==r7_original_local,"camera_global_exact":cam139.global_transform==r7_original_world,"camera_parent_exact":r7_camera_parent()==r7_original_parent,"probe_pose_exact":probe139.global_transform==pp,"probe_mask_exact":probe139.reflection_mask==mask,"probe_update_exact":probe139.update_mode==update,"terrain_visible":r7_prior_terrain.is_visible_in_tree(),"terrain_layers_exact":r7_prior_terrain.render_layers==r7_prior_layers,"source_tile_hidden":not tile139.is_visible_in_tree(),"source_material_exact":tile139.material_override==original139,"detail_owner_freed":not is_instance_valid(r7_overlay),"lawn_buffer_stats_exact":r7_field_exact(lawn_a54,r7_saved.lawn),"stream_buffer_stats_exact":r7_field_exact(stream_a54,r7_saved.stream)}
 if not write139("r7-restoration.json",flags):return false
 if flags.values().has(false):return fail139("R7 exact per-field source restoration failed")
 interim["source_restoration_pending"]=false;interim["source_restoration_exact"]=true;interim["restoration_flags"]=flags
 if not write139("r7-proof.json",interim):return false
 print("A139_R7_ACTUAL_EXPOSED_DETAIL_REVIEW_REQUIRED");r7_done=true;return true
