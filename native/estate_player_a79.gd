extends "res://estate_player_a77.gd"
# A79 isolated source-fit can carry. Real shoulder/elbow/wrist and finger
# positions, one existing inventory owner, no new physics or estate geometry.
const PROFILE = "res://assets/grip-a79/grip-can.json"
const ARM = "res://assets/grip-a79/farmer-a79-can-arm.glb"
var grip: Dictionary = {}
var grip_active: bool = false
var grip_blend: float = 0.0
var wrist_center: Vector3
var source_anchor: Vector3
var tool_basis: Basis
var camera_tool_basis: Basis
var camera_tool_origin: Vector3
var finger_targets: Dictionary = {}
var runtime_arm_error: float = 0.0
var a79_max_arm_error: float = 0.0
var previous_animation_callback: int = -1

func _ready() -> void:
 super._ready()
 # Late render-frame pose correction after the source animation mixer.
 process_priority = 100

func vec(v:Array) -> Vector3:
 return Vector3(float(v[0]), float(v[1]), float(v[2]))

func basis_from_columns(v:Array) -> Basis:
 return Basis(vec(v[0]), vec(v[1]), vec(v[2])).orthonormalized()

func init_grip() -> bool:
 if not grip.is_empty():
  return true
 if not FileAccess.file_exists(PROFILE) or not ResourceLoader.exists(ARM):
  return false
 var data:Variant = JSON.parse_string(FileAccess.get_file_as_string(PROFILE))
 if not data is Dictionary:
  return false
 if int(data.candidate_approx_strap_intrusion.inside_approx_strap_sample_count) != 0:
  return false
 grip = data
 wrist_center = vec(grip.actual_strap_center_wrist_m)
 source_anchor = vec(grip.strap_anchor_tool_m)
 tool_basis = basis_from_columns(grip.tool_basis_columns_in_wrist)
 camera_tool_basis = basis_from_columns(grip.camera_tool_basis_columns)
 camera_tool_origin = vec(grip.camera_tool_origin_m)
 var rigs := human_model.find_children("*", "Skeleton3D", true, false)
 if rigs.size() != 1:
  return false
 var rig := rigs[0] as Skeleton3D
 for key in grip.finger_rotations_quaternion_xyzw:
  var i:int = rig.find_bone(key)
  assert(i>=0, "actual A28 finger rig missing "+str(key))
  var q:Array = grip.finger_rotations_quaternion_xyzw[key]
  finger_targets[i] = Quaternion(q[0],q[1],q[2],q[3]).normalized()
 return true

func sync_equipped_visual() -> void:
 var previous:String = last_equipped_id
 super.sync_equipped_visual()
 if inventory == null or inventory.equipped == previous:
  return
 if previous_animation_callback >= 0:
  human_animator.callback_mode_process = previous_animation_callback
  previous_animation_callback = -1
 grip_active = false
 grip_blend = 0.0
 if inventory.equipped.is_empty():
  return
 var kind:String = inventory.items[inventory.equipped].kind
 # Other tool handles have different geometry. Keep original until they have
 # their own measured fit and actual render evidence.
 if kind != "watering_can_metal_01":
  return
 if not init_grip():
  return
 assert(is_instance_valid(equipped_model) and is_instance_valid(first_view_root) and is_instance_valid(first_equipped_model))
 equipped_model.transform = Transform3D(tool_basis,wrist_center-tool_basis*source_anchor)
 if is_instance_valid(first_arm_model):
  first_arm_model.hide()
  first_arm_model.queue_free()
 var ps := load(ARM) as PackedScene
 assert(ps)
 first_arm_model = ps.instantiate() as Node3D
 first_view_root.add_child(first_arm_model)
 var meshes := first_arm_model.find_children("*","MeshInstance3D",true,false)
 if first_arm_model is MeshInstance3D:
  meshes.push_front(first_arm_model)
 for node in meshes:
  var mi:=node as MeshInstance3D
  mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for surface in range(mi.mesh.get_surface_count()):
   var mat:=mi.mesh.surface_get_material(surface).duplicate() as StandardMaterial3D
   if mat and "Human skin" in mat.resource_name:
    mat.albedo_color=Color(.85,.80,.74)
    mat.metallic_specular=.22
    mi.set_surface_override_material(surface,mat)
 first_equipped_model.transform = Transform3D(camera_tool_basis,camera_tool_origin)
 previous_animation_callback = human_animator.callback_mode_process
 human_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 grip_active = true
 print("A79_SOURCE_GRIP_ARM_INSTANCE_READY")

func grip_rotate_bone_toward(rig:Skeleton3D,i:int,a:Vector3,b:Vector3,blend:float) -> void:
 if a.length()<.00001 or b.length()<.00001:
  return
 var change := Quaternion(a.normalized(),b.normalized())
 var desired_basis:Basis = Basis(change)*rig.get_bone_global_pose(i).basis.orthonormalized()
 var parent_id:int = rig.get_bone_parent(i)
 var parent_basis:Basis = Basis.IDENTITY if parent_id < 0 else rig.get_bone_global_pose(parent_id).basis.orthonormalized()
 var target:Quaternion = (parent_basis.inverse()*desired_basis).get_rotation_quaternion().normalized()
 rig.set_bone_pose_rotation(i, rig.get_bone_pose_rotation(i).slerp(target,blend))
 rig.force_update_bone_child_transform(i)

