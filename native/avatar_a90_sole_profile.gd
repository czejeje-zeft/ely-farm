extends RefCounted
# Actual source A28 weighted sole vertex evaluator. Profile baked from 117
# sampled original shoe vertices per foot, 51 selected runtime support points.
const PROFILE="res://assets/avatar-a90/sole-samples.json"
var data:Dictionary={}
var compiled:Dictionary={}
var active_rig:Skeleton3D

func initialize(rig:Skeleton3D)->bool:
 if active_rig==rig and not compiled.is_empty():return true
 if not FileAccess.file_exists(PROFILE):return false
 var v:Variant=JSON.parse_string(FileAccess.get_file_as_string(PROFILE));if not v is Dictionary:return false
 data=v;compiled.clear();active_rig=rig
 for side in ["L","R"]:
  var rows:Array=[]
  for sample in data.feet[side].samples:
   var influence:Array=[]
   for q in sample.influences:
    var bone:int=rig.find_bone(q.bone);if bone<0:return false
    influence.append({"index":bone,"weight":float(q.weight),"local":Vector3(q.point[0],q.point[1],q.point[2])})
   rows.append({"source_vertex":int(sample.source_vertex),"groups":sample.groups,"runtime":bool(sample.runtime_probe),"influences":influence})
  compiled[side]=rows
 return true

func points(side:String,full:bool=false)->Array:
 var result:Array=[];var poses:Dictionary={}
 for row in compiled.get(side,[]):
  if not full and not row.runtime:continue
  var local:=Vector3.ZERO
  for q in row.influences:
   var i:int=q.index
   if not poses.has(i):poses[i]=active_rig.get_bone_global_pose(i)
   var bone:Transform3D=poses[i];local+=(bone*q.local)*q.weight
  result.append({"position":active_rig.to_global(local),"groups":row.groups,"id":row.source_vertex})
 return result

func ground_hit(player:CharacterBody3D,p:Vector3)->Dictionary:
 var query:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.32,p+Vector3.DOWN*.42,1,[player.get_rid()]);query.collide_with_areas=false
 var h:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(query)
 if h.is_empty() or h.normal.y<.72:return {}
 return {"point":p,"ground":h.position,"normal":h.normal,"clearance":p.y-h.position.y}

func support_probes(player:CharacterBody3D,points_:Array)->Array:
 var picked:Dictionary={};var used:Dictionary={};var hits:Array=[]
 for key in ["toe","middle","heel","inner","outer"]:
  var best:Dictionary={};var low:float=INF
  for p in points_:
   if key in p.groups and p.position.y<low:low=p.position.y;best=p
  if not best.is_empty() and not used.has(best.id):
   used[best.id]=true;var hit:=ground_hit(player,best.position)
   if not hit.is_empty():hits.append(hit)
 return hits

func approx_clearance(points_:Array,hits:Array)->float:
 if hits.is_empty():return INF
 var min_gap:float=INF
 for p in points_:
  var best:Dictionary={};var best_dist:float=INF;var pos:Vector3=p.position
  for h in hits:
   var hp:Vector3=h.ground;var dist:float=Vector2(hp.x-pos.x,hp.z-pos.z).length_squared()
   if dist<best_dist:best=h;best_dist=dist
  var n:Vector3=best.normal;var q:Vector3=best.ground
  var y:float=q.y-(n.x*(pos.x-q.x)+n.z*(pos.z-q.z))/maxf(n.y,.72)
  min_gap=minf(min_gap,pos.y-y)
 return min_gap

func exact_sample_clearance(player:CharacterBody3D,side:String)->Dictionary:
 var values:Array=[];var normals:Array=[]
 for p in points(side,true):
  var h:=ground_hit(player,p.position)
  if h.is_empty():continue
  values.append(float(h.clearance));normals.append(h.normal)
 if values.is_empty():return {"n":0}
 values.sort();return {"n":values.size(),"min_clearance_m":values[0],"max_penetration_m":maxf(0.,-values[0]),"lowest_10percent_mean_m":float(values.slice(0,maxi(1,int(values.size()*.10))).reduce(func(a,b):return a+b,0.))/float(maxi(1,int(values.size()*.10)))}
