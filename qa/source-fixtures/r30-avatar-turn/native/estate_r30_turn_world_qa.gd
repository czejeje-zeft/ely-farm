extends "res://estate_r26r2_groom_world_qa.gd"
## Additive QA in exact R26R2 native review; inherited real motor and real deck.
const TURN="res://assets/avatar-r30/R30-Turn.tres"
const RECEIPT_R30="res://assets/avatar-r30/R30-receipt.json"
const TURN_SHA="2844a79eb1ec98bbbdc0b3ae6d0c011d4ba43c6fc422a700e92eb262831297cd"
const TURN_TICKS=140
const VIEW_GATE=preload("res://r30_camera_visibility.gd")
var camera_preflight:Dictionary={}
var turn_data:Dictionary
var selected:Array=[]
var selected_rest_max:float=0.
var turn_rows:Dictionary={}
var turn_shots:Array=[]
var turn_start_yaw:float
var turn_start_pitch:float
var turn_start_position:Vector3
var first_pelvis:Basis
var fixed_model_basis:Basis
var fixed_model_transform:Transform3D
var prior:Dictionary
func a33_path()->String:return "user://ely-r30-turn-qa-save.json"
func settings_path()->String:return "user://ely-r30-turn-qa-settings.json"
func control_path()->String:return "user://ely-r30-turn-qa-controls.json"
func r30_vec(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func r30_colliders()->Array:
 var rows:Array=[]
 for c in player.find_children("*","CollisionShape3D",true,false):
  var x:=c as CollisionShape3D
  rows.append({"path":str(x.get_path()),"shape":x.shape.get_instance_id(),"disabled":x.disabled,"local_transform":str(x.transform),"world_origin":xyz(x.global_position)})
 return rows
func bone_state()->Array:
 var rows:Array=[]
 for i in range(candidate.rig.get_bone_count()):
  rows.append([candidate.rig.get_bone_pose_position(i),candidate.rig.get_bone_pose_rotation(i),candidate.rig.get_bone_pose_scale(i)])
 return rows
func bone_digest()->String:return var_to_bytes(bone_state()).hex_encode().sha256_text()
func build_selected()->bool:
 var rig:Skeleton3D=candidate.rig;var mi:MeshInstance3D=adapter.mi
 rig.reset_bone_poses();rig.force_update_all_bone_transforms()
 var all_rows:Array=[]
 for si in range(mi.mesh.get_surface_count()):
  var a:Array=mi.mesh.surface_get_arrays(si);var ps:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var bs:PackedInt32Array=a[Mesh.ARRAY_BONES];var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
  if bs.is_empty():continue
  var inf:int=bs.size()/ps.size()
  for j in range(ps.size()):
   var ids:Array=[];var weights:Array=[];var binds:Array=[];var rp:=Vector3.ZERO
   for k in range(inf):
    var wt:float=ws[j*inf+k];if wt<1e-7:continue
    var b:int=bs[j*inf+k];var bi:int=mi.skin.get_bind_bone(b);if bi<0:bi=rig.find_bone(mi.skin.get_bind_name(b))
    if bi<0:return false
    var bp:Vector3=mi.skin.get_bind_pose(b)*ps[j];ids.append(bi);weights.append(wt);binds.append(bp);rp+=wt*(rig.get_bone_global_rest(bi)*bp)
   all_rows.append({"ids":ids,"w":weights,"binds":binds,"rest":candidate.model.to_local(rig.to_global(rp))})
 for q in turn_data.rest_vertices:
  var v:=r30_vec(q);var best:Dictionary={};var dist:float=INF
  for row in all_rows:
   var d:float=v.distance_squared_to(row.rest)
   if d<dist:dist=d;best=row
  if best.is_empty():return false
  selected_rest_max=maxf(selected_rest_max,sqrt(dist));selected.append(best)
 return selected.size()==162 and selected_rest_max<.0001
func pelvis_model_basis()->Basis:
 var rig:Skeleton3D=candidate.rig
 return (candidate.model.global_basis.inverse()*rig.global_basis*rig.get_bone_global_pose(0).basis).orthonormalized()
func actual_heading()->float:
 var d:Basis=pelvis_model_basis()*first_pelvis.inverse()
 var world:Vector3=(fixed_model_basis.inverse()*candidate.model.global_basis*d).orthonormalized()*Vector3.BACK
 return atan2(world.x,world.z)
func authored_heading()->float:
 var d:Vector3=(pelvis_model_basis()*first_pelvis.inverse())*Vector3.BACK
 return atan2(d.x,d.z)
func foot_rows(tick:int,mode:String)->Dictionary:
 var rig:Skeleton3D=candidate.rig;var poses:Array=[];var points:Array=[];var mins:Array=[INF,INF];var hit_counts:Array=[0,0];var min_hit:Array=[{},{}];var floor_y_min:float=INF
 var owners:Dictionary={};var max_pen:float=0.;var vertical_min:float=INF
 for i in range(rig.get_bone_count()):poses.append(rig.get_bone_global_pose(i))
 for i in range(selected.size()):
  var row:Dictionary=selected[i];var p:=Vector3.ZERO
  for j in range(row.ids.size()):p+=float(row.w[j])*(poses[int(row.ids[j])]*row.binds[j])
  p=rig.to_global(p);points.append(p)
  var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.30,p-Vector3.UP*.30,1,[player.get_rid()])
  var hit:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(q)
  if hit.is_empty():continue
  var side:int=0 if i<81 else 1;var h:float=p.y-(hit.position as Vector3).y
  hit_counts[side]+=1;max_pen=maxf(max_pen,-h);vertical_min=minf(vertical_min,h);floor_y_min=minf(floor_y_min,(hit.normal as Vector3).y)
  var owner:String=str(hit.collider.get_path()) if hit.collider is Node else str(hit.collider)
  owners[owner]=int(owners.get(owner,0))+1
  if h<mins[side]:mins[side]=h;min_hit[side]={"owner":owner,"shape":int(hit.shape),"point":xyz(hit.position),"normal":xyz(hit.normal),"sole_vertex":i}
 var f:int=mini(tick/2,70);var next:int=mini(f+1,70);var mid:bool=(tick%2)==1
 var stance:Array=[];var anchor_drift:Array=[]
 for side in range(2):
  var active:bool=bool(turn_data.masks[f][side]) and (not mid or bool(turn_data.masks[next][side]))
  var anchored:bool=bool(turn_data.anchor_mask[f][side]) and (not mid or (bool(turn_data.anchor_mask[next][side]) and turn_data.anchor_ids[f][side]==turn_data.anchor_ids[next][side]))
  if mode=="snap":
   active=bool(turn_data.masks[0][side]);anchored=bool(turn_data.anchor_mask[0][side]);f=0
  stance.append(active)
  if anchored:
   var id:int=int(turn_data.anchor_ids[f][side]);var anc:Array=turn_data.anchors[f][side]
   var expected:Vector3=fixed_model_transform*Vector3(float(anc[0]),0.,-float(anc[1]))
   var actual:Vector3=points[id]
   anchor_drift.append(Vector2(actual.x-expected.x,actual.z-expected.z).length())
  else:anchor_drift.append(null)
 for side in range(2):
  if hit_counts[side]==0:mins[side]=null
 return {"min_m":mins,"hits":hit_counts,"support_hits":min_hit,"hit_owners":owners,"normal_y_min":floor_y_min if hit_counts[0]+hit_counts[1]>0 else -1.,"penetration_m":max_pen,"weighted_min_m":vertical_min if hit_counts[0]+hit_counts[1]>0 else null,"stance":stance,"horizontal_anchor_drift_m":anchor_drift}
