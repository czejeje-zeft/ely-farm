extends "res://r21_walk_visual_diagnostic.gd"
## R22 one-shot visual contact candidate, exact R21 source and motor preserved.
const STANCE="res://assets/avatar-r21/R22-authored-stance.json"
const STANCE_SHA="c954bb5af5ee15093ca5214c10fdb484512f7ddb274f4453643d333da15b7619"
const TARGET_GAP:float=.001
const OMEGA:float=20.
const MAX_V:float=.18
const MAX_A:float=2.
const MAX_J:float=30.
const MAX_FOOT:float=.045
const MAX_PELVIS:float=.025
var authored:Dictionary
var exact_points:Array=[]
var bones:Dictionary={}
var filters:Dictionary={}
var anchors:Dictionary={}
var tilt:Dictionary={"L":Quaternion.IDENTITY,"R":Quaternion.IDENTITY}
var segment:String=""
var tick_rows:Array=[]
var max_rest_mapping_m:float=0.
var reference_lengths:Dictionary={}
var last_rot:Dictionary={}
var last_angular_velocity:Dictionary={}
var last_angular_accel:Dictionary={}
var corrected_rot:Array=[]
var corrected_root:Vector3
var failure_reason:String=""
func _v(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func _xyz(p:Vector3)->Array:return [p.x,p.y,p.z]
func _world_pose(i:int)->Transform3D:return rig.global_transform*rig.get_bone_global_pose(i)
func _set_world_basis(i:int,b:Basis)->void:
 var pi:int=rig.get_bone_parent(i);var parent:=rig.global_basis.orthonormalized() if pi<0 else _world_pose(pi).basis.orthonormalized()
 rig.set_bone_pose_rotation(i,(parent.inverse()*b.orthonormalized()).get_rotation_quaternion().normalized());rig.force_update_all_bone_transforms()
func install(p:EstatePlayer)->bool:
 if not super.install(p):return false
 if FileAccess.get_sha256(STANCE)!=STANCE_SHA:return false
 authored=JSON.parse_string(FileAccess.get_file_as_string(STANCE))
 if authored.source_walk_sha256!=receipt.walk_sha256 or authored.rest_vertices.size()!=162 or authored.masks.size()!=33:return false
 var source_rest:Array=[]
 for row in chosen:
  var v:=Vector3.ZERO
  for j in range(row.ids.size()):v+=float(row.w[j])*(rig.get_bone_global_rest(int(row.ids[j]))*row.binds[j])
  source_rest.append(model.to_local(rig.to_global(v)))
 for loc in authored.rest_vertices:
  var target:=_v(loc);var nearest:int=-1;var dist:float=INF
  for i in range(source_rest.size()):
   var d:float=target.distance_squared_to(source_rest[i]);if d<dist:dist=d;nearest=i
  if nearest<0:return false
  max_rest_mapping_m=maxf(max_rest_mapping_m,sqrt(dist));exact_points.append(chosen[nearest])
 if max_rest_mapping_m>.0001:return false
 for side in ["L","R"]:
  var b:Array=[]
  for name in ["Thigh","Calf","Foot"]:
   var idx:int=rig.find_bone("Bip01 "+side+" "+name);if idx<0:return false
   b.append(idx)
  bones[side]=b;reference_lengths[side]=[(_world_pose(b[1]).origin-_world_pose(b[0]).origin).length(),(_world_pose(b[2]).origin-_world_pose(b[1]).origin).length()]
 for key in ["L","R","pelvis"]:filters[key]={"x":Vector3.ZERO,"v":Vector3.ZERO,"a":Vector3.ZERO}
 return true
func stance(phase:float,side:String)->Dictionary:
 var f:float=clampf(phase*30.,0.,32.)
 var w:float=0.;var id:int=-1
 if side=="L" and f>=10. and f<=23.:
  w=smoothstep(10.,12.,f)*(1.-smoothstep(21.,23.,f));id=int(authored.anchor_ids[10][0])
 elif side=="R":
  if f<=10.:w=1.-smoothstep(8.,10.,f);id=int(authored.anchor_ids[0][1])
  elif f>=23.:w=smoothstep(23.,25.,f);id=int(authored.anchor_ids[23][1])
 return {"weight":w,"id":id}
func pose_points()->Array:
 var poses:Array=[];var pts:Array=[]
 for i in range(rig.get_bone_count()):poses.append(rig.get_bone_global_pose(i))
 for row in exact_points:
  var p:=Vector3.ZERO
  for j in range(row.ids.size()):p+=float(row.w[j])*(poses[int(row.ids[j])]*row.binds[j])
  pts.append(rig.to_global(p))
 return pts
func ground_side(pts:Array,side:String)->Dictionary:
 var start:int=0 if side=="L" else 81;var min_gap:float=INF;var max_gap:float=-INF;var hits:Array=[];var ids:Dictionary={};var min_id:String="";var min_normal:=Vector3.UP
 for i in range(start,start+81):
  var p:Vector3=pts[i];var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.3,p-Vector3.UP*.3,1,[player.get_rid()]);var hit:=player.get_world_3d().direct_space_state.intersect_ray(q)
  if hit.is_empty():continue
  var n:Vector3=hit.normal;var g:float=p.y-(hit.position as Vector3).y;var obj:Node=hit.collider as Node;var key:String=str(obj.get_path()) if obj else str(hit.collider_id)
  ids[key]=int(ids.get(key,0))+1;hits.append({"idx":i,"gap":g,"normal":n,"collider":key,"floor_y":(hit.position as Vector3).y})
  if g<min_gap:min_gap=g;min_id=key;min_normal=n
  max_gap=maxf(max_gap,g)
 var near:Array=hits.filter(func(h):return h.gap<=min_gap+.012);var nsum:=Vector3.ZERO;var coherent:bool=near.size()>=3
 for h in near:
  nsum+=h.normal
  if h.collider!=min_id or (h.normal as Vector3).dot(min_normal)<cos(deg_to_rad(12.)):coherent=false
 var normal:Vector3=nsum.normalized() if coherent else Vector3.UP
 return {"hits":hits.size(),"min_m":min_gap if hits.size()>0 else null,"max_m":max_gap if hits.size()>0 else null,"contact_collider":min_id,"hit_counts":ids,"normal":_xyz(normal),"coherent_normal":coherent,"near_hits":near.size()}
