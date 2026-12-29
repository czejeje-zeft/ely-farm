extends EstatePlayer
# Isolated airborne/landing motion layer on original A28 rig. Collision, input,
# jump velocity, camera, tool inventory and accepted ground clips stay unchanged.
const AIR_BONES: Array[String] = ["root", "spine03", "upperleg01.L", "lowerleg01.L", "foot.L", "upperleg01.R", "lowerleg01.R", "foot.R", "upperarm01.L", "lowerarm01.L", "upperarm01.R", "lowerarm01.R"]
var air_rig: Skeleton3D
var neutral: Dictionary = {}
var air_from: Dictionary = {}
var model_neutral_y: float = 0.0
var idle_floor: float = 0.0
var observed_ground: bool = false
var in_air: bool = false
var air_s: float = 0.0
var landing_s: float = 0.0
var landing_length: float = 0.20
var air_started_up: bool = false
var prev_air_y: float = 0.0
var landing_force: float = 1.0
var air_phase: String = ""
var a77_skeleton_valid: bool = false
var touch_jump_requested: bool = false

# A mobile HUD button can call this without holding a keyboard key or
# accidentally leaving the jump action pressed. Existing Space path is unchanged.
func queue_touch_jump() -> void:
 if input_available():
  touch_jump_requested = true

func clear_transient_input(release_actions:bool=false) -> void:
 super.clear_transient_input(release_actions)
 touch_jump_requested = false

func _physics_process(delta:float) -> void:
 var synthesize: bool = touch_jump_requested and input_available() and raw_input_edge_available() and not Input.is_action_pressed("jump")
 if not input_available() or raw_input_edge_available():touch_jump_requested = false
 if synthesize:
  Input.action_press("jump")
 super._physics_process(delta)
 if synthesize:
  Input.action_release("jump")

func ensure_a77() -> bool:
 if a77_skeleton_valid:
  return true
 if not is_instance_valid(human_model) or not is_instance_valid(human_animator):
  return false
 var rigs := human_model.find_children("*", "Skeleton3D", true, false)
 if rigs.size() != 1:
  return false
 air_rig = rigs[0] as Skeleton3D
 for name in AIR_BONES:
  if air_rig.find_bone(name) < 0:
   return false
 # Sample the actual accepted A28 idle, not arbitrary glTF rest/T pose.
 human_animator.play("Idle")
 human_animator.seek(0.16, true)
 human_animator.advance(0.0)
 air_rig.force_update_all_bone_transforms()
 for name in AIR_BONES:
  var i: int = air_rig.find_bone(name)
  neutral[name] = air_rig.get_bone_pose_rotation(i)
 model_neutral_y = human_model.position.y
 idle_floor = ankle_height()
 a77_skeleton_valid = true
 return true

func ankle_height() -> float:
 var l := air_rig.to_global(air_rig.get_bone_global_pose(air_rig.find_bone("foot.L")).origin)
 var r := air_rig.to_global(air_rig.get_bone_global_pose(air_rig.find_bone("foot.R")).origin)
 return minf(l.y, r.y) - global_position.y

func note_phase(tag:String) -> void:
 if air_phase == tag:
  return
 air_phase = tag
 motion_state = tag
 motion_transitions.append(tag)
 if motion_transitions.size() > 100:
  motion_transitions.pop_front()

func begin_air(vy:float) -> void:
 in_air = true
 air_s = 0.0
 air_started_up = vy > 0.6
 landing_s = 0.0
 action_remaining = 0.0
 human_animator.pause()
 air_from.clear()
 for name in AIR_BONES:
  air_from[name] = air_rig.get_bone_pose_rotation(air_rig.find_bone(name))

# World-pitch axis relative to actual avatar, expressed in each bone parent's
# frame. This works with the source rig's non-identical left/right rest axes.
func set_pitch(name:String, angle_deg:float, from_blend:float) -> void:
 var i: int = air_rig.find_bone(name)
 var parent: int = air_rig.get_bone_parent(i)
 var axis_in_rig: Vector3 = (air_rig.global_transform.basis.orthonormalized().inverse() * human_model.global_transform.basis.orthonormalized().x).normalized()
 var axis: Vector3 = axis_in_rig
 if parent >= 0:
  axis = (air_rig.get_bone_global_pose(parent).basis.orthonormalized().inverse() * axis_in_rig).normalized()
 var neutral_rotation: Quaternion = neutral[name]
 var target: Quaternion = (Quaternion(axis, deg_to_rad(angle_deg)) * neutral_rotation).normalized()
 var start: Quaternion = air_from.get(name, neutral_rotation)
 air_rig.set_bone_pose_rotation(i, start.slerp(target, clampf(from_blend, 0.0, 1.0)).normalized())
 # Parent pitch changes the local frame of its children; update before the next joint.
 air_rig.force_update_bone_child_transform(i)

