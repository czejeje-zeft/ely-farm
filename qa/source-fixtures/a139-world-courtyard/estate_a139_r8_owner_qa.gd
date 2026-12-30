extends "res://estate_a139_world_courtyard_qa.gd"
## R8 same native Terrain3D owner: independent earth UV, tess flat, native masked relief.
const Controller=preload("res://a139_r8_owner_controller.gd")
class ContactMath:
 func closed(r:Rect2,p:Vector2)->bool:return p.x>=r.position.x and p.x<=r.end.x and p.y>=r.position.y and p.y<=r.end.y
 func edge_inside(r:Rect2,p:Vector2)->float:return minf(minf(p.x-r.position.x,r.end.x-p.x),minf(p.y-r.position.y,r.end.y-p.y))
var r8_contact_rows:Array=[]
var r8_original_local:Transform3D
var r8_original_world:Transform3D
var r8_original_parent:Transform3D
var r8_prior_terrain:Node3D
var r8_prior_layers:int
var r8_saved:Dictionary={}
var r8_controller:RefCounted
var r8_done:bool=false
const CENTER:=Vector2(-81.,-74.25)
const HALF:float=.55
func r8_contact_disk(p:Vector2,radius:float,tag:String,disks:Array)->void:
 if radius<=0.:return
 if p.x+radius+.8<TILE.position.x or p.x-radius-.8>TILE.end.x or p.y+radius+.8<TILE.position.y or p.y-radius-.8>TILE.end.y:return
 disks.append({"center":p,"radius":radius});r8_contact_rows.append({"xz":[p.x,p.y],"radius_m":radius,"source":tag})
func r8_contacts()->Dictionary:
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
  if not g.closed(protected,p) or g.edge_inside(protected,p)<.75:r8_contact_disk(p,.355,"actual_A54_lawn_site_%d"%lawn_count,disks)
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
  tree_count+=1;r8_contact_disk(p,radius+.15,"actual_tree_root_vertex_envelope_"+str(tree.get_path()),disks)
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
  stone_count+=1;r8_contact_disk(p,radius+.10,"actual_steppingstone_mesh_envelope_"+str(holder.get_path()),disks)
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
  var p:Vector2=rr.get_center();r8_contact_disk(p,rr.size.length()*.5+.08,"actual_low_garden_mesh_"+str(m.get_path()),disks)
 if stream_rows.is_empty() or lawn_count!=1677 or tree_count!=8 or stone_count!=home.stone_positions.size():return {}
 var receipt:Dictionary={"actual_source_stream_predicate":"stream_a54.previous.patch_allowed", "eligible_stream_cells":stream_rows,"eligible_stream_count":stream_rows.size(),"lawn_sites_exact":lawn_count,"dynamic_tree_root_count":tree_count,"stone_contact_count":stone_count,"contact_disks":r8_contact_rows,"source_stream_base_y_m":.045,"source_stream_existing_gap_not_claimed_fixed":true,"zero_vertex_padding_m":.353553390593274,"zero_boundary_band_m":.25}
 if not write139("r8-contact-source.json",receipt):return {}
 return {"stream_cells":stream,"disks":disks,"receipt":receipt}
func r8_save_field(field:Node3D,stream:bool)->Dictionary:
 var batches:Dictionary={}
 for key in field.batches:
  var mm:MultiMesh=field.batches[key];batches[key]={"buffer":mm.buffer.duplicate(),"visible":mm.visible_instance_count}
 var stats:Dictionary={}
 for p in (["last","lastdir","drawn","triangle_count","timer"] if stream else ["last","last_dir","counts","triangles","selection_ms","timer"]):
  var v:Variant=field.get(p);stats[p]=v.duplicate() if v is Array else v
 return {"batches":batches,"stats":stats}
func r8_restore_field(field:Node3D,data:Dictionary)->bool:
 for key in data.batches:
  var mm:MultiMesh=field.batches[key];mm.buffer=data.batches[key].buffer;mm.visible_instance_count=data.batches[key].visible
 for key in data.stats:field.set(key,data.stats[key])
 return true
func r8_field_exact(field:Node3D,data:Dictionary)->bool:
 for key in data.batches:
  var mm:MultiMesh=field.batches[key]
  if mm.buffer.to_byte_array()!=data.batches[key].buffer.to_byte_array() or mm.visible_instance_count!=data.batches[key].visible:return false
 for key in data.stats:
  if field.get(key)!=data.stats[key]:return false
 return true
