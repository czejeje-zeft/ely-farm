extends "res://estate_player_a87_r2.gd"
# A90 grounded visual leg solver: actual source weighted shoe vertices and
# 5 selected real collision-ray support probes per sole, bounded elevation,
# source heel/toe roll retained, slope normal correction. No physics-body
# movement changes; resets on invalid ground/air/turn. Actual terrain QA required.
const Sole=preload("res://avatar_a90_sole_profile.gd")
var sole:=Sole.new()
var vertical_offset:Dictionary={"L":0.,"R":0.}
var last_support:Dictionary={}
var ground_probe_count:int=0
var max_elevation_correction:float=0.
var max_ground_target_error:float=0.
var slope_support_ticks:int=0
var invalid_ground_ticks:int=0
var dense_support_ticks:int=0
var emergency_clearance_ticks:int=0

func phase_weight(clip:String,side:String,phase:float)->float:
 if not WINDOWS.has(clip):return 0.
 var bounds:Vector2=WINDOWS[clip][side]
 if phase<bounds.x or phase>bounds.y:return 0.
 # Wider release reduces rapid stance-transition snap (source windows remain).
 var fade:float=.060 if clip=="Walk" else .044
 return smoothstep(bounds.x,bounds.x+fade,phase)*(1.-smoothstep(bounds.y-fade,bounds.y,phase))

func clear_ground_support()->void:
 if plant_initialized:reset_plant()
 vertical_offset["L"]=0.;vertical_offset["R"]=0.;last_support.clear()