func apply_pose(thigh:float, knee:float, foot:float, torso:float, arm:float, elbow:float, asym:float, blend:float, ground:bool) -> void:
 human_model.position.y = model_neutral_y
 # Keep pelvis/root in accepted position; the crouch is geometric knee/hip flex.
 set_pitch("spine03", torso, blend)
 set_pitch("upperleg01.L", thigh + asym, blend)
 set_pitch("lowerleg01.L", knee - asym * .55, blend)
 set_pitch("foot.L", foot, blend)
 set_pitch("upperleg01.R", thigh - asym, blend)
 set_pitch("lowerleg01.R", knee + asym * .55, blend)
 set_pitch("foot.R", foot, blend)
 # Wrist attachment is unchanged. When holding equipment, leave a stable
 # grounded hand pose instead of inventing extra arm swing or grip IK.
 if inventory == null or inventory.equipped.is_empty():
  set_pitch("upperarm01.L", arm - asym * .35, blend)
  set_pitch("lowerarm01.L", elbow, blend)
  set_pitch("upperarm01.R", arm + asym * .35, blend)
  set_pitch("lowerarm01.R", elbow, blend)
 air_rig.force_update_all_bone_transforms()
 if ground:
  # Visual mesh only; support ankle height is maintained as knees flex.
  human_model.position.y -= clampf(ankle_height() - idle_floor, -.015, .18)

func finish_a77() -> void:
 in_air = false
 air_s = 0.0
 landing_s = 0.0
 air_phase = ""
 human_model.position.y = model_neutral_y
 human_animator.stop(true)
 human_animator.speed_scale = 1.0
 # Preserve the last physical pose until the accepted locomotion clip blends in.
 motion_state = "A77Return"

func update_human_motion(delta:float) -> void:
 if not ensure_a77():
  super.update_human_motion(delta)
  return
 var actual := get_real_velocity()
 var planar := Vector3(actual.x, 0.0, actual.z)
 var speed: float = planar.length()
 var grounded: bool = is_on_floor()
 if not observed_ground:
  if grounded:
   observed_ground = true
  super.update_human_motion(delta)
  return

 if not grounded:
  if not in_air:
   begin_air(actual.y)
  air_s += delta
  prev_air_y = actual.y
  var blend: float = smoothstep(0.0, .11, air_s)
  if speed > .12:
   var local: Vector3 = global_transform.basis.inverse() * planar
   human_model.rotation.y = lerp_angle(human_model.rotation.y, atan2(-local.x, -local.z), minf(delta * 12.0, 1.0))
  var tuck: float
  if air_started_up:
   # A continuous velocity-based arc: extension at takeoff, tucked around
   # apex, legs extend toward impact. No animation drives physical trajectory.
   tuck = clampf(1.0 - absf(actual.y) / 4.1, 0.0, 1.0)
  else:
   tuck = .28 * (1.0 - smoothstep(1.0, 5.0, -actual.y))
  var asym: float = clampf(speed / 3.4, 0.0, 1.0) * 7.0
  apply_pose(6.0 + 28.0 * tuck, -10.0 - 47.0 * tuck, 4.0 + 12.0 * tuck, -3.0 - 8.0 * tuck, 9.0 + 25.0 * tuck, 12.0 + 27.0 * tuck, asym, blend, false)
  note_phase("A77Ascend" if actual.y > .15 else ("A77Apex" if absf(actual.y) <= .15 else "A77Descend"))
  return

 if in_air:
  in_air = false
  if air_s >= .12:
   landing_length = .16 if speed > .9 else .23
   landing_s = .0001
   landing_force = clampf(absf(prev_air_y) / 4.0, .35, 1.0)
   air_from.clear()
   for name in AIR_BONES:
    air_from[name] = air_rig.get_bone_pose_rotation(air_rig.find_bone(name))
  else:
   finish_a77()
 if landing_s > 0.0:
  landing_s += delta
  var t: float = clampf(landing_s / landing_length, 0.0, 1.0)
  var sink: float = sin(PI * t) * landing_force
  if t < 1.0:
   apply_pose(24.0 * sink, -49.0 * sink, 25.0 * sink, -10.0 * sink, 18.0 * sink, 16.0 * sink, 0.0, smoothstep(0.0, .45, t), true)
   note_phase("A77Land")
   return
  finish_a77()
 super.update_human_motion(delta)
