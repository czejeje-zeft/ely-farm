extends RefCounted
# QA candidate selection contract; only native independently reviewed records
# may qualify a representation. No universal distance/color adjustment.
const SCHEMA="family_screen_quality_v1"
const WORLD="world_light_v1"
func projected_bounds(cam:Camera3D,part:Node3D)->Dictionary:
 assert(cam and part)
 var rect:=cam.get_viewport().get_visible_rect()
 assert(rect.size.x>0. and rect.size.y>0.)
 var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF);var n:=0;var crosses_near:=false
 for child in part.find_children("*","MeshInstance3D",true,false):
  var mi:=child as MeshInstance3D
  if not mi.mesh:continue
  var box:=mi.get_aabb()
  for i in range(8):
   var p:=mi.global_transform*box.get_endpoint(i)
   if cam.is_position_behind(p):crosses_near=true;continue
   var uv:=cam.unproject_position(p);lo=lo.min(uv);hi=hi.max(uv);n+=1
 assert(n>0 or crosses_near)
 if crosses_near:lo=rect.position;hi=rect.end
 var raw:=Rect2(lo,hi-lo);var clipped:=raw.intersection(rect)
 return {"schema":SCHEMA,"raw_px":[raw.position.x,raw.position.y,raw.size.x,raw.size.y],"visible_px":[clipped.position.x,clipped.position.y,clipped.size.x,clipped.size.y],"source_projected_height_px":raw.size.y,"source_projected_width_px":raw.size.x,"viewport_px":[rect.size.x,rect.size.y],"screen_bbox_fraction":clipped.get_area()/rect.get_area(),"near_plane_intersection":crosses_near,"owner_mask_area_measured_separately":true}
func eligible(q:Dictionary,context:Dictionary,tier:String,current_tier:String)->bool:
 if q.is_empty():return false
 if q.get("schema","")!=SCHEMA or q.get("world_rule","")!=WORLD:return false
 if not q.get("independent_native_qualified",false) or q.get("production_accepted",false):return false
 for k in ["family","source_sha256","representation_sha256","renderer","material_policy_sha256","world_profile"]:
  if not q.has(k) or not context.has(k) or q[k]!=context[k]:return false
 if q.get("tier","")!=tier:return false
 for k in ["native_geometry_verified","native_lit_unlit_verified","shadow_proxy_verified","native_restore_verified","source_material_semantics_verified"]:
  if not q.get(k,false):return false
 if tier=="card" and not q.get("native_view_normal_shadow_verified",false):return false
 if context.get("near_plane_intersection",true) or not context.has("projected_height_px") or not context.has("source_view_angle_error_deg"):return false
 if context.get("projected_height_px",0.)<=0.:return false
 for k in ["max_height_px_enter","max_height_px_stay","max_angle_deg_enter","max_angle_deg_stay"]:
  if not q.has(k) or float(q[k])<0. or not is_finite(float(q[k])):return false
 if float(q.max_height_px_enter)>float(q.max_height_px_stay) or float(q.max_angle_deg_enter)>float(q.max_angle_deg_stay):return false
 var stay:=tier==current_tier
 return float(context.projected_height_px)<=float(q.max_height_px_stay if stay else q.max_height_px_enter) and absf(float(context.source_view_angle_error_deg))<=float(q.max_angle_deg_stay if stay else q.max_angle_deg_enter)
func choose(contexts:Dictionary,qualifications:Dictionary,current_tier:String,exact_reference_available:bool)->Dictionary:
 # Representation-specific source hashes are mandatory; never inherit a card
 # approval from another source mesh, yaw, renderer, or exposure profile.
 for tier in ["card","mid"]:
  if eligible(qualifications.get(tier,{}),contexts.get(tier,{}),tier,current_tier):return {"tier":tier,"reason":"lowest independently native-qualified representation within its measured screen/angle bound","production_accepted":false}
 if exact_reference_available:return {"tier":"eco","reason":"unqualified lower tier, keep exact source geometry; no arbitrary tint","production_accepted":false}
 return {"tier":"hold","reason":"no qualified or exact reference representation available; no silent fallback","production_accepted":false}

func rank_required(items:Array,triangle_budget:int)->Dictionary:
 assert(triangle_budget>=0)
 var out:Array=[];var required:int=0;var unresolved:int=0
 for i in items:
  assert(i.has("owner_id") and i.has("contexts") and i.has("qualifications") and i.has("triangles_by_tier"))
  var d:=choose(i.contexts,i.qualifications,i.current_tier,i.exact_reference_available)
  var c:Dictionary=i.contexts.get("eco",i.contexts.get("mid",i.contexts.get("card",{})))
  var area:float=maxf(0.,float(c.get("projected_visible_area_px2",0.)))
  var known_loss:bool=i.has("measured_disqualified_loss") and is_finite(float(i.measured_disqualified_loss))
  var loss:float=clampf(float(i.get("measured_disqualified_loss",1.)),0.,1.) if known_loss else 1.
  # Unknown loss uses conservative ranking weight only, NOT fabricated error.
  var triangles:int=int(i.triangles_by_tier.get(d.tier,-1))
  if d.tier=="hold" or triangles<0:unresolved+=1
  else:required+=triangles
  out.append({"owner_id":str(i.owner_id),"decision":d,"triangles":triangles,"projected_visible_area_px2":area,"measured_loss_known":known_loss,"priority_area_times_loss":area*loss})
 out.sort_custom(func(a,b):return a.priority_area_times_loss>b.priority_area_times_loss if a.priority_area_times_loss!=b.priority_area_times_loss else a.owner_id<b.owner_id)
 return {"owners_in_deterministic_priority_order":out,"required_triangles":required,"triangle_budget":triangle_budget,"infeasible":required>triangle_budget or unresolved>0,"unresolved_owner_count":unresolved,"budget_never_qualifies_card":true,"production_accepted":false}
