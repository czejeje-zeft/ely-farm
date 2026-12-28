extends RefCounted
class_name AnimalA42Motion
static func snapshot(m:AnimalA21Manager)->Dictionary:
 var d:Dictionary={}
 for a in m.agents:
  d[a.id]={"species":a.species,"position":[a.position.x,a.position.y],"goal":[a.goal.x,a.goal.y],"heading":a.heading,"mode":a.mode,"phase":a.phase,"timer":a.timer,"distance":a.distance}
  if is_instance_valid(m.aquatic_controller) and m.aquatic_controller.handles(a):d[a.id]["aquatic"]=m.aquatic_controller.snapshot_agent(a)
 return {"version":1,"rng_state":str(m.rng.state),"elapsed":m.elapsed,"agents":d}
static func vec(v:Variant)->bool:
 return v is Array and v.size()==2 and typeof(v[0]) in [TYPE_FLOAT,TYPE_INT] and typeof(v[1]) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(v[0])) and is_finite(float(v[1]))
static func restore(m:AnimalA21Manager,d:Dictionary)->bool:
 if d.get("version")!=1 or not d.get("rng_state") is String or not d.rng_state.is_valid_int() or not d.get("agents") is Dictionary or d.agents.size()!=m.agents.size():return false
 if typeof(d.get("elapsed")) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(d.elapsed)) or d.elapsed<0:return false
 for a in m.agents:
  var r:Variant=d.agents.get(a.id)
  if not r is Dictionary or r.get("species")!=a.species or not vec(r.get("position")) or not vec(r.get("goal")):return false
  if is_instance_valid(m.aquatic_controller) and m.aquatic_controller.handles(a):
   if not m.aquatic_controller.valid_agent(a,r):return false
  else:
   if r.get("mode") not in ["idle","walk","feed"]:return false
   if Vector2(r.position[0],r.position[1]).distance_to(a.home)>a.radius+.035 or Vector2(r.goal[0],r.goal[1]).distance_to(a.home)>a.radius+.035:return false
  for k in ["heading","phase","timer","distance"]:
   if typeof(r.get(k)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(r[k])):return false
  if r.phase<0. or r.phase>1. or r.timer<-.6 or r.timer>100. or r.distance<0.:return false
 m.rng.state=int(d.rng_state);m.elapsed=float(d.elapsed);m.moved_distance=0.
 for a in m.agents:
  var r:Dictionary=d.agents[a.id];a.position=Vector2(r.position[0],r.position[1]);a.goal=Vector2(r.goal[0],r.goal[1])
  for k in ["heading","phase","timer","distance"]:a[k]=float(r[k])
  a.mode=r.mode;m.moved_distance+=a.distance
  if is_instance_valid(m.aquatic_controller) and m.aquatic_controller.handles(a):m.aquatic_controller.restore_agent(a,r.aquatic)
 m.update_visuals(true);return true
