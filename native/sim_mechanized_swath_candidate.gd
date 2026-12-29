extends RefCounted
## Isolated future implement gate. No current production machine is commissioned.
## Only actual convex source tiles completely inside one observed cutter footprint
## earn coverage. No sweep hull or interpolated phantom area. No physics teleport,
## reverse, stationary, sleep, absent PTO, detached implement or repeat receipt.
var director
var machine:CharacterBody3D
var implement:Area3D
var blade:CollisionShape3D
var cargo:Area3D
var profile:Dictionary={}
var plots:Dictionary={}
var last_ms:int=-1
var previous:Vector3
var armed:bool=false
var receivers:Dictionary={}
const EPS:=0.00001
const AttestedCombine=preload("res://combine_field_candidate_r3.gd")
static func area(poly:PackedVector2Array)->float:
 var total:=0.
 for i in range(poly.size()):total+=poly[i].cross(poly[(i+1)%poly.size()])
 return absf(total)*.5
func commission(sim,body:CharacterBody3D,head:Area3D,cut:CollisionShape3D,load_area:Area3D,approved:Dictionary,source_id:String)->bool:
 if sim==null or not approved.has(source_id) or not is_instance_valid(body) or not is_instance_valid(head) or not is_instance_valid(cut) or not is_instance_valid(load_area):return false
 var cfg:Dictionary=approved[source_id]
 if not cfg.get("method","") in ["combine","mower","root_digger"] or not cfg.get("asset_sha","") is String or str(cfg.asset_sha).length()!=64:return false
 if not body.has_method("has_driver") or not head.has_method("is_working") or not head.has_method("is_coupled") or not head.has_method("source_id"):return false
 if str(head.call("source_id"))!=source_id:return false
 var path:String=str(cfg.get("asset_path",""));var sha:String=str(cfg.asset_sha)
 if FileAccess.file_exists(path):
  if FileAccess.get_sha256(path)!=sha:return false
 elif body.get_script()!=AttestedCombine or not bool(body.call("verified_source_asset_s14",path,sha)):return false
 if not body.is_ancestor_of(head) or cut.get_parent()!=head or not cut.shape is BoxShape3D or not body.is_ancestor_of(load_area):return false
 if not sim.goods.zones.has(cfg.get("cargo_zone","")) or not sim.goods.zones[cfg.cargo_zone].get("private_station",false):return false
 var max_speed:float=float(cfg.get("speed_mps",0.))
 if not is_finite(max_speed) or max_speed<=0. or max_speed>5.5:return false
 var cap:float=float(cfg.get("capacity_m2_game_h",0.))
 var box:=cut.shape as BoxShape3D
 var width:float=box.size.x*cut.global_transform.basis.x.length()
 if not is_finite(cap) or cap<=0. or cap>width*max_speed*360.0+EPS:return false
 director=sim;machine=body;implement=head;blade=cut;cargo=load_area;profile=cfg.duplicate(true);previous=body.global_position;last_ms=sim.last_game_ms;armed=true;return true
func valid_rig()->bool:
 return armed and is_instance_valid(machine) and is_instance_valid(implement) and is_instance_valid(blade) and is_instance_valid(cargo) and machine.is_ancestor_of(implement) and machine.is_ancestor_of(cargo) and blade.get_parent()==implement and blade.shape is BoxShape3D and bool(implement.call("is_coupled"))
func register_plot(id:String,source_polygon:PackedVector2Array,partitions:Array)->bool:
 if not armed or plots.has(id) or not director.crops.plots.has(id) or source_polygon.size()<3 or partitions.is_empty() or partitions.size()>10000:return false
 var target:Dictionary=director.crops.plots[id]
 var crop_profile:Dictionary=director.crops.profiles[target.crop]
 if not profile.method in crop_profile.harvest_method or absf(area(source_polygon)-float(target.area))>.001:return false
 var sum:=0.
 var checked:Array=[]
 for p in partitions:
  if not p is PackedVector2Array or p.size()<3 or area(p)<=EPS or area(Geometry2D.convex_hull(p))-area(p)>EPS:return false
  var inside:=0.
  for q in Geometry2D.intersect_polygons(source_polygon,p):inside+=area(q)
  if absf(inside-area(p))>EPS:return false
  for other in checked:
   for overlap in Geometry2D.intersect_polygons(other,p):
    if area(overlap)>EPS:return false
  sum+=area(p);checked.append(p)
 if absf(sum-area(source_polygon))>EPS:return false
 for old in plots.values():
  for overlap in Geometry2D.intersect_polygons(old.polygon,source_polygon):
   if area(overlap)>EPS:return false
 plots[id]={"polygon":source_polygon,"tiles":checked,"covered":{},"work_game_ms":0,"distance_m":0.,"area_m2":0.,"committed":false};return true
