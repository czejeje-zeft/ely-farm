extends Node3D
## Pure opt-in visual sibling, not a motor or collision replacement. A94 keeps all gameplay logic.
const ASSET="res://assets/avatar-r21/Rocketbox.glb"
const CLIP="res://assets/avatar-r21/R21-Walk.tres"
const RECEIPT="res://assets/avatar-r21/R21-receipt.json"
var player:EstatePlayer
var model:Node3D
var rig:Skeleton3D
var anim:AnimationPlayer
var receipt:Dictionary
var progress:Array
var travelled:float=0.
var phase_seconds:float=0.
var cycle_length:float=0.
var initial:Vector3
var previous:Vector3
var valid_walk:bool=false
var frames:int=0
var frames_active:int=0
var cycle_count:int=0
var last_speed:float=0.
var max_removed_root_error:float=0.
var source_rows:Array=[]
var chosen:Array=[]
var samples:Array=[]
func collect(n:Node,cls:StringName,found:Array)->void:
 if n.is_class(cls):found.append(n)
 for c in n.get_children():collect(c,cls,found)
func install(p:EstatePlayer)->bool:
 player=p
 if FileAccess.get_sha256(ASSET)!="81c73ad1c31d6e7919d1f70dcd9dd99504bd9fbf6858e7b375d39d0f8d137c9b" or FileAccess.get_sha256(CLIP)!="2547da0fcc5cc7191503cc2ebb7c01b248ae8a160768c0ca2d0160dc3cbb3a7d":return false
 receipt=JSON.parse_string(FileAccess.get_file_as_string(RECEIPT));progress=receipt.forward_progress_m;cycle_length=float(receipt.travel_m)
 if progress.size()!=33 or absf(cycle_length-1.4958644)>.0001:return false
 model=(load(ASSET) as PackedScene).instantiate();add_child(model)
 var ss:Array=[];var mm:Array=[];collect(model,"Skeleton3D",ss);collect(model,"MeshInstance3D",mm)
 if ss.size()!=1 or mm.size()!=1:return false
 rig=ss[0] as Skeleton3D;var mesh:=mm[0] as MeshInstance3D
 if rig.get_bone_count()!=80:return false
 anim=AnimationPlayer.new();model.add_child(anim);anim.root_node=NodePath("..");anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var frozen:=load(CLIP) as Animation;var lib:=AnimationLibrary.new();lib.add_animation("Walk",frozen);anim.add_animation_library("",lib);anim.play("Walk");anim.seek(0.,true);rig.force_update_all_bone_transforms()
 # Actual weighted sole vertices below 45mm, matching physical source foot support selection; preserve skin binds.
 rig.reset_bone_poses();rig.force_update_all_bone_transforms()
 for si in range(mesh.mesh.get_surface_count()):
  var a:Array=mesh.mesh.surface_get_arrays(si);var ps:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var bs:PackedInt32Array=a[Mesh.ARRAY_BONES];var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
  if bs.is_empty():continue
  var inf:int=bs.size()/ps.size()
  for i in range(ps.size()):
   var ids:Array=[];var weights:Array=[];var binds:Array=[];var rest:=Vector3.ZERO;var lw:float=0.;var rw:float=0.
   for k in range(inf):
    var wt:float=ws[i*inf+k];if wt<1e-7:continue
    var b:int=bs[i*inf+k];var bi:int=mesh.skin.get_bind_bone(b);if bi<0:bi=rig.find_bone(mesh.skin.get_bind_name(b))
    var bp:Vector3=mesh.skin.get_bind_pose(b)*ps[i];ids.append(bi);weights.append(wt);binds.append(bp);rest+=wt*(rig.get_bone_global_rest(bi)*bp)
    if rig.get_bone_name(bi).begins_with("Bip01 L Foot") or rig.get_bone_name(bi).begins_with("Bip01 L Toe"):lw+=wt
    if rig.get_bone_name(bi).begins_with("Bip01 R Foot") or rig.get_bone_name(bi).begins_with("Bip01 R Toe"):rw+=wt
   var world:=model.to_local(rig.to_global(rest))
   if world.y<.045 and maxf(lw,rw)>.5:chosen.append({"ids":ids,"w":weights,"binds":binds,"side":"L" if lw>rw else "R"})
 if chosen.size()<162:return false
 anim.seek(0.,true);rig.force_update_all_bone_transforms();initial=player.global_position;previous=initial
 process_physics_priority=100;visible=false;return true
func _physics_process(delta:float)->void:
 if not is_instance_valid(player) or not is_instance_valid(anim):return
 frames+=1;var step:=player.global_position-previous;previous=player.global_position;step.y=0.;last_speed=step.length()/maxf(delta,.0001)
 # Actual motor displacement rather than requested velocity; no synthesized movement.
 valid_walk=player.control_enabled and player.is_on_floor() and player.motion_state=="Walk" and last_speed>.12 and last_speed<1.93
 if not valid_walk:return
 frames_active+=1;travelled+=step.length();cycle_count=int(floor(travelled/cycle_length));var dist:float=fposmod(travelled,cycle_length)
 # Exact inverse root progression; nominal 1.45 m/s motor vs 1.402 source ≈1.034 speed, phase varies across gait.
 var k:int=0
 while k<progress.size()-2 and float(progress[k+1])<dist:k+=1
 var alpha:float=(dist-float(progress[k]))/(float(progress[k+1])-float(progress[k]));phase_seconds=(float(k)+alpha)/30.
 anim.seek(phase_seconds,true);rig.force_update_all_bone_transforms()
 # Source Rocketbox faces +Z; A94 faces -Z. Offset mesh only along its own forward axis, removing root travel once. Keep lateral body sway, vertical gait.
 model.rotation.y=player.human_model.rotation.y+PI
 model.position=model.basis*Vector3(0.,0.,-dist)
 var pelvis:Vector3=to_local(rig.to_global(rig.get_bone_global_pose(0).origin));var forward:=model.basis*Vector3.BACK;var residual:float=absf(pelvis.dot(forward)-float(receipt.root_forward_origin_m));max_removed_root_error=maxf(max_removed_root_error,residual)
func contact_sample()->Dictionary:
 var poses:Array=[]
 for i in range(rig.get_bone_count()):poses.append(rig.get_bone_global_pose(i))
 var minimum:float=INF;var max_pen:float=0.;var hits:int=0;var lo:Dictionary={"L":INF,"R":INF}
 for row in chosen:
  var p:=Vector3.ZERO
  for j in range(row.ids.size()):p+=float(row.w[j])*(poses[int(row.ids[j])]*row.binds[j])
  p=rig.to_global(p);var query:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.3,p-Vector3.UP*.3,1,[player.get_rid()]);var hit:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(query)
  if hit.is_empty():continue
  hits+=1;var h:float=p.y-(hit.position as Vector3).y;minimum=minf(minimum,h);max_pen=maxf(max_pen,-h);lo[row.side]=minf(float(lo[row.side]),h)
 return {"actual_native_ray_hits":hits,"physical_min_m":minimum if hits else null,"physical_penetration_m":max_pen,"side_min_m":lo,"phase_sec":phase_seconds,"travelled_m":travelled,"cycles":cycle_count,"speed_mps":last_speed,"model_root_removed_error_m":max_removed_root_error}
