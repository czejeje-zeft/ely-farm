extends "res://estate_player_a79.gd"
# A87 isolated world-horizontal foot support. Measured actual A28 shoe/clip
# contact windows from source-contact-phase.json. No collision/body movement
# changes; no claim of full terrain/sole contact or load-bearing IK yet.
const WINDOWS = {"Walk":{"L":Vector2(0.,.50968),"R":Vector2(.53548,.94839)},"Jog":{"L":Vector2(0.,.19231),"R":Vector2(.42308,.66346)}}
var feet:Dictionary={}
var plant_clip:String=""
var plant_phase:float=0.
var plant_facing:Vector3=Vector3.ZERO
var plant_initialized:bool=false
var plant_max_correction:float=0.
var plant_max_error:float=0.
var plant_breaks:int=0
var plant_samples:int=0
var plant_enabled:bool=true

func _ready()->void:
 super._ready()
 # Actual source Jog backward-foot travel median 5.0–5.3m/s. Physical speed
 # remains 3.4m/s; match clip rate to actual movement before applying lock.
 jog_motion_reference=5.1

func reset_plant()->void:
 for side in ["L","R"]:
  feet[side]={"active":false,"blocked":false,"anchor":Vector3.ZERO,"weight":0.,"age":0.,"error_m":0.,"correction_m":0.,"stance":false}
 plant_clip=""
 plant_initialized=false

func phase_weight(clip:String,side:String,phase:float)->float:
 if not WINDOWS.has(clip):return 0.
 var w:Vector2=WINDOWS[clip][side]
 if phase<w.x or phase>w.y:return 0.
 var fade:float=.040 if clip=="Walk" else .028
 return smoothstep(w.x,w.x+fade,phase)*(1.-smoothstep(w.y-fade,w.y,phase))

func apply_foot_target(rig:Skeleton3D,side:String,goal:Vector3)->float:
 var iu:=rig.find_bone("upperleg01."+side);var il:=rig.find_bone("lowerleg01."+side);var iw:=rig.find_bone("foot."+side)
 assert(iu>=0 and il>=0 and iw>=0)
 var hip:Vector3=rig.get_bone_global_pose(iu).origin;var knee:Vector3=rig.get_bone_global_pose(il).origin;var ankle:Vector3=rig.get_bone_global_pose(iw).origin
 var foot_rotation:Basis=rig.get_bone_global_pose(iw).basis.orthonormalized()
 var l1:float=hip.distance_to(knee);var l2:float=knee.distance_to(ankle)
 var target:Vector3=rig.to_local(goal);var direction:Vector3=target-hip
 if direction.length()<.005:return 0.
 var dist:float=clampf(direction.length(),absf(l1-l2)+.006,l1+l2-.006);direction=direction.normalized();target=hip+direction*dist
 var along:float=(l1*l1-l2*l2+dist*dist)/(2.*dist);var bend:float=sqrt(maxf(0.,l1*l1-along*along))
 # Source pose knee plane remains guiding pole; fallback is actual model
 # forward direction, not a new arbitrary bent-leg animation.
 var pole:Vector3=knee-hip;pole-=direction*pole.dot(direction)
 if pole.length()<.002:
  pole=rig.global_transform.basis.orthonormalized().inverse()*(-human_model.global_transform.basis.z.normalized());pole-=direction*pole.dot(direction)
 if pole.length()<.002:return 0.
 var knee_goal:Vector3=hip+direction*along+pole.normalized()*bend
 grip_rotate_bone_toward(rig,iu,knee-hip,knee_goal-hip,1.)
 knee=rig.get_bone_global_pose(il).origin;ankle=rig.get_bone_global_pose(iw).origin
 grip_rotate_bone_toward(rig,il,ankle-knee,target-knee,1.)
 var parent_basis:Basis=rig.get_bone_global_pose(rig.get_bone_parent(iw)).basis.orthonormalized()
 rig.set_bone_pose_rotation(iw,(parent_basis.inverse()*foot_rotation).get_rotation_quaternion().normalized())
 rig.force_update_bone_child_transform(iw)
 return rig.to_global(rig.get_bone_global_pose(iw).origin).distance_to(goal)