func apply_plant(delta:float)->void:
 if not control_enabled or not human_candidate or not is_on_floor() or not WINDOWS.has(motion_state) or get_floor_normal().y<cos(deg_to_rad(25.)):
  clear_ground_support();return
 var rigs:=human_model.find_children("*","Skeleton3D",true,false)
 if rigs.size()!=1:clear_ground_support();return
 var rig:=rigs[0] as Skeleton3D
 if not sole.initialize(rig):clear_ground_support();return
 var phase:float=fposmod(human_animator.current_animation_position/maxf(.01,human_animator.current_animation_length),1.)
 var candidate_hits:Dictionary={};var usable:bool=false
 for side in ["L","R"]:
  if phase_weight(motion_state,side,phase)>.03:
   var probes:Array=sole.support_probes(self,sole.points(side));candidate_hits[side]=probes;ground_probe_count+=probes.size()
   if probes.size()>=2:usable=true
 if not usable:
  clear_ground_support();invalid_ground_ticks+=1;return
 # Source phase support applies only with actual real ground proof, not
 # arbitrary wall/step airspace. A87 horizontal ankle solver now guarded.
 super.apply_plant(delta)
 last_support.clear()
 for side in ["L","R"]:
  var state:Dictionary=feet.get(side,{})
  if not bool(state.get("active",false)) or float(state.get("weight",0.))<.03 or not candidate_hits.has(side) or candidate_hits[side].size()<2:
   vertical_offset[side]=0.;continue
  var weight:float=state.weight
  var pre:Array=sole.points(side);var hits:Array=sole.support_probes(self,pre);ground_probe_count+=hits.size()
  if hits.size()<2:vertical_offset[side]=0.;continue
  var normal:=Vector3.ZERO;var min_y:float=INF;var max_y:float=-INF
  for h in hits:normal+=h.normal;min_y=minf(min_y,h.ground.y);max_y=maxf(max_y,h.ground.y)
  normal=normal.normalized()
  var iw:=rig.find_bone("foot."+side)
  # Ramp tilt follows the actual collision normal. At mixed-height steps
  # don't invent interpolated ground: preserve source roll and use heights.
  var slope:float=rad_to_deg(Vector3.UP.angle_to(normal))
  if slope>.8 and slope<25. and max_y-min_y<.095:
   slope_support_ticks+=1
   var q:=Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,normal),weight*.74)
   var source:Basis=rig.get_bone_global_pose(iw).basis.orthonormalized();var rig_basis:Basis=rig.global_transform.basis.orthonormalized()
   var rotated:Basis=rig_basis.inverse()*Basis(q)*rig_basis*source
   var parent_basis:Basis=rig.get_bone_global_pose(rig.get_bone_parent(iw)).basis.orthonormalized();rig.set_bone_pose_rotation(iw,(parent_basis.inverse()*rotated).get_rotation_quaternion().normalized());rig.force_update_bone_child_transform(iw)
  var points:Array=sole.points(side);var before:float=sole.approx_clearance(points,hits)
  # A step boundary is not a continuous plane. Sample true source shoe
  # vertices against actual collision rays when sparse supports disagree or
  # current geometry predicts significant penetration.
  var dense:bool=max_y-min_y>.035 and slope<8. or before<-.018
  if dense:
   var dense_hits:Array=physical_support(points)
   if dense_hits.size()>=2:
    hits=dense_hits;before=min_clearance(hits);dense_support_ticks+=1;ground_probe_count+=hits.size()
  if not is_finite(before):vertical_offset[side]=0.;continue
  var desired:float=clampf(.004-before,-.070,.110)*weight
  # Safety asymmetry: fast upward correction to clear collision, gradual
  # lowering to avoid step-down snap. At a real step the stance ramp must not
  # deliberately hide a penetrated toe below the staircase.
  if before<-.004:desired=maxf(desired,clampf(.004-before,0.,.110))
  var offset:float=move_toward(float(vertical_offset[side]),desired,delta*(7.2 if desired>float(vertical_offset[side]) else 1.65))
  vertical_offset[side]=offset
  var ankle:=rig.to_global(rig.get_bone_global_pose(iw).origin);var err:float=apply_foot_target(rig,side,ankle+Vector3.UP*offset)
  rig.force_update_all_bone_transforms()
  var post_points:Array=sole.points(side);var post_hits:Array=physical_support(post_points) if dense else sole.support_probes(self,post_points)
  ground_probe_count+=post_hits.size()
  var after:float=min_clearance(post_hits) if dense else sole.approx_clearance(post_points,post_hits)
  if is_finite(after) and after<-.004 and offset<.110:
   var extra:float=clampf(.004-after,0.,.110-offset);ankle=rig.to_global(rig.get_bone_global_pose(iw).origin);err=maxf(err,apply_foot_target(rig,side,ankle+Vector3.UP*extra));rig.force_update_all_bone_transforms()
   offset+=extra;vertical_offset[side]=offset;emergency_clearance_ticks+=1
   post_points=sole.points(side);post_hits=physical_support(post_points) if dense else sole.support_probes(self,post_points);ground_probe_count+=post_hits.size();after=min_clearance(post_hits) if dense else sole.approx_clearance(post_points,post_hits)
  var hip:=rig.get_bone_global_pose(rig.find_bone("upperleg01."+side)).origin;var knee:=rig.get_bone_global_pose(rig.find_bone("lowerleg01."+side)).origin;var final_ankle:=rig.get_bone_global_pose(iw).origin
  var knee_flex:float=180.-rad_to_deg((hip-knee).angle_to(final_ankle-knee))
  max_elevation_correction=maxf(max_elevation_correction,absf(offset));max_ground_target_error=maxf(max_ground_target_error,err)
  last_support[side]={"actual_rays":hits.size(),"approx_source_sole_gap_before_m":before,"approx_source_sole_gap_after_m":after,"vertical_correction_m":offset,"actual_floor_slope_deg":slope,"actual_ground_range_m":max_y-min_y,"knee_flex_deg":knee_flex,"target_error_m":err,"weight":weight}

func ground_support_metrics()->Dictionary:
 return {"support":last_support.duplicate(true),"ground_ray_hits":ground_probe_count,"max_elevation_correction_m":max_elevation_correction,"max_ground_target_error_m":max_ground_target_error,"actual_slope_support_ticks":slope_support_ticks,"invalid_ground_ticks":invalid_ground_ticks,"dense_support_ticks":dense_support_ticks,"emergency_clearance_ticks":emergency_clearance_ticks}

func physical_support(points:Array)->Array:
 var hits:Array=[]
 for p in points:
  var h:Dictionary=sole.ground_hit(self,p.position);if not h.is_empty():hits.append(h)
 return hits
func min_clearance(hits:Array)->float:
 var g:float=INF
 for h in hits:g=minf(g,float(h.clearance))
 return g
