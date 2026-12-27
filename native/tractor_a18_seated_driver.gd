extends Node3D
class_name TractorA18SeatedDriver
## Actual retargeted seated skeleton with analytic two-link limb alignment
## to measured source steering-wheel rim and cab footwell. No finger grip IK.
const WHEEL_CENTER:=Vector3(0,2.03986345,-.10996883)
const WHEEL_AXIS:=Vector3(0,.91187674,.41046414)
var vehicle:Node3D
var human:Node3D
var skeleton:Skeleton3D
var animator:AnimationPlayer
var contacts:Dictionary={}
func _ready()->void:
 position=Vector3(0,.988,-.632);rotation.y=PI
 human=(load("res://assets/generated/tractor-a18/farmer-seated-visibility-split.glb") as PackedScene).instantiate() as Node3D;add_child(human)
 skeleton=human.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;animator=human.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;assert(animator.has_animation("Seated"));var a:=animator.get_animation("Seated");a.loop_mode=Animation.LOOP_LINEAR;animator.play("Seated");animator.seek(.65,true)
 for child in human.find_children("*","MeshInstance3D",true,false):child.layers=3 if "DriverArmsVisible" in str(child.name) else 2
 hide();animator.pause();set_process(false)
func set_mounted(value:bool)->void:
 visible=value;set_process(value)
 if value:animator.play("Seated");animator.seek(.65,true);update_contact(0.0)
 else:animator.pause();skeleton.clear_bones_global_pose_override()
func _process(_dt:float)->void:
 if visible:update_contact(vehicle.steering_wheel_angle)
func veh_to_skel(p:Vector3)->Vector3:return skeleton.to_local(vehicle.to_global(p))
func skel_to_veh(p:Vector3)->Vector3:return vehicle.to_local(skeleton.to_global(p))
func align_limb(upper:String,lower:String,end:String,target:Vector3,aim:Vector3=Vector3.ZERO,foot:bool=false)->float:
 var ui:=skeleton.find_bone(upper);var li:=skeleton.find_bone(lower);var ei:=skeleton.find_bone(end);assert(ui>=0 and li>=0 and ei>=0)
 var U:=skeleton.get_bone_global_pose_no_override(ui);var L:=skeleton.get_bone_global_pose_no_override(li);var E:=skeleton.get_bone_global_pose_no_override(ei)
 var l1:float=U.origin.distance_to(L.origin);var l2:float=L.origin.distance_to(E.origin);var direction:Vector3=(target-U.origin).normalized();var dist:float=clampf(target.distance_to(U.origin),absf(l1-l2)+.002,l1+l2-.004);var reachable:Vector3=U.origin+direction*dist
 var pole:Vector3=L.origin-U.origin;pole-=direction*pole.dot(direction)
 if pole.length()<.002:pole=Vector3.DOWN-direction*Vector3.DOWN.dot(direction)
 pole=pole.normalized();var a:float=(l1*l1-l2*l2+dist*dist)/(2.*dist);var h:float=sqrt(maxf(0,l1*l1-a*a));var elbow:=U.origin+direction*a+pole*h
 var up_rot:=Quaternion((L.origin-U.origin).normalized(),(elbow-U.origin).normalized());var low_rot:=Quaternion((E.origin-L.origin).normalized(),(reachable-elbow).normalized())
 var hand_basis:=E.basis if foot else Basis(low_rot)*E.basis
 if not foot and aim.length()>.001:hand_basis=Basis(Quaternion(hand_basis.y.normalized(),aim.normalized()))*hand_basis
 skeleton.set_bone_global_pose_override(ui,Transform3D(Basis(up_rot)*U.basis,U.origin),1.0,true)
 skeleton.set_bone_global_pose_override(li,Transform3D(Basis(low_rot)*L.basis,elbow),1.0,true)
 skeleton.set_bone_global_pose_override(ei,Transform3D(hand_basis,reachable),1.0,true)
 return reachable.distance_to(target)
func update_contact(angle:float)->void:
 skeleton.clear_bones_global_pose_override();skeleton.force_update_all_bone_transforms();var rotation:=Quaternion(WHEEL_AXIS,angle)
 for label in ["L","R"]:
  var sign:float=-1.0 if label=="L" else 1.0
  var ui:=skeleton.find_bone("upperarm01."+label);var shoulder:Vector3=skel_to_veh(skeleton.get_bone_global_pose_no_override(ui).origin)
  # Match the original side after the driver model has been rotated toward +Z.
  sign=signf(shoulder.x) if absf(shoulder.x)>.03 else sign
  var rim:Vector3=WHEEL_CENTER+rotation*Vector3(sign*.179,0,0)
  var toward:Vector3=(rim-shoulder).normalized();var wrist:Vector3=rim-toward*.065
  var aim:Vector3=veh_to_skel(rim)-veh_to_skel(wrist)
  var hand_error:float=align_limb("upperarm01."+label,"lowerarm01."+label,"wrist."+label,veh_to_skel(wrist),aim)
  var fi:=skeleton.find_bone("foot."+label);var old_foot:Vector3=skel_to_veh(skeleton.get_bone_global_pose_no_override(fi).origin)
  var foot_target:=Vector3(old_foot.x,1.31,-.26)
  var foot_error:float=align_limb("upperleg01."+label,"lowerleg01."+label,"foot."+label,veh_to_skel(foot_target),Vector3.ZERO,true)
  contacts[label]={"wrist_target":[wrist.x,wrist.y,wrist.z],"rim":[rim.x,rim.y,rim.z],"shoulder":[shoulder.x,shoulder.y,shoulder.z],"wrist_reach_error_m":hand_error,"ankle_reach_error_m":foot_error,"ankle_target":[foot_target.x,foot_target.y,foot_target.z]}
 var hi:=skeleton.find_bone("head")
 if hi>=0:
  var head_pose:=skeleton.get_bone_global_pose_no_override(hi)
  skeleton.set_bone_global_pose_override(hi,Transform3D(Basis(Vector3.RIGHT,.20)*head_pose.basis,head_pose.origin),1.0,true)
 skeleton.force_update_all_bone_transforms()
 for label in ["L","R"]:
  var w:=skeleton.find_bone("wrist."+label);var f:=skeleton.find_bone("foot."+label);var actual_w:=skel_to_veh(skeleton.get_bone_global_pose(w).origin);var actual_f:=skel_to_veh(skeleton.get_bone_global_pose(f).origin);var wt:Array=contacts[label].wrist_target;var ft:Array=contacts[label].ankle_target;contacts[label]["actual_wrist_error_m"]=actual_w.distance_to(Vector3(wt[0],wt[1],wt[2]));contacts[label]["actual_ankle_error_m"]=actual_f.distance_to(Vector3(ft[0],ft[1],ft[2]))