func filtered(key:String,target:Vector3,dt:float)->Dictionary:
 var old:Dictionary=filters[key];var x:Vector3=old.x;var v:Vector3=old.v;var a:Vector3=old.a
 var aim:Vector3=(target-x)*OMEGA*OMEGA-v*(2.*OMEGA);aim=aim.limit_length(MAX_A)
 var next_a:Vector3=a.move_toward(aim,MAX_J*dt);var next_v:Vector3=(v+next_a*dt).limit_length(MAX_V);var next_x:Vector3=x+next_v*dt
 var actual_a:Vector3=(next_v-v)/dt;var m:Dictionary={"x":next_x,"v":next_v,"a":actual_a};filters[key]=m
 return {"value":next_x,"speed_mps":next_v.length(),"accel_mps2":actual_a.length(),"jerk_mps3":((actual_a-a)/dt).length()}
func leg_target(side:String,target:Vector3,foot_basis:Basis)->Dictionary:
 var ids:Array=bones[side];var thigh:int=ids[0];var knee:int=ids[1];var foot:int=ids[2]
 var h:=_world_pose(thigh).origin;var k:=_world_pose(knee).origin;var a:=_world_pose(foot).origin
 var l1:float=reference_lengths[side][0];var l2:float=reference_lengths[side][1];var d:=target-h;var reach:float=d.length()
 if reach<.001:return {"singular":true,"reach_clamp_m":0.,"ankle_error_m":null}
 var l:float=clampf(reach,absf(l1-l2)+.0005,l1+l2-.0005);var axis:=d.normalized();var x:float=(l1*l1-l2*l2+l*l)/(2.*l);var y:float=sqrt(maxf(0.,l1*l1-x*x));var pole:Vector3=(k-h)-axis*(k-h).dot(axis)
 if pole.length()<.0001:return {"singular":true,"reach_clamp_m":absf(reach-l),"ankle_error_m":(a-target).length()}
 var knee_goal:=h+axis*x+pole.normalized()*y;var a_goal:=h+axis*l
 _set_world_basis(thigh,Basis(Quaternion((k-h).normalized(),(knee_goal-h).normalized()))*_world_pose(thigh).basis.orthonormalized())
 var k2:=_world_pose(knee).origin;var a2:=_world_pose(foot).origin
 _set_world_basis(knee,Basis(Quaternion((a2-k2).normalized(),(a_goal-k2).normalized()))*_world_pose(knee).basis.orthonormalized())
 _set_world_basis(foot,foot_basis)
 return {"singular":false,"reach_clamp_m":absf(reach-l),"ankle_error_m":(_world_pose(foot).origin-target).length()}
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not valid_walk:
  # Hidden outside source Walk. Clear anchor ownership, not motor/animation state.
  anchors.clear();last_rot.clear();last_angular_velocity.clear();last_angular_accel.clear()
  for key in ["L","R","pelvis"]:filters[key]={"x":Vector3.ZERO,"v":Vector3.ZERO,"a":Vector3.ZERO}
  tilt={"L":Quaternion.IDENTITY,"R":Quaternion.IDENTITY};return
 dt=clampf(dt,.001,.0334)
 var raw_points:Array=pose_points();var raw:Dictionary={};var wanted:Dictionary={};var base_ankle:Dictionary={};var foot_bases:Dictionary={};var rs:Dictionary={};var base_rot:Array=[];var base_root:Vector3=rig.get_bone_pose_position(0)
 for i in range(rig.get_bone_count()):base_rot.append(rig.get_bone_pose_rotation(i))
 for side in ["L","R"]:
  rs[side]=stance(phase_seconds,side);raw[side]=ground_side(raw_points,side);var info:Dictionary=rs[side];var b:Array=bones[side];base_ankle[side]=_world_pose(b[2]).origin;var fb:=_world_pose(b[2]).basis.orthonormalized()
  # Preserve original heel/toe roll; terrain normal only on coherent support, capped and stance-faded.
  var normal:=_v(raw[side].normal);var angle:float=minf(Vector3.UP.angle_to(normal),deg_to_rad(8.));var axis:=Vector3.UP.cross(normal)
  var q:=Quaternion(axis.normalized(),angle*float(info.weight)) if axis.length_squared()>1e-9 and raw[side].coherent_normal else Quaternion.IDENTITY
  var oldq:Quaternion=tilt[side];var change:float=oldq.angle_to(q);tilt[side]=oldq.slerp(q,minf(1.,deg_to_rad(60.)*dt/maxf(change,.000001)))
  foot_bases[side]=Basis(tilt[side])*fb;_set_world_basis(b[2],foot_bases[side])
 var tilted_points:Array=pose_points();var sum:float=0.;var pelvis_y:float=0.;var filter_rows:Dictionary={}
 for side in ["L","R"]:
  var info:Dictionary=rs[side];var w:float=info.weight;var id:int=info.id;var req:=Vector3.ZERO;var support:=ground_side(tilted_points,side)
  if id>=0 and w>.0001:
   var p:Vector3=tilted_points[id]
   if not anchors.has(side):anchors[side]={"id":id,"point":Vector2(p.x,p.z),"raw_point":Vector2(raw_points[id].x,raw_points[id].z)}
   elif int(anchors[side].id)!=id:
    # Source stance is continuous across cyclic R wrap; transfer previous marker residual to new authored marker.
    var oldp:Vector3=tilted_points[int(anchors[side].id)];var prev_delta:Vector2=anchors[side].point-Vector2(oldp.x,oldp.z)
    anchors[side]={"id":id,"point":Vector2(p.x,p.z)+prev_delta,"raw_point":Vector2(raw_points[id].x,raw_points[id].z)}
   var xy:Vector2=anchors[side].point-Vector2(p.x,p.z);var dy:float=TARGET_GAP-float(support.min_m) if support.min_m!=null else 0.
   req=Vector3(xy.x,dy,xy.y).limit_length(MAX_FOOT)*w;pelvis_y+=req.y*w;sum+=w
  else:anchors.erase(side)
  filter_rows[side]=filtered(side,req,dt);wanted[side]=base_ankle[side]+filter_rows[side].value
 var pelvis_req:float=clampf(pelvis_y/maxf(1.,sum)*.5,-MAX_PELVIS,MAX_PELVIS);filter_rows.pelvis=filtered("pelvis",Vector3.UP*pelvis_req,dt)
 var root_world:=_world_pose(0).origin;rig.set_bone_pose_position(0,rig.global_transform.affine_inverse()*(root_world+filter_rows.pelvis.value));rig.force_update_all_bone_transforms()
 var ik:Dictionary={}
 for side in ["L","R"]:ik[side]=leg_target(side,wanted[side],foot_bases[side])
 var after:Array=pose_points();var post:Dictionary={};var drift:Dictionary={};var raw_drift:Dictionary={};var max_len:float=0.;var max_pos:float=0.;var max_scale:float=0.;var max_angle:float=0.;var angular_speed:float=0.;var correction_map:Dictionary={};var max_ang_accel:float=0.;var max_ang_jerk:float=0.;var av_next:Dictionary={};var aa_next:Dictionary={}
 for side in ["L","R"]:
  post[side]=ground_side(after,side);drift[side]=null;raw_drift[side]=null
  if anchors.has(side):
   var ai:int=anchors[side].id;var a:Vector3=after[ai];var b:Vector3=raw_points[ai];drift[side]=Vector2(a.x,a.z).distance_to(anchors[side].point);raw_drift[side]=Vector2(b.x,b.z).distance_to(anchors[side].raw_point)
  var bs:Array=bones[side];max_len=maxf(max_len,absf((_world_pose(bs[1]).origin-_world_pose(bs[0]).origin).length()-float(reference_lengths[side][0])));max_len=maxf(max_len,absf((_world_pose(bs[2]).origin-_world_pose(bs[1]).origin).length()-float(reference_lengths[side][1])))
  for i in bs:
   var delta_q:Quaternion=(base_rot[i] as Quaternion).inverse()*rig.get_bone_pose_rotation(i);max_angle=maxf(max_angle,rad_to_deg(Quaternion.IDENTITY.angle_to(delta_q)));correction_map[str(i)]=delta_q
   if last_rot.has(str(i)):
    var dq:Quaternion=(last_rot[str(i)] as Quaternion).inverse()*delta_q
    if dq.w<0.:dq=Quaternion(-dq.x,-dq.y,-dq.z,-dq.w)
    var angle:float=dq.get_angle();var omega_vec:=Vector3.ZERO
    if angle>.00001:omega_vec=dq.get_axis()*(rad_to_deg(angle)/dt)
    av_next[str(i)]=omega_vec;angular_speed=maxf(angular_speed,omega_vec.length())
    if last_angular_velocity.has(str(i)):
     var alpha_vec:Vector3=(omega_vec-(last_angular_velocity[str(i)] as Vector3))/dt;aa_next[str(i)]=alpha_vec;max_ang_accel=maxf(max_ang_accel,alpha_vec.length())
     if last_angular_accel.has(str(i)):max_ang_jerk=maxf(max_ang_jerk,((alpha_vec-(last_angular_accel[str(i)] as Vector3))/dt).length())
 last_rot=correction_map;last_angular_velocity=av_next;last_angular_accel=aa_next
 corrected_rot.clear();corrected_root=rig.get_bone_pose_position(0)
 for i in range(rig.get_bone_count()):
  corrected_rot.append(rig.get_bone_pose_rotation(i));if i>0:max_pos=maxf(max_pos,(rig.get_bone_pose_position(i)-rig.get_bone_rest(i).origin).length()*.01)
  max_scale=maxf(max_scale,(rig.get_bone_pose_scale(i)-Vector3.ONE).length())
 # Explicit JSON scalars (no Vector3 stringify ambiguities); each actual stance tick retained.
 var dyn:Dictionary={}
 for key in filter_rows:
  var r:Dictionary=filter_rows[key];dyn[key]={"correction":_xyz(r.value),"speed_mps":r.speed_mps,"accel_mps2":r.accel_mps2,"jerk_mps3":r.jerk_mps3}
 tick_rows.append({"tick":Engine.get_physics_frames(),"route":segment,"phase":phase_seconds,"cycle":cycle_count,"speed":last_speed,"position":_xyz(player.global_position),"mask":rs,"raw":raw,"corrected":post,"raw_anchor_drift_m":raw_drift,"corrected_anchor_drift_m":drift,"filter":dyn,"ik":ik,"nonroot_translation_m":max_pos,"scale_error":max_scale,"max_segment_delta_m":max_len,"max_correction_angle_deg":max_angle,"max_correction_angular_speed_deg_s":angular_speed,"max_correction_angular_accel_deg_s2":max_ang_accel,"max_correction_angular_jerk_deg_s3":max_ang_jerk,"root_pelvis_delta_m":(rig.get_bone_pose_position(0)-base_root).length()*.01,"A94_source_pose":player.motion_state})
func show_raw_pose()->void:
 anim.seek(phase_seconds,true);rig.force_update_all_bone_transforms()
func show_corrected_pose()->void:
 if corrected_rot.size()!=rig.get_bone_count():return
 rig.set_bone_pose_position(0,corrected_root)
 for i in range(corrected_rot.size()):rig.set_bone_pose_rotation(i,corrected_rot[i])
 rig.force_update_all_bone_transforms()
