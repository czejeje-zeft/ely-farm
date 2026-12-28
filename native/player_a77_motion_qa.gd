extends Node3D
# Actual world input-driven regression; only the small avatar asset lab is
# loaded, not the estate. A/B changes animation logic, not jump physics.
const PlayerA77 = preload("res://estate_player_a77.gd")
const HUMAN = "res://assets/generated/human-a28/farmer-a28-eco.glb"
var output: String
var camera: Camera3D
var evidence: Array = []
var render_capture: bool

func _ready() -> void:
 output = ProjectSettings.globalize_path("res://../qa/quality/M6/player-a77/"+("headless" if DisplayServer.get_name() == "headless" else "compatibility"))
 DirAccess.make_dir_recursive_absolute(output)
 render_capture = DisplayServer.get_name() != "headless" and "--a77-images" in OS.get_cmdline_user_args()
 var env := WorldEnvironment.new()
 env.environment = Environment.new()
 env.environment.background_mode = Environment.BG_COLOR
 env.environment.background_color = Color("#7f9698")
 env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color = Color("#ebeadf")
 env.environment.ambient_light_energy = .42
 add_child(env)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-44.0, -42.0, 0.0)
 sun.light_color = Color("#fff0d9")
 sun.light_energy = .9
 sun.shadow_enabled = true
 sun.directional_shadow_max_distance = 16.0
 add_child(sun)
 block(Vector3(35.0, .3, 35.0), Vector3(0., -.15, 0.), Color("#777566"))
 # Raised ledge, exact top at .40 m. Fall off its front with normal input.
 block(Vector3(3., .4, 2.), Vector3(8., .2, 0.), Color("#8e8a83"))
 camera = Camera3D.new()
 camera.fov = 45.
 camera.near = .04
 camera.far = 70.
 add_child(camera)
 call_deferred("run")

func block(size: Vector3, pos: Vector3, color: Color) -> void:
 var body := StaticBody3D.new()
 body.position = pos
 body.collision_layer = 1
 var col := CollisionShape3D.new()
 var box := BoxShape3D.new()
 box.size = size
 col.shape = box
 body.add_child(col)
 var mi := MeshInstance3D.new()
 var mesh := BoxMesh.new()
 mesh.size = size
 mi.mesh = mesh
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 mat.roughness = .82
 mi.material_override = mat
 body.add_child(mi)
 add_child(body)

func get_rig(p: EstatePlayer) -> Skeleton3D:
 return p.human_model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D

func sample_pose(p: EstatePlayer, rig: Skeleton3D, knee0: Quaternion) -> Dictionary:
 var a := rig.to_global(rig.get_bone_global_pose(rig.find_bone("foot.L")).origin)
 var b := rig.to_global(rig.get_bone_global_pose(rig.find_bone("foot.R")).origin)
 var knee := rig.get_bone_pose_rotation(rig.find_bone("lowerleg01.L"))
 return {"state":p.motion_state, "grounded":p.is_on_floor(), "height":p.global_position.y, "vy":p.get_real_velocity().y, "ankles_relative_y":[a.y-p.global_position.y, b.y-p.global_position.y], "knee_delta_deg":rad_to_deg(knee0.angle_to(knee))}

func screen(p: EstatePlayer, name: String) -> void:
 if not render_capture:
  return
 camera.position = p.global_position + Vector3(3.25, 1.22, -1.15)
 camera.look_at(p.global_position + Vector3.UP * .89)
 camera.make_current()
 await RenderingServer.frame_post_draw
 var image := get_viewport().get_texture().get_image()
 assert(image.save_png(output.path_join(name+".png")) == OK)
 evidence.append({"file":name+".png", "state":p.motion_state, "actual_height_m":p.global_position.y, "vy":p.get_real_velocity().y})

