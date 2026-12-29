extends "res://seating_motion_a112.gd"
## A112 R5 independent paired chair/actor scoot. Existing actual seat source,
## original chair/collider and physical actor retained. Three .15m scoot
## phases with alternating source foot trajectories/actual two-bone IK.
const SOLE_PROFILE=preload("res://avatar_a90_sole_profile.gd")
const SCOOT_M:float=.45
const SCOOT_TIME:float=2.40
var sweep_pair:Callable
var moved_pair:Callable
var scoot_direction:Vector3
var scoot_start:Vector3
var scoot_actor_start:Vector3
var scoot_goal:float=0.
var scoot_progress:float=0.
var scoot_distance_actual:float=0.
var scoot_back:bool=false
var scoot_offset:float=0.
var feet_start:Dictionary={}
var sole_profile:=SOLE_PROFILE.new()
var scoot_ticks:int=0
var scoot_foot_errors:Array=[]
var scoot_min_sole_gap:float=1.
var scoot_max_pair_error:float=0.
var scoot_collision_count:int=0
var scoot_foot_air_samples:int=0
var scoop_blocked:String=""
signal scoot_ready
signal scoot_rejected(reason:String)
func configure_scoot(check:Callable,moved:Callable)->void:
 sweep_pair=check;moved_pair=moved
func start_scoot(distance:float,back:bool=false)->bool:
 if state!="seated" or not sweep_pair.is_valid() or not moved_pair.is_valid() or absf(distance)<.04 or absf(distance)>SCOOT_M+.001:return false
 scoot_direction=front*signf(distance);scoot_goal=absf(distance);scoot_start=chair.global_position;scoot_actor_start=actor.global_position
 # Reserve a real collision-free paired path; only the already intentional
 # actor-to-chair exception is omitted from chair's own sweep.
 var clear:bool=sweep_pair.call(scoot_start+scoot_direction*scoot_goal);var probe:=KinematicCollision3D.new();var actor_block:bool=actor.test_move(actor.global_transform,scoot_direction*scoot_goal,probe,.001,false)
 if not clear or actor_block:
  print("A112R5_PREFLIGHT clear_chair ",clear," actor_block ",actor_block," collider ",probe.get_collider() if actor_block else null," normal ",probe.get_normal() if actor_block else Vector3.ZERO)
  scoop_blocked="paired physical chair/actor path obstructed";return false
 rig.force_update_all_bone_transforms();feet_start.clear()
 for side in ["L","R"]:
  var foot:=rig.find_bone("foot."+side);assert(foot>=0);feet_start[side]=rig.to_global(rig.get_bone_global_pose(foot).origin)
 assert(sole_profile.initialize(rig));scoot_progress=0.;scoot_distance_actual=0.;scoot_back=back;state="scoot_out" if back else "scoot_in";return true
func turn_bone(i:int,current:Vector3,wanted:Vector3)->void:
 if current.length()<.00001 or wanted.length()<.00001:return
 var desired:=Basis(Quaternion(current.normalized(),wanted.normalized()))*rig.get_bone_global_pose(i).basis.orthonormalized()
 var parent:=rig.get_bone_parent(i);var pb:=Basis.IDENTITY if parent<0 else rig.get_bone_global_pose(parent).basis.orthonormalized()
 rig.set_bone_pose_rotation(i,(pb.inverse()*desired).get_rotation_quaternion().normalized());rig.force_update_bone_child_transform(i)
func solve_foot(side:String,world:Vector3)->float:
 var up:=rig.find_bone("upperleg01."+side);var low:=rig.find_bone("lowerleg01."+side);var foot:=rig.find_bone("foot."+side)
 assert(up>=0 and low>=0 and foot>=0)
 var a:=rig.get_bone_global_pose(up).origin;var b:=rig.get_bone_global_pose(low).origin;var c:=rig.get_bone_global_pose(foot).origin
 var rest_orientation:=rig.get_bone_global_pose(foot).basis.orthonormalized()
 var l1:=a.distance_to(b);var l2:=b.distance_to(c);var goal:=rig.to_local(world);var direction:Vector3=(goal-a).normalized()
 var d:=clampf(a.distance_to(goal),absf(l1-l2)+.004,l1+l2-.004);var target:Vector3=a+direction*d
 var along:float=(l1*l1-l2*l2+d*d)/(2.*d);var bend:float=sqrt(maxf(0.,l1*l1-along*along))
 var pole:=b-a;pole=(pole-direction*pole.dot(direction)).normalized()
 if pole.length()<.01:return INF
 var knee:=a+direction*along+pole*bend
 turn_bone(up,b-a,knee-a)
 b=rig.get_bone_global_pose(low).origin;c=rig.get_bone_global_pose(foot).origin;turn_bone(low,c-b,target-b)
 var parent:=rig.get_bone_parent(foot);var pb:=rig.get_bone_global_pose(parent).basis.orthonormalized()
 rig.set_bone_pose_rotation(foot,(pb.inverse()*rest_orientation).get_rotation_quaternion().normalized());rig.force_update_bone_child_transform(foot)
 return rig.to_global(rig.get_bone_global_pose(foot).origin).distance_to(world)
