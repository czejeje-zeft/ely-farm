extends "res://estate_r30_turn_world_qa.gd"
## R31: exact review-only two-phase bridge preflight. No new accepted motion.
const GATE=preload("res://r31_transition_gate.gd")
const BRIDGE_TICKS=12
var route_rows:Array=[]
var bridge_rows:Array=[]
var witness_rows:Array=[]
var trial:int=0
var frame_begin:int=0
var camera_offset:Vector3
var camera_aim:Vector3
var view_fov:float
var baseline_identity:Array=[]
func a33_path()->String:return "user://ely-r31-transition-qa-save.json"
func settings_path()->String:return "user://ely-r31-transition-qa-settings.json"
func control_path()->String:return "user://ely-r31-transition-qa-controls.json"

func collider_identity()->Array:
 var identity:Array=[]
 for row in r30_colliders():identity.append([row.path,row.shape,row.disabled,row.local_transform])
 return identity

func homogeneous_route(start:Vector3,direction:Vector3,distance:float)->bool:
 var tr:Transform3D=player.global_transform;tr.origin=start
 if player.test_move(tr,direction*distance):return false
 for step in range(0,ceili(distance/.25)+1):
  var p:Vector3=start+direction*minf(float(step)*.25,distance)
  var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.6,p-Vector3.UP*.6,1,[player.get_rid()])
  var hit:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(q)
  if hit.is_empty() or (hit.normal as Vector3).y<.98 or absf((hit.position as Vector3).y-start.y)>.12:return false
 return true

func pose_row(label:String,anchors:Dictionary)->Dictionary:
 var ids:Array[RID]=[player.get_rid()]
 var c:Dictionary=GATE.contact_gate(GATE.sole_samples(candidate.rig,selected,player.get_world_3d(),ids),anchors)
 var row:Dictionary={"trial":trial,"label":label,"physics_frame":Engine.get_physics_frames(),"movie_frame":Engine.get_process_frames(),"clock_ms":simulation_climate.clock.game_ms,"position":xyz(player.global_position),"velocity":xyz(player.get_real_velocity()),"motor_yaw":player.yaw,"source_state":player.motion_state,"candidate_clip":candidate.anim.current_animation,"candidate_phase":candidate.anim.current_animation_position,"pose_digest":bone_digest(),"contact":c,"same_colliders":collider_identity()==baseline_identity}
 route_rows.append(row)
 return row

func preflight_bridge(label:String,a:Dictionary,b:Dictionary)->bool:
 var rows:Array=[];var anchors:Dictionary={};var failed:bool=false
 var ids:Array[RID]=[player.get_rid()]
 for tick in range(BRIDGE_TICKS+1):
  var u:float=smoothstep(0.,1.,float(tick)/float(BRIDGE_TICKS))
  GATE.blend(candidate.rig,candidate.model,a,b,u)
  var c:Dictionary=GATE.contact_gate(GATE.sole_samples(candidate.rig,selected,player.get_world_3d(),ids),anchors)
  failed=failed or not c.ok;rows.append({"tick":tick,"contact":c})
 GATE.blend(candidate.rig,candidate.model,a,a,0.)
 bridge_rows.append({"trial":trial,"label":label,"pass":not failed,"ticks":rows})
 write_r21("r31-bridge-preflight.json",bridge_rows)
 return not failed

func camera_follow()->void:
 camera_r21.global_position=player.global_position+camera_offset
 camera_r21.look_at(player.global_position+camera_aim)
 camera_r21.fov=view_fov;camera_r21.make_current()

func choose_r31_view(geometries:Array)->bool:
 var attempts:Array=[];var start:Vector3=player.global_position
 camera_r21.keep_aspect=Camera3D.KEEP_HEIGHT
 var aim:=Vector3.ZERO
 for geo in geometries:aim+=geo.bounds.get_center()-start
 aim/=float(geometries.size())
 for radius in [2.65,2.95,3.25]:
  for deg in [135.,90.,180.,225.,270.,45.,315.,0.]:
   var v:Vector3=Basis(Vector3.UP,deg_to_rad(deg))*Vector3.BACK*radius+Vector3.UP*1.08
   camera_r21.global_position=start+v;camera_r21.look_at(start+aim);camera_r21.make_current()
   var f:float=GATE.required_vertical_fov(camera_r21,geometries,Vector2(1280,720))
   if f<0.:continue
   camera_r21.fov=f
   var checks:Array=[]
   for geo in geometries:checks.append(projection_and_rays(geo))
   var pass_all:bool=checks.all(func(x):return bool(x.ok))
   attempts.append({"offset":xyz(v),"fov":f,"five_pose_checks":checks,"pass":pass_all})
   if pass_all:
    camera_offset=v;camera_aim=aim;view_fov=f
    write_r21("r31-camera-preflight-%d.json"%trial,attempts)
    return true
 write_r21("r31-camera-preflight-%d.json"%trial,attempts)
 return false