func visual_geometry()->Dictionary:
 # Exact currently selected R26 skin surface arrays and skin bind transforms, not rest AABB.
 var rig:Skeleton3D=candidate.rig;var mi:MeshInstance3D=adapter.mi
 var all_poses:Array=[];for i in range(rig.get_bone_count()):all_poses.append(rig.get_bone_global_pose(i))
 var lo:=Vector3(INF,INF,INF);var hi:=Vector3(-INF,-INF,-INF);var total:int=0
 for si in range(mi.mesh.get_surface_count()):
  var a:Array=mi.mesh.surface_get_arrays(si);var ps:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var bs:PackedInt32Array=a[Mesh.ARRAY_BONES];var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
  if bs.is_empty():continue
  var inf:int=bs.size()/ps.size()
  for j in range(ps.size()):
   var p:=Vector3.ZERO;var weight:float=0.
   for k in range(inf):
    var wt:float=ws[j*inf+k];if wt<1e-7:continue
    var b:int=bs[j*inf+k];var bi:int=mi.skin.get_bind_bone(b);if bi<0:bi=rig.find_bone(mi.skin.get_bind_name(b))
    if bi<0:return {"ok":false}
    p+=wt*(all_poses[bi]*(mi.skin.get_bind_pose(b)*ps[j]));weight+=wt
   if weight<.99:continue
   p=rig.to_global(p);lo=lo.min(p);hi=hi.max(p);total+=1
 var targets:Array=[]
 for n in ["Bip01 Head","Bip01 Spine2","Bip01 Pelvis","Bip01 L UpperArm","Bip01 R UpperArm","Bip01 L Hand","Bip01 R Hand","Bip01 L Calf","Bip01 R Calf","Bip01 L Toe0","Bip01 R Toe0"]:
  var i:int=rig.find_bone(n);if i<0:return {"ok":false}
  var p:Vector3=rig.to_global(rig.get_bone_global_pose(i).origin)
  p.y=maxf(p.y,lo.y+.055);targets.append(p)
 return {"ok":total>=5000 and hi.y-lo.y>=1.4,"bounds":AABB(lo,hi-lo),"targets":targets,"skinned_vertices":total}
