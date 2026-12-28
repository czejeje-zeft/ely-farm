extends TractorA18SeatedDriver
class_name CarA50Driver
# Retarget the existing human rig to measured vehicle-seat and pedal positions.
# The source car mesh and actual steering pivot define the targets.
var hip_target:Vector3
var pedals:Array[Vector3]=[]
var rim_radius:float=.158
func _ready()->void:
 super._ready()
 skeleton.force_update_all_bone_transforms()
 var l:=skeleton.find_bone("pelvis.L");var r:=skeleton.find_bone("pelvis.R");assert(l>=0 and r>=0)
 var hip:Vector3=(skel_to_veh(skeleton.get_bone_global_pose_no_override(l).origin)+skel_to_veh(skeleton.get_bone_global_pose_no_override(r).origin))*.5
 position+=hip_target-hip
 skeleton.force_update_all_bone_transforms()
func update_contact(_angle:float)->void:
 skeleton.clear_bones_global_pose_override();skeleton.force_update_all_bone_transforms()
 var wheel:Node3D=vehicle.steering_wheel
 for k in range(2):
  var label:String=["L","R"][k];var ui:=skeleton.find_bone("upperarm01."+label);var shoulder:Vector3=skel_to_veh(skeleton.get_bone_global_pose_no_override(ui).origin)
  var side:float=signf(shoulder.x-hip_target.x)
  var rim:Vector3=vehicle.to_local(wheel.to_global(Vector3(side*rim_radius,0,0)))
  var wrist:Vector3=rim-(rim-shoulder).normalized()*.055
  var aim:Vector3=veh_to_skel(rim)-veh_to_skel(wrist)
  var wr:float=align_limb("upperarm01."+label,"lowerarm01."+label,"wrist."+label,veh_to_skel(wrist),aim)
  var ft:Vector3=pedals[k];var ankle:float=align_limb("upperleg01."+label,"lowerleg01."+label,"foot."+label,veh_to_skel(ft),Vector3.ZERO,true)
  contacts[label]={"wrist_target":wrist,"ankle_target":ft,"clamped_wrist_m":wr,"clamped_ankle_m":ankle}
 skeleton.force_update_all_bone_transforms()
 for label in ["L","R"]:
  var w:=skeleton.find_bone("wrist."+label);var f:=skeleton.find_bone("foot."+label)
  contacts[label]["actual_wrist_error_m"]=skel_to_veh(skeleton.get_bone_global_pose(w).origin).distance_to(contacts[label].wrist_target)
  contacts[label]["actual_ankle_error_m"]=skel_to_veh(skeleton.get_bone_global_pose(f).origin).distance_to(contacts[label].ankle_target)
func eye_world()->Vector3:
 var hi:=skeleton.find_bone("head");assert(hi>=0)
 return skeleton.to_global(skeleton.get_bone_global_pose(hi).origin)+vehicle.global_basis.z*.075+Vector3.UP*.065