func r8_capture(tag:String)->Dictionary:
 if not await super.shot139(tag):return {}
 var row:Dictionary=shots139.pop_back();if not write139("shots.json",shots139):return {}
 return row
func r8_restore()->bool:
 var owner_ok:bool=true
 if is_instance_valid(r8_controller) and not r8_controller.original.is_empty():owner_ok=r8_controller.reset_owner()
 if is_instance_valid(r8_prior_terrain):r8_prior_terrain.render_layers=r8_prior_layers;r8_prior_terrain.show()
 if is_instance_valid(tile139):tile139.material_override=original139;tile139.hide()
 if not r8_saved.is_empty():cam139.transform=r8_original_local;r8_restore_field(lawn_a54,r8_saved.lawn);r8_restore_field(stream_a54,r8_saved.stream)
 await get_tree().process_frame
 await get_tree().physics_frame
 return owner_ok
func r8_fail(reason:String)->bool:
 var ok:bool=await r8_restore();return fail139("R8 "+reason+" owner_restored="+str(ok))
func r8_camera_parent()->Transform3D:return (cam139.get_parent() as Node3D).global_transform
func r8_clear(eye:Vector3,target:Vector3)->bool:
 var q:=PhysicsRayQueryParameters3D.create(eye,target);q.exclude=[player.get_rid()];return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func r8_projection()->Dictionary:
 # ViewportTexture.get_size() is NOT framebuffer size in canvas_items/expand:
 # Godot 4.8 native fixture returns 1245x681 metadata for a 1280x700 window.
 # Use actual image raster plus native camera clip projection. Cross-check the
 # Window's final/stretch transform and actual expanded logical viewport.
 var w:Window=get_window();var vp:Viewport=get_viewport();var im:Image=vp.get_texture().get_image()
 var raster:Vector2i=im.get_size() if im and not im.is_empty() else Vector2i.ZERO
 var nominal:Vector2i=w.content_scale_size;var visible:Rect2=vp.get_visible_rect()
 var final:Transform2D=vp.get_final_transform();var stretch:Transform2D=vp.get_stretch_transform()
 var tex_size:Vector2=vp.get_texture().get_size()
 var receipt:Dictionary={"ok":false,"nominal":[nominal.x,nominal.y],"logical":[visible.size.x,visible.size.y],"raster":[raster.x,raster.y],"viewport_texture_size_metadata":[tex_size.x,tex_size.y],"window_size":[w.size.x,w.size.y],"content_scale_mode":w.content_scale_mode,"content_scale_aspect":w.content_scale_aspect,"visible_rect":str(visible),"stretch_transform":str(stretch),"final_transform":str(final),"native_final_scale":[final.x.x,final.y.y],"source":"actual Image raster + camera clip/NDC and independent native final transform"}
 if nominal.x<=0 or nominal.y<=0 or raster!=Vector2i(1280,700) or w.size!=raster or w.content_scale_mode!=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS or w.content_scale_aspect!=Window.CONTENT_SCALE_ASPECT_EXPAND:return receipt
 if visible.position!=Vector2.ZERO or visible.size.x<=0. or visible.size.y<=0. or not final.is_equal_approx(stretch) or final.origin!=Vector2.ZERO or absf(final.x.y)>1e-6 or absf(final.y.x)>1e-6:return receipt
 var edge:Vector2=final*visible.size
 if edge.distance_to(Vector2(raster))>.05 or absf(final.x.x-float(raster.x)/visible.size.x)>1e-5 or absf(final.y.y-float(raster.y)/visible.size.y)>1e-5:return receipt
 receipt["ok"]=true;return receipt
func r8_polygon(proj:Dictionary)->PackedVector2Array:
 var poly:=PackedVector2Array();var ref:=PackedVector2Array();var max_error:float=0.
 var native:Projection=cam139.get_camera_projection();var inverse:Transform3D=cam139.get_camera_transform().affine_inverse();var final:Transform2D=get_viewport().get_final_transform()
 var raster:=Vector2(proj.raster[0],proj.raster[1])
 for p in [Vector2(-HALF,-HALF),Vector2(HALF,-HALF),Vector2(HALF,HALF),Vector2(-HALF,HALF)]:
  var w:Vector2=CENTER+p;var q:=Vector3(w.x,.04,w.y)
  if cam139.is_position_behind(q):return PackedVector2Array()
  var local:Vector3=inverse*q;var clip:Vector4=native*Vector4(local.x,local.y,local.z,1.)
  if clip.w<=0.:return PackedVector2Array()
  var v:=Vector2((clip.x/clip.w+1.)*.5,(1.-clip.y/clip.w)*.5)*raster
  var comparison:Vector2=final*cam139.unproject_position(q)
  max_error=maxf(max_error,v.distance_to(comparison))
  if v.x<0. or v.y<0. or v.x>=raster.x or v.y>=raster.y:return PackedVector2Array()
  poly.append(v);ref.append(comparison)
 proj["clip_vs_native_final_max_error_px"]=max_error;proj["native_final_polygon"]=[]
 for point in ref:proj.native_final_polygon.append([point.x,point.y])
 return poly if max_error<=.05 else PackedVector2Array()