func projection_and_rays(geo:Dictionary)->Dictionary:
 if not geo.ok:return {"ok":false,"reason":"actual skinned bounds unavailable"}
 var p:Dictionary=VIEW_GATE.projection(camera_r21,geo.bounds,Vector2(1280,720))
 var exclude:Array[RID]=[player.get_rid()]
 var rays:Dictionary=VIEW_GATE.clear_rays(player.get_world_3d(),camera_r21.global_position,geo.targets,exclude)
 return {"ok":bool(p.ok) and bool(rays.ok),"projection":p,"rays":rays,"actual_skinned_vertices":geo.skinned_vertices}
func visible_native_mask(projected:Dictionary)->Dictionary:
 var old:bool=get_tree().paused;get_tree().paused=true;var stamp:int=simulation_climate.clock.game_ms
 candidate.show();for i in range(2):await RenderingServer.frame_post_draw
 var shown:Image=get_viewport().get_texture().get_image()
 candidate.hide();for i in range(2):await RenderingServer.frame_post_draw
 var hidden:Image=get_viewport().get_texture().get_image()
 candidate.show();for i in range(2):await RenderingServer.frame_post_draw
 var restored:Image=get_viewport().get_texture().get_image()
 var check:Dictionary=VIEW_GATE.owner_mask(shown,hidden,restored,projected)
 check.clock_unchanged_while_paused=int(simulation_climate.clock.game_ms)==stamp
 check.ok=bool(check.ok) and bool(check.clock_unchanged_while_paused)
 get_tree().paused=old
 return {"check":check,"raw":restored}
