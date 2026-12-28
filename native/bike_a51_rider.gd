extends CarA50Driver
class_name BikeA51Rider
# Same anatomical human source rig, bike-specific grips, pegs and stopped
# feet-down pose. Contact targets remain actual measured geometry positions.
var grip:Vector3
var torso_lean:float=0.
var helmet_holder:Node3D
func _ready()->void:
 super._ready()
 if torso_lean!=0.:
  rotation.x=-torso_lean;skeleton.force_update_all_bone_transforms();var l:=skeleton.find_bone("pelvis.L");var r:=skeleton.find_bone("pelvis.R");var actual:Vector3=(skel_to_veh(skeleton.get_bone_global_pose_no_override(l).origin)+skel_to_veh(skeleton.get_bone_global_pose_no_override(r).origin))*.5;position+=hip_target-actual
 if DisplayServer.get_name()!="headless":build_helmet()
func update_contact(_angle:float)->void:
 skeleton.clear_bones_global_pose_override();skeleton.force_update_all_bone_transforms()
 for k in range(2):
  var label:String=["L","R"][k];var ui:=skeleton.find_bone("upperarm01."+label);var shoulder:Vector3=skel_to_veh(skeleton.get_bone_global_pose_no_override(ui).origin)
  var side:float=1. if label=="L" else -1.;var hand:Vector3=vehicle.to_local(vehicle.fork.to_global(Vector3(side*grip.x,grip.y,grip.z)))
  var wrist:Vector3=hand-(hand-shoulder).normalized()*.04;var aim:Vector3=veh_to_skel(hand)-veh_to_skel(wrist)
  var wr:float=align_limb("upperarm01."+label,"lowerarm01."+label,"wrist."+label,veh_to_skel(wrist),aim)
  var foot:Vector3=vehicle.to_local(vehicle.visual_lean.to_global(Vector3(side*absf(pedals[k].x),pedals[k].y,pedals[k].z)))
  if absf(vehicle.actual_driven_speed)<.25:foot=Vector3(side*.29,.10,hip_target.z+.12)
  var ank:float=align_limb("upperleg01."+label,"lowerleg01."+label,"foot."+label,veh_to_skel(foot),Vector3.ZERO,true)
  contacts[label]={"grip_target":hand,"wrist_target":wrist,"ankle_target":foot,"clamped_wrist_m":wr,"clamped_ankle_m":ank}
 skeleton.force_update_all_bone_transforms();sync_helmet()
 for label in ["L","R"]:
  var wi:=skeleton.find_bone("wrist."+label);var fi:=skeleton.find_bone("foot."+label)
  contacts[label]["actual_wrist_error_m"]=skel_to_veh(skeleton.get_bone_global_pose(wi).origin).distance_to(contacts[label].wrist_target)
  contacts[label]["actual_ankle_error_m"]=skel_to_veh(skeleton.get_bone_global_pose(fi).origin).distance_to(contacts[label].ankle_target)

func build_helmet()->void:
 helmet_holder=Node3D.new();helmet_holder.name="ReviewedVisualHelmet";add_child(helmet_holder)
 var source:Node3D=(load("res://assets/generated/helmet-a51/black-motorcycle-helmet.glb") as PackedScene).instantiate();helmet_holder.add_child(source);var b:AABB;var first:=true
 for n in source.find_children("*","MeshInstance3D",true,false):
  if not n.mesh:continue
  var box:AABB=helmet_holder.global_transform.affine_inverse()*n.global_transform*n.mesh.get_aabb();n.layers=2
  for i in range(n.mesh.get_surface_count()):
   var base:=n.mesh.surface_get_material(i) as StandardMaterial3D
   if base:
    var tint:=base.duplicate() as StandardMaterial3D;tint.albedo_color*=Color(.60,.61,.63);tint.roughness=maxf(.31,tint.roughness);n.set_surface_override_material(i,tint)
  if first:b=box;first=false
  else:b=b.merge(box)
 assert(not first);var sc:float=.31/b.size.y;source.scale=Vector3.ONE*sc;source.position=-b.get_center()*sc
 sync_helmet()
func sync_helmet()->void:
 if not helmet_holder:return
 var hi:=skeleton.find_bone("head");assert(hi>=0);var head_world:Vector3=skeleton.to_global(skeleton.get_bone_global_pose(hi).origin)
 helmet_holder.global_transform=Transform3D(vehicle.visual_lean.global_basis,head_world+vehicle.visual_lean.global_basis.y*.082+vehicle.visual_lean.global_basis.z*.025)