func r8_marker_stats(poly:PackedVector2Array,im:Image,min_pixels:int)->Dictionary:
 if poly.size()!=4 or not im or im.get_size()!=Vector2i(1280,700):return {"ok":false,"reason":"patch projection invalid"}
 var lo:=poly[0];var hi:=poly[0];var points:Array=[]
 for v:Vector2 in poly:lo=lo.min(v);hi=hi.max(v);points.append([v.x,v.y])
 var total:int=0;var marker:int=0
 for y in range(maxi(0,floori(lo.y)),mini(700,ceili(hi.y)+1)):
  for x in range(maxi(0,floori(lo.x)),mini(1280,ceili(hi.x)+1)):
   if not Geometry2D.is_point_in_polygon(Vector2(x+.5,y+.5),poly):continue
   total+=1;var c:Color=im.get_pixel(x,y);marker+=int(c.r>.588 and c.b>.588 and c.g<.314 and c.r-c.g>.275 and c.b-c.g>.275)
 var f:float=float(marker)/maxi(1,total)
 return {"ok":total>=min_pixels and marker>=min_pixels*.8 and f>=.8,"target_polygon":points,"projected_pixels":total,"owner_marker_pixels":marker,"owner_fraction":f,"minimum_projected_pixels":min_pixels}
func r8_source_marker(tag:String,min_pixels:int)->Dictionary:
 var projection:=r8_projection();if not projection.get("ok",false):return {"ok":false,"reason":"native exact raster stretch contract missing","projection":projection}
 var poly:=r8_polygon(projection);if poly.is_empty():return {"ok":false,"reason":"actual target projection out of frame or native projection disagreement","projection":projection}
 var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.)
 r8_prior_terrain.hide();r8_prior_terrain.render_layers=1<<31;tile139.material_override=marker;tile139.show();await get_tree().physics_frame
 var shot:=await r8_capture(tag);var img:Image=get_viewport().get_texture().get_image()
 tile139.hide();tile139.material_override=original139;r8_prior_terrain.render_layers=r8_prior_layers;r8_prior_terrain.show();await get_tree().physics_frame
 if shot.is_empty():return {"ok":false,"reason":"actual source owner raster missing"}
 var stats:=r8_marker_stats(poly,img,min_pixels);stats["shot"]=shot;stats["projection"]=projection;return stats
func r8_source_exact(fixed:Dictionary,vehicles:Dictionary,points:Array[Vector2],rays:Array,pp:Transform3D,mask:int,update:int,cam:Transform3D)->bool:
 return snapshot139()==fixed and vehicle_lod_receipt139()==vehicles and ray139(points)==rays and probe139.global_transform==pp and probe139.reflection_mask==mask and probe139.update_mode==update and cam139.global_transform==cam and r8_camera_parent()==r8_original_parent and not tile139.is_visible_in_tree() and tile139.material_override==original139 and r8_prior_terrain.is_visible_in_tree() and r8_prior_terrain.render_layers==r8_prior_layers and get_tree().paused and r8_controller.source_body()==r8_controller.original.body
func r8_save_generated()->bool:
 for k in r8_controller.generated:
  var s:String=r8_controller.generated[k];var f:=FileAccess.open(out139.path_join("r8-generated-"+str(k)+".gdshader"),FileAccess.WRITE)
  if not f:return false
  f.store_string(s);f.close()
 return true