func choose_clear_camera()->bool:
 camera_r21.fov=43.;var f:Vector3=fixed_model_basis*Vector3.BACK
 var geometries:Array=[]
 for tick in [0,35,70,105,140]:
  candidate.anim.seek(float(tick)/60.,true);candidate.rig.force_update_all_bone_transforms()
  var g:Dictionary=visual_geometry()
  if not g.ok:return false
  geometries.append(g)
 candidate.anim.seek(0.,true);candidate.rig.force_update_all_bone_transforms()
 var attempts:Array=[];var selected_view:Dictionary={};var tries:int=0
 # Prefer the actual courtyard side, not the prior behind-door azimuth. Bounded 24 candidates;
 # require all five skinned source poses inside frame and 22 unobstructed rays each.
 for radius in [2.45,2.05,2.85]:
  for angle in [135.,90.,180.,225.,270.,45.,315.,0.]:
   var direction:Vector3=Basis(Vector3.UP,deg_to_rad(angle))*f
   camera_r21.global_position=turn_start_position+direction*radius+Vector3.UP*1.05
   camera_r21.look_at(turn_start_position+Vector3.UP*.85);camera_r21.make_current()
   var checks:Array=[]
   for g in geometries:checks.append(projection_and_rays(g))
   var clear:bool=checks.all(func(x):return bool(x.ok))
   var row:Dictionary={"radius":radius,"azimuth_deg":angle,"camera":str(camera_r21.global_transform),"five_pose_ray_frustum":checks,"ray_frustum_clear":clear}
   if clear and tries<3:
    tries+=1
    var result:Dictionary=await visible_native_mask(checks[0].projection)
    row.owner_mask=result.check
    if result.check.ok:selected_view=row
    else:await get_tree().physics_frame
   attempts.append(row)
   if not selected_view.is_empty():break
  if not selected_view.is_empty():break
 camera_preflight={"ok":not selected_view.is_empty(),"attempts":attempts,"selected":selected_view,"actual_five_source_poses":true,"max_native_mask_attempts":3}
 write_r21("camera-preflight.json",camera_preflight)
 return bool(camera_preflight.ok)
func snap_r30(tick:int,mode:String)->bool:
 # Fails closed before saving any frame if the actual posed body is not visible.
 var geo:Dictionary=visual_geometry();var pre:Dictionary=projection_and_rays(geo)
 if not pre.ok:
  write_r21("camera-rejected.json",{"tick":tick,"mode":mode,"ray_frustum":pre});return false
 var result:Dictionary=await visible_native_mask(pre.projection)
 var mask:Dictionary=result.check
 if not mask.ok:
  write_r21("camera-rejected.json",{"tick":tick,"mode":mode,"owner_mask":mask});return false
 var img:Image=result.raw;var name:String="R30-"+mode+"-%03d"%tick+".png"
 if img==null or img.is_empty() or img.save_png(out_r21.path_join(name))!=OK:return false
 turn_shots.append({"mode":mode,"tick":tick,"file":name,"size":[img.get_width(),img.get_height()],"camera":str(camera_r21.global_transform),"model":str(candidate.model.global_transform),"pose_digest":bone_digest(),"clock_ms":simulation_climate.clock.game_ms,"weather":{"label":"native monotonic actual history","sample":climate.sample()},"ray_frustum":pre,"owner_mask":mask})
 return true