func actual_feet(phase:float,index:int,step:float)->void:
 for side in ["L","R"]:
  var a:float=.02 if side=="L" else .52;var b:float=.48 if side=="L" else .98
  var walk:=clampf((phase-a)/(b-a),0.,1.)
  var lift:=sin(PI*walk)*.028
  if lift>.001:scoot_foot_air_samples+=1
  var origin:Vector3=feet_start[side];var world:=origin+scoot_direction*(float(index)+smoothstep(0.,1.,walk))*step+Vector3.UP*lift
  var error:=solve_foot(side,world);scoot_foot_errors.append(error)
  # Actual weighted shoe mesh sample and live real floor, excluding only the
  # intended actor/chair/interaction target bodies from the short floor probe.
  if scoot_ticks%3==0:
   var low:float=INF
   for p in sole_profile.points(side,true):low=minf(low,float(p.position.y))
   var exclusions:Array[RID]=[actor.get_rid(),chair.get_rid()]
   for t in exception_targets:exclusions.append(t.get_rid())
   var q:=PhysicsRayQueryParameters3D.create(world+Vector3.UP*.14,world-Vector3.UP*.25,1,exclusions)
   var hit:=actor.get_world_3d().direct_space_state.intersect_ray(q)
   if not hit.is_empty() and hit.normal.y>.8:scoot_min_sole_gap=minf(scoot_min_sole_gap,low-float(hit.position.y))
func progress_pair(dt:float)->bool:
 scoot_progress=minf(SCOOT_TIME,scoot_progress+dt);var k:=scoot_progress/SCOOT_TIME*3.;var index:=mini(2,floori(k));var phase:=clampf(k-float(index),0.,1.)
 var step:=scoot_goal/3.;var target:=step*(float(index)+smoothstep(.23,.77,phase));var wanted:float=maxf(0.,target-scoot_distance_actual)
 if wanted>.00005:
  var motion_delta:=scoot_direction*wanted
  if not sweep_pair.call(chair.global_position+motion_delta) or actor.test_move(actor.global_transform,motion_delta,null,.001,false):
   scoop_blocked="actual paired sweep blocked during motion";return false
  var before:=actor.global_position;actor.velocity=motion_delta/maxf(.0001,dt)+Vector3.DOWN*.15;actor.move_and_slide()
  var displacement:=actor.global_position-before;var moved:float=displacement.dot(scoot_direction)
  for i in range(actor.get_slide_collision_count()):
   if actor.get_slide_collision(i).get_normal().y<.55:scoot_collision_count+=1
  if moved<-.0001 or moved>wanted+.002 or (displacement-scoot_direction*moved-Vector3.UP*displacement.y).length()>.003:
   scoop_blocked="actual actor and chair motion diverged";return false
  chair.global_position+=scoot_direction*maxf(0.,moved);scoot_distance_actual+=maxf(0.,moved);moved_pair.call(maxf(0.,moved))
  scoot_max_pair_error=maxf(scoot_max_pair_error,absf((actor.global_position-scoot_actor_start).dot(scoot_direction)-(chair.global_position-scoot_start).dot(scoot_direction)))
  max_step_m=maxf(max_step_m,displacement.length());travel_m+=displacement.length()
 actor.velocity=Vector3.ZERO;scoot_ticks+=1;advance_source(dt);actual_feet(phase,index,step);update_eye_position(dt)
 if scoot_progress>=SCOOT_TIME:
  if absf(scoot_distance_actual-scoot_goal)>.006:scoop_blocked="actual paired scoot incomplete";return false
  scoot_offset+=(-scoot_distance_actual if scoot_back else scoot_distance_actual);state="seated"
  if scoot_back:super.request_stand()
  else:scoot_ready.emit()
 return true
func request_stand()->bool:
 if state!="seated":return false
 if scoot_offset>.02:
  if start_scoot(-scoot_offset,true):return true
  scoot_rejected.emit(scoop_blocked);return false
 return super.request_stand()
func _physics_process(dt:float)->void:
 if state in ["scoot_in","scoot_out"]:
  if not progress_pair(dt):
   # Preserve source chair/actor alignment instead of teleporting or removing
   # collisions. Candidate reports the failure; strict route must not PASS.
   scoot_offset+=(-scoot_distance_actual if scoot_back else scoot_distance_actual);state="seated";actor.velocity=Vector3.ZERO;scoot_rejected.emit(scoop_blocked)
  return
 super._physics_process(dt)
func metrics()->Dictionary:
 var out:=super.metrics();var errors:=scoot_foot_errors.duplicate();errors.sort()
 out["paired_scoot"]={"actual_offset_m":scoot_offset,"actual_motion_ticks":scoot_ticks,"actual_pair_error_max_m":scoot_max_pair_error,"actual_nonfloor_collision_count":scoot_collision_count,"actual_source_foot_IK_max_error_m":errors.back() if not errors.is_empty() else INF,"actual_source_foot_IK_p95_m":errors[mini(errors.size()-1,floori(float(errors.size())*.95))] if not errors.is_empty() else INF,"actual_weighted_sole_min_gap_m":scoot_min_sole_gap,"actual_lifted_foot_samples":scoot_foot_air_samples,"last_blocked":scoop_blocked}
 return out