func sample_case(tag:String, improved: bool, kind: String) -> Dictionary:
 var p: EstatePlayer = PlayerA77.new() if improved else EstatePlayer.new()
 var start: Vector3 = Vector3(8., .52, .65) if kind == "fall" else Vector3(0., .20, 7.)
 p.position = start
 add_child(p)
 var body := p.avatar.find_children("*", "MeshInstance3D", false, false)
 p.setup_human_candidate(body[0], body[1], HUMAN)
 assert(p.human_candidate)
 p.human_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
 p.walk_motion_reference = .90
 p.max_walk_animation_rate = 1.72
 p.set_orientation(0., -.05)
 p.set_pov(true)
 var rig := get_rig(p)
 for i in range(30):
  await get_tree().physics_frame
 assert(p.is_on_floor(), tag + " must start physically supported")
 var y0:float = p.position.y
 var z0:float = p.position.z
 var knee0: Quaternion = rig.get_bone_pose_rotation(rig.find_bone("lowerleg01.L"))
 var peak: float = y0
 var min_y:float = y0
 var max_knee:float = 0.0
 var air_count:int = 0
 var landing_count:int = 0
 var air_seen:bool = false
 var land_seen:bool = false
 var shot_apex:bool = false
 var shot_land:bool = false
 var state_counts: Dictionary = {}
 var checkpoints:Array = []
 if kind == "moving" or kind == "fall":
  Input.action_press("forward")
  if kind == "moving":
   Input.action_press("run")
  for i in range(22):
   await get_tree().physics_frame
 if kind != "fall":
  if kind == "touch" and improved:
   p.call("queue_touch_jump")
  else:
   Input.action_press("jump")
 for frame in range(145):
  await get_tree().physics_frame
  if kind == "touch" and improved:
   if frame == 1 or frame == 21:
    assert(not Input.is_action_pressed("jump"), "touch jump must clear; no held input")
   if frame == 20:
    assert(not p.is_on_floor(), "second touch must be airborne")
    p.call("queue_touch_jump")
  if frame == 1 and kind != "fall":
   Input.action_release("jump")
  if frame == 85:
   Input.action_release("forward")
   Input.action_release("run")
  var row := sample_pose(p, rig, knee0)
  peak = maxf(peak, p.position.y)
  min_y = minf(min_y, p.position.y)
  state_counts[row.state] = int(state_counts.get(row.state,0)) + 1
  if not row.grounded:
   air_seen = true
   air_count += 1
   max_knee = maxf(max_knee, row.knee_delta_deg)
   if air_count == 12 or air_count == 24 or air_count == 36:
    checkpoints.append(row)
   if not shot_apex and (absf(row.vy) < .22 if kind != "fall" else row.vy < -1.0):
    shot_apex = true
    await screen(p, tag+"-"+kind+"-air")
  elif air_seen:
   land_seen = true
   if row.state == "A77Land":
    landing_count += 1
    if landing_count == 4 and not shot_land:
     shot_land = true
     checkpoints.append(row)
     await screen(p, tag+"-"+kind+"-landing")
  if frame >= 100 and land_seen:
   break
 Input.action_release("jump")
 Input.action_release("forward")
 Input.action_release("run")
 assert(air_seen and land_seen and air_count >= 10, tag + " no real air/landing ")
 assert(p.is_on_floor() and p.motion_state == "Idle", "return to physical floor and existing grounded Idle")
 if improved:
  if kind == "touch":
   p.set_control(false)
   p.call("queue_touch_jump")
   assert(not bool(p.get("touch_jump_requested")), "no queued jump while disabled")
   p.set_control(true)
  assert(state_counts.has("A77Descend") and state_counts.has("A77Land"), "must use real descent and impact states")
  assert(landing_count > 2 and max_knee > 10.0, "actual rig knee movement and landing recovery")
  if kind != "fall":
   assert(state_counts.has("A77Ascend"), "jump ascent")
 else:
  assert(not state_counts.has("A77Descend"), "baseline stays untouched")
 var outcome := {"tag":tag, "kind":kind, "actual_peak_above_start_m":peak-y0, "actual_min_below_start_m":min_y-y0, "actual_forward_m":z0-p.position.z, "airborne_sample_frames":air_count, "landing_motion_frames":landing_count, "peak_airborne_knee_delta_deg":max_knee, "state_counts":state_counts, "checkpoints":checkpoints, "final_state":p.motion_state}
 print("A77_ACTUAL_MOTION ",outcome)
 p.queue_free()
 for i in range(5):
  await get_tree().physics_frame
 return outcome

func run() -> void:
 var rows:Array = []
 for kind in ["stationary", "moving", "fall", "touch"]:
  var baseline: Dictionary = await sample_case("baseline", false, kind)
  var enhanced: Dictionary = await sample_case("A77", true, kind)
  # Frames may differ in rendered shot mode; strict physical A/B tolerance is
  # checked in headless mode only, where no draw await can skip physics frames.
  if not render_capture:
   assert(absf(baseline.actual_peak_above_start_m-enhanced.actual_peak_above_start_m) < .025, "animation layer changed actual jump physics")
   assert(absf(baseline.actual_forward_m-enhanced.actual_forward_m) < .15, "animation layer changed actual movement")
  rows.append(baseline)
  rows.append(enhanced)
 var f := FileAccess.open(output.path_join("motion.json"), FileAccess.WRITE)
 f.store_string(JSON.stringify({"actual_native":DisplayServer.get_name()!="headless", "real_player_input":true, "touch_callback_path":true, "physics_hz":Engine.physics_ticks_per_second, "rows":rows, "screenshots":evidence, "notes":"A28 original rig, physical gravity unchanged; no claim of full-body IK or certified foot lock."}, "\t"))
 f.close()
 print("A77_INPUT_MOTION_QA_PASS ", rows.size())
 get_tree().quit()