func run_mode(mode:String)->bool:
 var rows:Array=[];var is_turn:bool=mode=="authored"
 player.set_orientation(turn_start_yaw,turn_start_pitch);candidate.model.position=Vector3.ZERO
 candidate.model.global_basis=fixed_model_basis
 candidate.anim.play("R30Turn");candidate.anim.seek(0.,true);candidate.rig.force_update_all_bone_transforms()
 for tick in range(TURN_TICKS+1):
  var heading:float=0.
  if is_turn:
   candidate.anim.seek(float(tick)/60.,true);candidate.rig.force_update_all_bone_transforms()
   heading=authored_heading()
  elif tick>0:heading=PI/2.
  # Real player heading moves once. On animated branch counterrotate the model basis against its parent:
  # the exact source pelvis already turns inside the unchanged model space. Never double yaw.
  player.set_orientation(turn_start_yaw+heading,turn_start_pitch)
  if is_turn:candidate.model.global_basis=fixed_model_basis
  else:candidate.model.global_basis=Basis(Vector3.UP,heading)*fixed_model_basis
  await get_tree().physics_frame
  # Motor updated in the preceding physics tick; keep model attached at zero local translation.
  if is_turn:candidate.model.global_basis=fixed_model_basis
  else:candidate.model.global_basis=Basis(Vector3.UP,heading)*fixed_model_basis
  candidate.rig.force_update_all_bone_transforms()
  var a:float=actual_heading();var contact:Dictionary=foot_rows(tick,mode)
  var row:Dictionary={"tick":tick,"time_s":float(tick)/60.,"clock_ms":simulation_climate.clock.game_ms,"motor_yaw_delta":wrapf(player.rotation.y-turn_start_yaw,-PI,PI),"source_or_snap_heading_rad":heading,"expected_isolated_native_heading_rad":deg_to_rad(float(turn_data.expected_native_source_heading_deg_60hz[tick])) if is_turn else heading,"rendered_heading_rad":a,"heading_error_rad":wrapf(a-heading,-PI,PI),"position":xyz(player.global_position),"position_drift_m":player.global_position.distance_to(turn_start_position),"floor":player.is_on_floor(),"floor_normal":xyz(player.get_floor_normal()),"velocity":xyz(player.velocity),"real_velocity":xyz(player.get_real_velocity()),"motion_state":player.motion_state,"body_origin_drift_m":candidate.model.global_position.distance_to(fixed_model_transform.origin),"double_yaw_basis_error_rad":fixed_model_basis.get_rotation_quaternion().angle_to(candidate.model.global_basis.orthonormalized().get_rotation_quaternion()) if is_turn else 0.,"colliders":r30_colliders(),"contact":contact}
  rows.append(row)
  if tick in [0,35,70,105,140]:
   if not await snap_r30(tick,mode):return false
 turn_rows[mode]=rows;write_r21("turn-ticks.json",turn_rows);write_r21("turn-shots.json",turn_shots);return true
func restore_prior()->bool:
 player.set_orientation(turn_start_yaw,turn_start_pitch)
 candidate.model.transform=prior.model_transform
 if not adapter.mode("R21"):return false
 candidate.anim.play(prior.clip);candidate.anim.seek(prior.phase,true)
 candidate.anim.get_animation_library("").remove_animation("R30Turn")
 for i in range(prior.bones.size()):
  var b:Array=prior.bones[i];candidate.rig.set_bone_pose_position(i,b[0]);candidate.rig.set_bone_pose_rotation(i,b[1]);candidate.rig.set_bone_pose_scale(i,b[2])
 candidate.rig.force_update_all_bone_transforms()
 var exact:bool=(candidate.model.transform==prior.model_transform and bone_digest()==prior.bone_digest and candidate.anim.current_animation==prior.clip and absf(candidate.anim.current_animation_position-prior.phase)<.000001 and adapter.unchanged() and adapter.evidence().original_R21_restored and candidate.travelled==prior.travelled and candidate.phase_seconds==prior.walk_phase)
 candidate.hide();player.human_model.show();candidate.set_physics_process(prior.physics_enabled)
 player.set_pov(true)
 return exact