func apply_carry_pose(delta:float) -> void:
 if not grip_active or not is_instance_valid(human_model) or not control_enabled:
  return
 var rigs:=human_model.find_children("*","Skeleton3D",true,false)
 if rigs.size()!=1:return
 var rig:=rigs[0] as Skeleton3D
 var iu:=rig.find_bone("upperarm01.R")
 var il:=rig.find_bone("lowerarm01.R")
 var iw:=rig.find_bone("wrist.R")
 var shoulder:Vector3=rig.get_bone_global_pose(iu).origin
 var elbow:Vector3=rig.get_bone_global_pose(il).origin
 var wrist:Vector3=rig.get_bone_global_pose(iw).origin
 var l1:float=elbow.distance_to(shoulder)
 var l2:float=wrist.distance_to(elbow)
 if l1<.01 or l2<.01:return
 var model_in_rig:Basis=rig.global_transform.basis.orthonormalized().inverse()*human_model.global_transform.basis.orthonormalized()
 # Wrist at natural waist-forward carry offset; elbow bend pole is rear/
 # outside, with forward lowerarm. Actual segment lengths are preserved.
 var offset:Vector3=model_in_rig*Vector3(.10,-.35,-.26)
 var direction:=offset.normalized()
 var distance:float=clampf(offset.length(),absf(l1-l2)+.005,l1+l2-.007)
 var target:Vector3=shoulder+direction*distance
 var along:float=(l1*l1-l2*l2+distance*distance)/(2.*distance)
 var bend:float=sqrt(maxf(0.,l1*l1-along*along))
 var pole:Vector3=model_in_rig*Vector3(.62,-.05,.92)
 pole=(pole-direction*pole.dot(direction)).normalized()
 var elbow_target:Vector3=shoulder+direction*along+pole*bend
 grip_blend=minf(1.,grip_blend+delta/.16)
 var mix_amount:float=smoothstep(0.,1.,grip_blend)
 grip_rotate_bone_toward(rig,iu,elbow-shoulder,elbow_target-shoulder,mix_amount)
 elbow=rig.get_bone_global_pose(il).origin
 wrist=rig.get_bone_global_pose(iw).origin
 grip_rotate_bone_toward(rig,il,wrist-elbow,target-elbow,mix_amount)
 # Source grip axis across the four fingers is wrist X. The can strap is
 # vertical, longitudinal hand axis points forward toward the handle, palm
 # normal inward. This aligns the source can upright without a rolled wrist.
 var desired:Basis = model_in_rig*Basis(Vector3.UP,Vector3.FORWARD,Vector3.LEFT)
 var parent_basis:Basis=rig.get_bone_global_pose(rig.get_bone_parent(iw)).basis.orthonormalized()
 var wrist_target:Quaternion=(parent_basis.inverse()*desired).get_rotation_quaternion().normalized()
 rig.set_bone_pose_rotation(iw,rig.get_bone_pose_rotation(iw).slerp(wrist_target,mix_amount))
 rig.force_update_bone_child_transform(iw)
 for i in finger_targets:
  var q:Quaternion=finger_targets[i]
  rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(q,mix_amount))
 rig.force_update_all_bone_transforms()
 runtime_arm_error=rig.get_bone_global_pose(iw).origin.distance_to(target)
 if grip_blend >= 1.0:
  a79_max_arm_error=maxf(a79_max_arm_error,runtime_arm_error)

func _process(delta:float) -> void:
 if grip_active and is_instance_valid(human_animator) and control_enabled:
  human_animator.advance(delta)
 apply_carry_pose(delta)

func update_first_person_view(delta:float)->void:
 super.update_first_person_view(delta)
 if grip_active:
  first_view_root.position += Vector3(.09,-.14,.0)

func grip_metrics() -> Dictionary:
 if not grip_active:
  return {"active":false}
 var rig:Skeleton3D=human_model.find_children("*","Skeleton3D",true,false)[0]
 var wrist:Transform3D=rig.get_bone_global_pose(rig.find_bone("wrist.R"))
 var elbow:Vector3=rig.get_bone_global_pose(rig.find_bone("lowerarm01.R")).origin
 var target:Vector3=rig.to_global(wrist*wrist_center)
 var tool:Vector3=equipped_model.to_global(source_anchor)
 var camera_target:Vector3=first_view_root.global_position
 var camera_anchor:Vector3=first_equipped_model.to_global(source_anchor)
 var err:=0.0
 for i in finger_targets:
  var q:Quaternion=finger_targets[i]
  err=maxf(err,rad_to_deg(rig.get_bone_pose_rotation(i).angle_to(q)))
 var arm_direction:Vector3=(wrist.origin-elbow).normalized()
 var wrist_bend_deg:float=rad_to_deg(arm_direction.angle_to(wrist.basis.y.normalized()))
 return {"active":true,"blend":grip_blend,"wrist_handle_attachment_error_m":tool.distance_to(target),"first_handle_attachment_error_m":camera_anchor.distance_to(camera_target),"finger_target_error_deg":err,"wrist_target_error_m":runtime_arm_error,"max_wrist_target_error_m":a79_max_arm_error,"forearm_wrist_angle_deg":wrist_bend_deg,"third_visible":avatar.visible,"first_visible":first_view_root.visible,"source_fit":grip.mesh_contact_vertex_metrics}
