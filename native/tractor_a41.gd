extends FarmTractorA18
class_name FarmTractorA41
# Estate coordinate range, not the small A18 lab's +/-23 metre bounds.
func parked_snapshot()->Dictionary:
 return {"version":1,"position":[global_position.x,global_position.y,global_position.z],"yaw":rotation.y,"odometer":odometer}
func restore_parked(data:Dictionary)->bool:
 if has_driver() or data.get("version")!=1 or not data.get("position") is Array or data.position.size()!=3:return false
 for a in data.position:
  if typeof(a) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(a)):return false
 for k in ["yaw","odometer"]:
  if typeof(data.get(k)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(data[k])):return false
 var p:=Vector3(data.position[0],data.position[1],data.position[2])
 if p.x< -199. or p.x>199. or p.z< -124. or p.z>124. or p.y<-.20 or p.y>1.5 or float(data.odometer)<0:return false
 global_position=p;rotation.y=wrapf(float(data.yaw),-PI,PI);odometer=float(data.odometer);speed=0.;steer=0.;velocity=Vector3.ZERO;engine_running=false;engine.stop();return true

var camera_clearance_corrections:int=0
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if has_driver() and third_person:solve_chase_camera()
func solve_chase_camera()->void:
 # A camera ray from the cab to the desired chase position; the tractor,
 # seat target and hidden actor do not occlude their own camera.
 var focus:=global_position+Vector3.UP*1.65
 var offset:=Vector3(sin(view_yaw)*6.8,4.2+view_pitch*2.4,-cos(view_yaw)*6.8)
 var desired:=to_global(offset)
 var actual:=clear_chase(focus,desired)
 if actual.distance_to(focus)<3.25:
  for angle in [-.7,.7,-1.25,1.25]:
   var a:=view_yaw+float(angle)
   var side:=clear_chase(focus,to_global(Vector3(sin(a)*6.8,4.2+view_pitch*2.4,-cos(a)*6.8)))
   if side.distance_to(focus)>actual.distance_to(focus):actual=side
 if actual.distance_to(desired)>.2:camera_clearance_corrections+=1
 third.global_position=actual;third.look_at(focus)
func clear_chase(from:Vector3,to:Vector3)->Vector3:
 var ray:=PhysicsRayQueryParameters3D.create(from,to,1,[get_rid(),seat_target.body.get_rid(),driver.get_rid()])
 var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
 return to if hit.is_empty() else hit.position-(to-from).normalized()*.30