func run_r21()->void:
 if Engine.physics_ticks_per_second!=60 or not is_equal_approx(Engine.time_scale,1.):fail_r21("exact 60Hz world physics required");return
 if FileAccess.get_sha256(TURN)!=TURN_SHA:fail_r21("R30 exact turn hash mismatch");return
 turn_data=JSON.parse_string(FileAccess.get_file_as_string(RECEIPT_R30))
 if turn_data.turn_sha256!=TURN_SHA or turn_data.rest_vertices.size()!=162 or turn_data.root.size()!=71 or turn_data.expected_native_source_heading_deg_60hz.size()!=141:fail_r21("R30 source receipt");return
 player.set_pov(true);await wait_ticks(12)
 if not await move_r21(home_target(3.9,15.),"source-lawn",false):return
 if not await move_r21(home_target(3.35,11.7),"source-ramp",false):return
 if not await move_r21(home_target(3.35,10.14),"source-deck",false):return
 await wait_ticks(18)
 if not player.is_on_floor() or player.get_floor_normal().y<.98:fail_r21("actual homogeneous deck support required");return
 turn_start_yaw=player.yaw;turn_start_pitch=player.pitch;turn_start_position=player.global_position
 prior={"model_transform":candidate.model.transform,"clip":candidate.anim.current_animation,"phase":candidate.anim.current_animation_position,"bones":bone_state(),"bone_digest":bone_digest(),"travelled":candidate.travelled,"walk_phase":candidate.phase_seconds,"physics_enabled":candidate.is_physics_processing(),"colliders":r30_colliders()}
 candidate.set_physics_process(false)
 if not build_selected():fail_r21("exact original weighted sole mapping");return
 if not adapter.mode("R26-near"):fail_r21("exact R26 review mesh");return
 var lib:AnimationLibrary=candidate.anim.get_animation_library("")
 var anim:=load(TURN) as Animation
 if anim==null or anim.get_track_count()!=81:fail_r21("R30 source animation track count");return
 lib.add_animation("R30Turn",anim);candidate.model.position=Vector3.ZERO;candidate.model.rotation.y=player.human_model.rotation.y+PI
 if candidate.model.global_basis.get_scale().distance_to(Vector3.ONE)>.00001:fail_r21("unexpected avatar root scale");return
 fixed_model_basis=candidate.model.global_basis.orthonormalized();fixed_model_transform=Transform3D(fixed_model_basis,candidate.model.global_position)
 candidate.anim.play("R30Turn");candidate.anim.seek(0.,true);candidate.rig.force_update_all_bone_transforms();first_pelvis=pelvis_model_basis()
 # No live-climate jump or clock rewind. Real historical clock advances monotonically
 # over both physical runs and is paused only with the whole scene for native raster ownership.
 player.set_pov(false);player.human_model.hide();candidate.show()
 if not await choose_clear_camera():fail_r21("R30 real five-pose camera and native owner mask");return
 if not await run_mode("snap"):fail_r21("native snap comparator capture");return
 player.set_orientation(turn_start_yaw,turn_start_pitch);candidate.model.global_basis=fixed_model_basis
 if not await run_mode("authored"):fail_r21("actual authored turn raster");return
 if not restore_prior():fail_r21("prior R21 rig/clip exact restoration");return
 write_r21("turn-proof.json",{"actual_world":true,"native_raster":true,"camera_preflight":camera_preflight,"manual_clock_change":false,"protected_base":"56b244f1e1b595c797024634b1ff48f5e041d8f6","R26_near_exact_review_mesh":true,"snap_comparator":"same R26 source first-pose, actual existing set_orientation snap once, no captured animation claim","motor":"actual preserved EstatePlayer; stationary deck, no input, no collider changes","same_camera":turn_shots.all(func(x):return x.camera==turn_shots[0].camera),"mapped_sole_count":selected.size(),"native_rest_match_mm":selected_rest_max*1000.,"original_appearance_and_clip_restored":true,"restored_adapter":adapter.evidence(),"prior_colliders":prior.colliders,"restored_colliders":r30_colliders(),"route":route_r21,"shots":turn_shots,"source_turn_sha256":TURN_SHA,"visual_acceptance":false,"physical_slope_acceptance":false,"walk_transition_acceptance":false,"production_install":false})
 print("R30_ACTUAL_TURN_WORLD_DIAGNOSTIC_COMPLETE ",turn_rows.snap.size()," snap ticks / ",turn_rows.authored.size()," authored ticks and ",turn_shots.size()," native rasters")
 get_tree().quit()