func shot139(tag:String)->bool:
 if not await super.shot139(tag):return false
 if tag!="alternate-probe-on" or scenario139!="daylight" or r8_done:return true
 if not get_tree().paused or tile139.is_visible_in_tree() or not is_instance_valid(alternate139):return fail139("R8 parent R5 candidate not active")
 var ap:String=OS.get_environment("ELY_A139_R8_ACCEPTANCE")
 if ap.is_empty() or not FileAccess.file_exists(ap):return fail139("R8 reviewed R5/source contact acceptance missing")
 var accept:Variant=JSON.parse_string(FileAccess.get_file_as_string(ap));var binding:Variant=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("ELY_A139_WORLD_BINDING")))
 if not accept is Dictionary or not binding is Dictionary or accept.source_commit!="dea5554de972cdc05bea5f297d20c6febb5949ff" or accept.source_receipt_sha256!=FileAccess.get_sha256(out139.path_join("world-source-receipt.json")) or accept.height_sha256!=binding.outputs.get("a139-world-pilot/height.rf") or accept.control_sha256!=binding.outputs.get("a139-world-pilot/control.rf"):return fail139("R8 exact accepted source identity mismatch")
 r8_prior_terrain=alternate139.get("terrain") as Node3D;if not is_instance_valid(r8_prior_terrain):return fail139("R8 missing native terrain owner")
 r8_prior_layers=r8_prior_terrain.render_layers;r8_original_local=cam139.transform;r8_original_world=cam139.global_transform;r8_original_parent=r8_camera_parent()
 r8_saved={"lawn":r8_save_field(lawn_a54,false),"stream":r8_save_field(stream_a54,true)}
 var fixed:=snapshot139();var vehicles:=vehicle_lod_receipt139();var pp:Transform3D=probe139.global_transform;var mask:int=probe139.reflection_mask;var update:int=probe139.update_mode
 var points:Array[Vector2]=[CENTER,CENTER+Vector2(-.5,-.5),CENTER+Vector2(.5,-.5),CENTER+Vector2(-.5,.5),CENTER+Vector2(.5,.5),Vector2(-62.5,-63.),Vector2(-74.7,-77.6),Vector2(-81.3,-72.)]
 var rays:=ray139(points)
 checkpoint139("r8-contact-start")
 var contacts:=r8_contacts()
 if contacts.is_empty() or FileAccess.get_sha256(out139.path_join("r8-contact-source.json"))!=accept.contact_receipt_sha256:return await r8_fail("exact prior actual source contact receipt mismatch")
 checkpoint139("r8-contact-done")
 r8_controller=Controller.new();var setup:Dictionary=r8_controller.setup(r8_prior_terrain,binding,contacts.receipt)
 if not setup.ok or setup.get("mask_sha256","")!=accept.mask_sha256:write139("r8-rejected-owner.json",setup);return await r8_fail("native owner setup / exact source soil mask")
 var f:=FileAccess.open(out139.path_join("r8-soil-mask.l8"),FileAccess.WRITE)
 if not f:return await r8_fail("mask proof write")
 f.store_buffer(r8_controller.mask_bytes);f.close();if FileAccess.get_sha256(out139.path_join("r8-soil-mask.l8"))!=setup.mask_sha256:return await r8_fail("exact mask evidence bytes")
 var control_file:=FileAccess.open(out139.path_join("r8-control-source.rf"),FileAccess.WRITE)
 if not control_file:return await r8_fail("control evidence write")
 control_file.store_buffer(FileAccess.get_file_as_bytes("res://a139-world-pilot/control.rf"));control_file.close()
 if FileAccess.get_sha256(out139.path_join("r8-control-source.rf"))!=accept.control_sha256:return await r8_fail("control evidence exact hash")
 if not write139("r8-owner-setup.json",setup):return await r8_fail("owner proof write")
 # Same exposed soil camera direction previously proven by actual R7 source owner marker; do not fall back to garage.
 var aim:=Vector3(CENTER.x,.06,CENTER.y);var d:Vector2=Vector2(r8_original_world.origin.x-aim.x,r8_original_world.origin.z-aim.z).normalized();var dir:=Vector3(d.x,0.,d.y)
 var rows:Array=[]
 for distance in [2.,6.]:
  var height:float=1.10 if distance==2. else 1.6;var eye:Vector3=aim+Vector3.UP*height+dir*sqrt(distance*distance-height*height)
  if not r8_clear(eye,aim+Vector3.UP*.09):return await r8_fail("actual exposed source camera physically blocked")
  cam139.global_position=eye;cam139.look_at(aim,Vector3.UP);lawn_a54.refresh(true);stream_a54.refresh(true);await get_tree().physics_frame
  cam139.reset_physics_interpolation();var pose:Transform3D=cam139.global_transform
  var source_owner:=await r8_source_marker("r8-source-marker-%dm"%int(distance),10000 if distance==2. else 1000)
  if not source_owner.get("ok",false) or not r8_source_exact(fixed,vehicles,points,rays,pp,mask,update,pose):write139("r8-source-marker-rejected.json",source_owner);return await r8_fail("actual exposed source owner gate")
  var row:Dictionary={"distance_m":distance,"source_owner":source_owner,"states":[]}
  rows.append(row)
  for variant in range(5):
   checkpoint139("r8-configure-%dm-state%d"%[int(distance),variant])
   var state_receipt:Dictionary=r8_controller.configure(variant)
   if not state_receipt.ok:write139("r8-rejected-state.json",state_receipt);return await r8_fail("native exact owner state %d"%variant)
   if not r8_save_generated():return await r8_fail("generated exact shader evidence write")
   await get_tree().physics_frame
   if not r8_source_exact(fixed,vehicles,points,rays,pp,mask,update,pose):return await r8_fail("source state drift before actual raster")
   var shot:=await r8_capture("r8-%dm-%s"%[int(distance),["r5-source","earth-uv","tess-flat","tess-relief","displacement-debug"][variant]])
   if shot.is_empty() or not r8_source_exact(fixed,vehicles,points,rays,pp,mask,update,pose):return await r8_fail("source state drift after actual raster")
   var buffer:Dictionary={}
   if variant>=2:
    buffer=r8_controller.buffer_receipt()
    if not buffer.ok:write139("r8-rejected-buffer.json",buffer);return await r8_fail("actual GPU displacement buffer readback")
   row.states.append({"variant":variant,"state":state_receipt,"shot":shot,"buffer":buffer})
   if not write139("r8-interim-views.json",rows):return await r8_fail("incremental actual evidence archive")
  if not r8_controller.reset_owner():return await r8_fail("exact owner restoration after view")
 # Wide SW same original camera and locked historical seam; no source camera rounding.
 cam139.transform=r8_original_local;r8_restore_field(lawn_a54,r8_saved.lawn);r8_restore_field(stream_a54,r8_saved.stream);cam139.reset_physics_interpolation()
 var wide_state:Dictionary=r8_controller.configure(3)
 if not wide_state.ok:return await r8_fail("wide owner displacement config")
 await get_tree().physics_frame
 var wide:=await r8_capture("r8-wide-tess-relief")
 if wide.is_empty():return await r8_fail("actual wide seam guard raster")
 var interim:Dictionary={"actual_world":true,"source_receipt_sha256":accept.source_receipt_sha256,"contact_receipt_sha256":accept.contact_receipt_sha256,"setup":setup,"views":rows,"wide":wide,"wide_state":wide_state,"shader_receipts":r8_controller.shader_receipts,"source_restoration_pending":true,"visual_acceptance":false,"native_gpu_visual_only_displacement":true,"not_android_performance":true}
 if not write139("r8-interim-proof.json",interim):return await r8_fail("actual proof archive")
 var owner_ok:bool=await r8_restore()
 var flags:Dictionary={"owner_restore_exact":owner_ok,"source_snapshot_exact":snapshot139()==fixed,"vehicle_metrics_exact":vehicle_lod_receipt139()==vehicles,"source_rays_exact":ray139(points)==rays,"camera_local_exact":cam139.transform==r8_original_local,"camera_global_exact":cam139.global_transform==r8_original_world,"camera_parent_exact":r8_camera_parent()==r8_original_parent,"probe_pose_exact":probe139.global_transform==pp,"probe_mask_exact":probe139.reflection_mask==mask,"probe_update_exact":probe139.update_mode==update,"source_tile_hidden":not tile139.is_visible_in_tree(),"source_material_exact":tile139.material_override==original139,"lawn_buffer_stats_exact":r8_field_exact(lawn_a54,r8_saved.lawn),"stream_buffer_stats_exact":r8_field_exact(stream_a54,r8_saved.stream)}
 if not write139("r8-restoration.json",flags):return false
 if flags.values().has(false):return fail139("R8 exact source/owner restoration failed")
 interim["source_restoration_pending"]=false;interim["source_restoration_exact"]=true;interim["restoration_flags"]=flags
 if not write139("r8-proof.json",interim):return false
 print("A139_R8_ACTUAL_OWNER_UV_TESSELLATION_REVIEW_REQUIRED");r8_done=true;return true