func apply_plant(delta:float)->void:
 if feet.is_empty():reset_plant()
 if not plant_enabled or not control_enabled or not human_candidate or not is_on_floor() or not WINDOWS.has(motion_state) or not is_instance_valid(human_animator):
  if plant_initialized:reset_plant()
  return
 if human_animator.current_animation!=motion_state or human_animator.current_animation_length<.01:
  reset_plant();return
 var v:=get_real_velocity();var speed:=Vector2(v.x,v.z).length()
 if speed<.23:reset_plant();return
 var rigs:=human_model.find_children("*","Skeleton3D",true,false)
 if rigs.size()!=1:reset_plant();return
 var rig:=rigs[0] as Skeleton3D
 var clip:String=motion_state;var phase:float=fposmod(human_animator.current_animation_position/human_animator.current_animation_length,1.)
 var facing:Vector3=-human_model.global_transform.basis.z;facing.y=0.;facing=facing.normalized()
 if not plant_initialized or plant_clip!=clip or (plant_facing.length()>.1 and facing.angle_to(plant_facing)>deg_to_rad(7.)):
  reset_plant();plant_clip=clip;plant_initialized=true
 plant_facing=facing
 # Fast real turns may invalidate a planted horizontal foot target. Avoid
 # dragging a planted leg through the other one during directional change.
 var turn:float=0. if plant_phase==phase else absf(phase-plant_phase)
 if turn>.5 and phase>plant_phase:
  reset_plant();plant_clip=clip;plant_initialized=true
 plant_phase=phase
 for side in ["L","R"]:
  var state:Dictionary=feet[side]
  var w:float=phase_weight(clip,side,phase)
  var bounds:Vector2=WINDOWS[clip][side]
  var stance:bool=phase>=bounds.x and phase<=bounds.y
  state.stance=stance;state.weight=w;state.error_m=0.;state.correction_m=0.
  if not stance:
   state.active=false;state.blocked=false;state.age=0.;continue
  if state.blocked:continue
  var iw:=rig.find_bone("foot."+side);var ankle:=rig.to_global(rig.get_bone_global_pose(iw).origin)
  if not state.active:
   state.anchor=ankle;state.active=true;state.age=0.
  state.age=float(state.age)+delta
  var anchor:Vector3=state.anchor;var target:=Vector3(anchor.x,ankle.y,anchor.z)
  var correction:Vector3=target-ankle
  var max_correction:float=.19 if clip=="Walk" else .23
  if correction.length()>max_correction or state.age>(.74 if clip=="Walk" else .33):
   state.blocked=true;state.active=false;plant_breaks+=1;continue
  # Only horizontal support correction; actual source vertical heel/toe
  # movement retained. Continuous fade at touchdown and lift-off.
  var desired:Vector3=ankle+correction*w
  var error:float=apply_foot_target(rig,side,desired)
  state.correction_m=correction.length()*w;state.error_m=error
  plant_max_correction=maxf(plant_max_correction,state.correction_m);plant_max_error=maxf(plant_max_error,error)
  if w>.90:plant_samples+=1
 rig.force_update_all_bone_transforms()

func _process(delta:float)->void:
 if is_instance_valid(human_animator) and control_enabled:
  # Update actual source animation once, then exact can grip and foot support.
  # A79 already advances when equipped; don't advance it twice.
  human_animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  if not grip_active:human_animator.advance(delta)
 super._process(delta)
 apply_plant(delta)

func plant_metrics()->Dictionary:
 return {"clip":plant_clip,"phase":plant_phase,"left":feet.get("L",{}),"right":feet.get("R",{}),"max_correction_m":plant_max_correction,"max_target_error_m":plant_max_error,"breaks":plant_breaks,"samples":plant_samples}