func source_witness(label:String)->bool:
 camera_follow()
 var geo:Dictionary=visual_geometry();var c:Dictionary=projection_and_rays(geo)
 if not c.ok:return false
 var result:Dictionary=await visible_native_mask(c.projection)
 var filename:String="r31-trial%d-%s.png"%[trial,label]
 var image:Image=result.raw
 if image==null or image.is_empty() or image.get_size()!=Vector2i(1280,720) or image.save_png(out_r21.path_join(filename))!=OK:return false
 witness_rows.append({"trial":trial,"label":label,"file":filename,"check":result.check,"actual_skinned_vertices":geo.skinned_vertices,"projection":c.projection})
 write_r21("r31-owner-witness.json",witness_rows)
 return bool(result.check.ok)

func walk_to_phase(phase:float,direction:Vector3)->bool:
 player.set_orientation(atan2(-direction.x,-direction.z),-.055)
 candidate.previous=player.global_position
 candidate.anim.play("Walk");candidate.set_physics_process(true)
 var base:float=candidate.travelled;var p:Vector3=player.global_position
 if not homogeneous_route(p,direction,3.8):return false
 Input.action_press("forward")
 for i in range(220):
  await get_tree().physics_frame
  if candidate.valid_walk and candidate.travelled-base>=1.4 and absf(candidate.phase_seconds-phase)<.055:
   Input.action_release("forward")
   for j in range(12):
    await get_tree().physics_frame
    if player.get_real_velocity().length()<.03 and not candidate.valid_walk:
     candidate.set_physics_process(false);return true
   return false
 Input.action_release("forward");return false

