extends RefCounted
## Pure reversible helper; does not mutate motor, collider, mesh, rig except explicit pose application.
static func required_vertical_fov(camera:Camera3D, geos:Array, size:Vector2, margin:float=32.)->float:
 var req:float=0.;var aspect:float=size.x/size.y
 for geo in geos:
  if not geo.ok:return -1.
  var bounds:AABB=geo.bounds
  for i in range(8):
   var q:Vector3=camera.to_local(bounds.get_endpoint(i));var depth:float=-q.z
   if depth<=.1:return -1.
   req=maxf(req,maxf(absf(q.y)/depth/(1.-2.*margin/size.y),absf(q.x)/depth/aspect/(1.-2.*margin/size.x)))
 var f:float=maxf(43.,rad_to_deg(2.*atan(req))+1.)
 return f if f<=58. else -1.

static func snapshot(rig:Skeleton3D, model:Node3D)->Dictionary:
 var bones:Array=[]
 for i in range(rig.get_bone_count()):bones.append([rig.get_bone_pose_position(i),rig.get_bone_pose_rotation(i),rig.get_bone_pose_scale(i)])
 return {"bones":bones,"position":model.position,"rotation":model.quaternion,"basis":model.global_basis}

static func blend(rig:Skeleton3D, model:Node3D, a:Dictionary, b:Dictionary, weight:float)->void:
 var u:float=clampf(weight,0.,1.)
 for i in range(rig.get_bone_count()):
  var x:Array=a.bones[i];var y:Array=b.bones[i]
  var p:Vector3=x[0];var q:Quaternion=x[1];var s:Vector3=x[2]
  rig.set_bone_pose_position(i,p.lerp(y[0],u));rig.set_bone_pose_rotation(i,q.slerp(y[1],u).normalized());rig.set_bone_pose_scale(i,s.lerp(y[2],u))
 var start:Vector3=a.position;var q0:Quaternion=a.rotation
 model.position=start.lerp(b.position,u);model.quaternion=q0.slerp(b.rotation,u).normalized()
 rig.force_update_all_bone_transforms()

## Exact 162 source weighted samples. No procedural ground snapping or rig scaling.
static func sole_samples(rig:Skeleton3D, selected:Array, world:World3D, excluded:Array[RID])->Dictionary:
 var poses:Array=[];var points:Array=[];var h:Array=[];var hits:int=0;var max_pen:float=0.;var normal_min:float=1.
 for i in range(rig.get_bone_count()):poses.append(rig.get_bone_global_pose(i))
 for row in selected:
  var p:=Vector3.ZERO
  for j in range(row.ids.size()):p+=float(row.w[j])*(poses[int(row.ids[j])]*row.binds[j])
  p=rig.to_global(p);points.append(p)
  var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.30,p-Vector3.UP*.30,1,excluded)
  var hit:Dictionary=world.direct_space_state.intersect_ray(q)
  if hit.is_empty():h.append(null);continue
  var d:float=p.y-(hit.position as Vector3).y
  normal_min=minf(normal_min,(hit.normal as Vector3).y);h.append(d);hits+=1;max_pen=maxf(max_pen,-d)
 return {"points":points,"height":h,"hits":hits,"max_pen_m":max_pen,"normal_y_min":normal_min}

## Track longest sustained same-vertex contact, not just adjacent ticks.
static func contact_gate(s:Dictionary, anchors:Dictionary)->Dictionary:
 var max_drift:float=0.;var support:Array=[0,0];var support_ids:Array=[]
 for i in range(s.points.size()):
  var h:Variant=s.height[i]
  if h==null or float(h)>.004:
   anchors.erase(i);continue
  var p:Vector3=s.points[i];support[0 if i<81 else 1]+=1;support_ids.append(i)
  if not anchors.has(i):anchors[i]=Vector2(p.x,p.z)
  max_drift=maxf(max_drift,Vector2(p.x,p.z).distance_to(anchors[i]))
 return {"ok":s.hits>=150 and s.max_pen_m<=.001 and s.normal_y_min>=.98 and support[0]+support[1]>=1 and max_drift<=.005,"hits":s.hits,"max_pen_m":s.max_pen_m,"support":support,"support_ids":support_ids,"max_sustained_anchor_drift_m":max_drift,"normal_y_min":s.normal_y_min}