func current_footprint()->PackedVector2Array:
 var half:Vector3=(blade.shape as BoxShape3D).size*.5
 var poly:=PackedVector2Array()
 for v in [Vector3(-half.x,0,-half.z),Vector3(half.x,0,-half.z),Vector3(half.x,0,half.z),Vector3(-half.x,0,half.z)]:
  var q:Vector3=blade.global_transform*v
  poly.append(Vector2(q.x,q.z))
 return poly
func observe(receipt:Dictionary,real_delta:float,explicit_sleep:bool=false)->int:
 if not armed:return 0
 var start:int=int(receipt.get("from_ms",-1));var finish:int=int(receipt.get("to_ms",-1))
 if finish<=last_ms:return 0
 var contiguous:bool=start==last_ms and finish==director.last_game_ms
 if not is_instance_valid(machine):armed=false;return 0
 var moved:Vector3=machine.global_position-previous
 previous=machine.global_position;last_ms=finish
 if not contiguous or explicit_sleep or not is_finite(real_delta) or real_delta<=0. or real_delta>.1 or absf(float(finish-start)-real_delta*10000.)>1.1:return 0
 if not valid_rig() or not bool(machine.call("has_driver")) or not bool(machine.get("engine_running")) or blade.disabled or not bool(implement.call("is_working")):return 0
 var physical:Vector3=machine.get_position_delta()
 if physical.distance_to(moved)>.005:return 0
 var dist:float=Vector2(moved.x,moved.z).length()
 var forward:float=moved.dot(machine.global_transform.basis.z.normalized())
 if forward<=.001 or dist/real_delta>float(profile.speed_mps)+.02 or absf(float(machine.get("actual_driven_speed"))-forward/real_delta)>.05:return 0
 var footprint:=current_footprint()
 var gained:=0
 for id in plots:
  var s:Dictionary=plots[id]
  if s.committed or director.crops.stage(id)!="harvestable":continue
  var intersects:=false
  for poly in Geometry2D.intersect_polygons(s.polygon,footprint):
   if area(poly)>EPS:intersects=true;break
  if not intersects:continue
  s.work_game_ms+=finish-start;s.distance_m+=dist
  for i in range(s.tiles.size()):
   if s.covered.has(i):continue
   var inside:=true
   for v in s.tiles[i]:
    if not Geometry2D.is_point_in_polygon(v,footprint):inside=false;break
   if inside:
    s.covered[i]=true;s.area_m2+=area(s.tiles[i]);gained+=1
 return gained
func finish_plot(id:String,tx:String,reserve_seed:bool=false)->Dictionary:
 if not valid_rig() or not plots.has(id):return {"ok":false,"reason":"invalid implement or plot"}
 var s:Dictionary=plots[id]
 if s.committed or s.covered.size()!=s.tiles.size() or float(s.work_game_ms)/3600000.0*float(profile.capacity_m2_game_h)+EPS<float(director.crops.plots[id].area):return {"ok":false,"reason":"incomplete physical coverage/work"}
 if not bool(machine.call("has_driver")) or not bool(machine.get("engine_running")) or blade.disabled or not bool(implement.call("is_working")):return {"ok":false,"reason":"implement not working"}
 var at_field:=false
 for intersection in Geometry2D.intersect_polygons(s.polygon,current_footprint()):
  if area(intersection)>EPS:at_field=true;break
 if not at_field:return {"ok":false,"reason":"physical field overlap required"}
 var r:Dictionary=director.harvest(tx,id,profile.method,float(s.work_game_ms)/1000.,float(profile.capacity_m2_game_h),profile.cargo_zone,reserve_seed)
 if r.ok:s.committed=true;r["machine_coverage_m2"]=s.area_m2;r["machine_distance_m"]=s.distance_m;r["machine_work_game_ms"]=s.work_game_ms
 else:
  # The crop transaction rolled back; no cut or persistent work claimed.
  s.covered={};s.area_m2=0.;s.work_game_ms=0;s.distance_m=0.
 return r
func register_receiver(id:String,trigger:Area3D,zone:String)->bool:
 if not armed or id.is_empty() or receivers.has(id) or not is_instance_valid(trigger) or not director.goods.zones.has(zone) or director.goods.zones[zone].get("private_station",false):return false
 receivers[id]={"trigger":trigger,"zone":zone};return true
func unload(tx:String,id:String,items:Dictionary)->Dictionary:
 if not valid_rig() or not receivers.has(id) or items.is_empty():return {"ok":false,"reason":"not docked"}
 var r:Dictionary=receivers[id]
 if not is_instance_valid(r.trigger) or not r.trigger.overlaps_area(cargo) or absf(float(machine.get("actual_driven_speed")))>.05:return {"ok":false,"reason":"actual docking overlap and parked machine required"}
 return director.goods.release_bundle(tx,profile.cargo_zone,r.zone,items)