func run_r21()->void:
 if Engine.physics_ticks_per_second!=60 or not is_equal_approx(Engine.time_scale,1.):fail_r21("R31 exact 60Hz original motor required");return
 if FileAccess.get_sha256(TURN)!=TURN_SHA:fail_r21("R31 exact source turn hash");return
 turn_data=JSON.parse_string(FileAccess.get_file_as_string(RECEIPT_R30))
 if turn_data.rest_vertices.size()!=162:fail_r21("R31 exact source sole receipt");return
 player.set_pov(true);await wait_ticks(12)
 if not await move_r21(home_target(3.9,15.),"R31 real lawn approach",false):return
 baseline_identity=collider_identity()
 if not adapter.mode("R26-near") or not build_selected():fail_r21("R31 exact original review skin");return
 var lib:AnimationLibrary=candidate.anim.get_animation_library("")
 var anim:=load(TURN) as Animation
 if anim==null or anim.get_track_count()!=81:fail_r21("R31 exact source track count");return
 lib.add_animation("R30Turn",anim)
 var all_pass:bool=true;var measured:Array=[]
 var last_direction:Vector3=(player.global_basis*Vector3.FORWARD);last_direction.y=0.;last_direction=last_direction.normalized()
 for wanted in [.24,.76]:
  trial+=1;candidate.hide();player.human_model.show();player.set_pov(true)
  var direction:=Vector3.ZERO
  # Bounded physical open-lawn search only. No teleport or edge adjustment.
  for angle in [180.,0.,90.,270.,45.,135.,225.,315.]:
   var d:Vector3=Basis(Vector3.UP,deg_to_rad(angle))*last_direction
   if homogeneous_route(player.global_position,d,3.8):direction=d;break
  if direction==Vector3.ZERO:fail_r21("R31 no physically clear lawn walk");return
  last_direction=direction
  var walk_origin:Vector3=player.global_position
  if not await walk_to_phase(wanted,direction):fail_r21("R31 actual phase stop route/clearance");return
  turn_start_position=player.global_position;turn_start_yaw=player.yaw;turn_start_pitch=player.pitch
  var next_dir:Vector3=Basis(Vector3.UP,PI/2.)*direction
  var resume_clear:bool=homogeneous_route(turn_start_position,next_dir,2.)
  var gait_phase:float=candidate.phase_seconds
  var gait:Dictionary=GATE.snapshot(candidate.rig,candidate.model)
  candidate.model.position=Vector3.ZERO;candidate.model.rotation.y=player.human_model.rotation.y+PI
  fixed_model_basis=candidate.model.global_basis.orthonormalized()
  fixed_model_transform=Transform3D(fixed_model_basis,candidate.model.global_position)
  candidate.anim.play("R30Turn");candidate.anim.seek(0.,true);candidate.rig.force_update_all_bone_transforms();first_pelvis=pelvis_model_basis()
  var turn_start:Dictionary=GATE.snapshot(candidate.rig,candidate.model)
  var entry_pass:bool=preflight_bridge("walk-to-turn",gait,turn_start)
  var geometries:Array=[]
  GATE.blend(candidate.rig,candidate.model,gait,gait,0.);geometries.append(visual_geometry())
  GATE.blend(candidate.rig,candidate.model,gait,turn_start,.5);geometries.append(visual_geometry())
  for tick in [0,70,140]:
   candidate.anim.seek(float(tick)/60.,true);candidate.rig.force_update_all_bone_transforms();geometries.append(visual_geometry())
  var turn_end:Dictionary=GATE.snapshot(candidate.rig,candidate.model)
  # Preflight the exact resume gait at turned heading without moving the actual motor.
  candidate.anim.play("Walk");candidate.anim.seek(gait_phase,true);candidate.rig.force_update_all_bone_transforms()
  candidate.model.global_basis=Basis(Vector3.UP,PI/2.)*fixed_model_basis
  candidate.model.position=candidate.model.basis*Vector3(0.,0.,-fposmod(candidate.travelled,candidate.cycle_length))
  var resume:Dictionary=GATE.snapshot(candidate.rig,candidate.model)
  var exit_pass:bool=preflight_bridge("turn-to-walk",turn_end,resume)
  var view_pass:bool=false;var owner_count:int=0
  # An invalid pose bridge is never rendered as "new animation"; retain data only.
  if entry_pass and exit_pass and resume_clear:
   candidate.anim.play("R30Turn");candidate.anim.seek(0.,true)
   GATE.blend(candidate.rig,candidate.model,turn_start,turn_start,0.)
   view_pass=choose_r31_view(geometries)
   if view_pass:
    player.set_pov(false);player.human_model.hide();candidate.show()
    GATE.blend(candidate.rig,candidate.model,gait,gait,0.)
    if await source_witness("gait"):owner_count+=1
    GATE.blend(candidate.rig,candidate.model,gait,turn_start,.5)
    if await source_witness("bridge-mid"):owner_count+=1
    GATE.blend(candidate.rig,candidate.model,turn_start,turn_start,0.)
    for tick in [0,70,140]:
     candidate.anim.seek(float(tick)/60.,true);candidate.rig.force_update_all_bone_transforms()
     if await source_witness("turn-%03d"%tick):owner_count+=1
  candidate.hide();player.human_model.show();player.set_pov(true)
  candidate.anim.play("Walk");candidate.anim.seek(gait_phase,true)
  GATE.blend(candidate.rig,candidate.model,gait,gait,0.)
  var trial_pass:bool=entry_pass and exit_pass and resume_clear and view_pass and owner_count==5 and collider_identity()==baseline_identity
  all_pass=all_pass and trial_pass
  measured.append({"trial":trial,"requested_stop_phase_s":wanted,"measured_last_walk_phase_s":gait_phase,"actual_walk_origin":xyz(walk_origin),"actual_motor_stop":xyz(turn_start_position),"walk_distance_m":walk_origin.distance_to(turn_start_position),"entry_bridge_pass":entry_pass,"exit_bridge_pass":exit_pass,"resume_route_clear":resume_clear,"camera_fit_pass":view_pass,"native_owner_probes":owner_count,"pass":trial_pass,"clock_ms":simulation_climate.clock.game_ms,"same_colliders":collider_identity()==baseline_identity})
  write_r21("r31-phase-preflight.json",measured)
 candidate.hide();player.human_model.show()
 if not adapter.mode("R21"):fail_r21("R31 adapter original restore");return
 lib.remove_animation("R30Turn")
 var distinct:bool=absf(float(measured[0].measured_last_walk_phase_s)-float(measured[1].measured_last_walk_phase_s))>=.20
 write_r21("r31-hold-for-review.json",{"actual_world":true,"two_distinct_actual_stop_phases":distinct,"preflight_pass":all_pass and distinct,"native_owner_probes":witness_rows.size(),"canonical_colliders_unchanged":collider_identity()==baseline_identity,"continuous_motion_verified":false,"visual_acceptance":false,"production_install":false,"must_review_preflight_before_actual_movie":true})
 print("R31_REVIEW_ONLY_TWO_PHASE_PREFLIGHT_COMPLETE; no actual turn or motion acceptance")
 get_tree().quit(0 if all_pass and distinct else 1)
