extends Node3D
class_name AquaticA52Controller
# Waterfowl swim and return within the exact A45 pond / A46 pen boundaries.
# Existing source rig walk/paddle motion below the waterline, not a newly
# captured swim animation or certified livestock behavior model.
const ORIGIN:=Vector2(245,185)
const PONDS={"duck":Rect2(290.,202.,12.,10.),"goose":Rect2(330.,203.,10.,8.)}
const PENS={"duck":Rect2(285.,190.,30.,35.),"goose":Rect2(325.,190.,25.,35.)}
const MODES=["water_wait","water_enter","swim","water_exit","water_home"]
var selected:Dictionary={}
func configure(m:AnimalA21Manager)->void:
 for kind in PONDS:
  var pond:Rect2=PONDS[kind];var ranked:Array=[]
  for a in m.agents:
   if a.species==kind:ranked.append(a)
  ranked.sort_custom(func(a,b):return (a.home+ORIGIN).distance_to(Vector2(pond.get_center().x,pond.end.y))<(b.home+ORIGIN).distance_to(Vector2(pond.get_center().x,pond.end.y)))
  for i in range(8 if kind=="duck" else 5):
   var a:Dictionary=ranked[i];var lane:float=clampf(a.home.x+ORIGIN.x,pond.position.x+1.,pond.end.x-1.)
   selected[a.id]={"lane":lane,"cycles":0,"swim_distance":0.,"visits":0,"max_depth":0.};a.mode="water_wait";a.timer=.7+float(i)*.75;a.goal=a.home
 m.aquatic_controller=self
func handles(a:Dictionary)->bool:return selected.has(a.id)
func is_moving(a:Dictionary)->bool:return a.mode in ["water_enter","swim","water_exit","water_home"]
func step_agent(a:Dictionary,dt:float,m:AnimalA21Manager)->void:
 var p:Rect2=PONDS[a.species];var d:Dictionary=selected[a.id];a.timer-=dt
 if a.mode=="water_wait":
  if a.timer<=0.:
   a.goal=Vector2(d.lane,p.end.y-1.)-ORIGIN;a.mode="water_enter";a.timer=a.position.distance_to(a.goal)/(.34 if a.species=="duck" else .42)+1.
 else:
  var diff:Vector2=a.goal-a.position;var speed:float=.48 if a.mode=="swim" and a.species=="duck" else .58 if a.mode=="swim" else .34 if a.species=="duck" else .42
  var traveled:float=minf(diff.length(),speed*dt)
  if traveled>.0001:
   a.heading=lerp_angle(a.heading,atan2(diff.x,diff.y),minf(1.,dt*5.));a.position+=diff.normalized()*traveled;a.distance+=traveled;m.moved_distance+=traveled
   if a.mode=="swim":d.swim_distance+=traveled
  if diff.length()<.07:
   match a.mode:
    "water_enter":a.mode="swim";d.visits+=1;d.cycles=0;next_swim(a,d,p,m)
    "swim":
     if d.cycles<2:d.cycles+=1;next_swim(a,d,p,m)
     else:a.mode="water_exit";a.goal=Vector2(d.lane,p.end.y+.65)-ORIGIN;a.timer=a.position.distance_to(a.goal)/(.34 if a.species=="duck" else .42)+1.
    "water_exit":a.mode="water_home";a.goal=a.home;a.timer=a.position.distance_to(a.goal)/(.34 if a.species=="duck" else .42)+1.
    "water_home":a.mode="water_wait";a.timer=m.rng.randf_range(10.,22.)
  a.phase=fposmod(float(a.phase)+dt/(.84 if a.mode=="swim" else .74),1.)
 a.timer=maxf(0.,a.timer)
 var depth:float=-local_height(a);d.max_depth=maxf(d.max_depth,depth)
 assert((PENS[a.species] as Rect2).grow(-.1).has_point(a.position+ORIGIN),"waterfowl stays inside its own pen")
func next_swim(a:Dictionary,d:Dictionary,p:Rect2,m:AnimalA21Manager)->void:
 var q:=p.grow(-.90);var target:=Vector2(m.rng.randf_range(q.position.x,q.end.x),m.rng.randf_range(q.position.y,q.end.y));a.goal=target-ORIGIN;a.timer=maxf(9.,a.position.distance_to(a.goal)/(.48 if a.species=="duck" else .58)+.6)
func local_height(a:Dictionary)->float:
 var p:Rect2=PONDS[a.species];var at:Vector2=a.position+ORIGIN
 if not p.has_point(at):return 0.
 var edge:float=minf(minf(at.x-p.position.x,p.end.x-at.x),minf(at.y-p.position.y,p.end.y-at.y));var ground:float=lerpf(0.,-.60,clampf(edge/.85,0.,1.));var float_y:float=-.31 if a.species=="duck" else -.41
 return maxf(ground,float_y+sin(float(a.phase)*TAU)*.009)
func snapshot_agent(a:Dictionary)->Dictionary:return selected[a.id].duplicate(true)
func valid_agent(a:Dictionary,r:Dictionary)->bool:
 var state:Variant=r.get("aquatic");if not state is Dictionary or r.get("mode") not in MODES:return false
 var p:Rect2=PENS[a.species];if not p.has_point(Vector2(r.position[0],r.position[1])+ORIGIN) or not p.has_point(Vector2(r.goal[0],r.goal[1])+ORIGIN):return false
 if absf(float(state.get("lane",-999.))-float(selected[a.id].lane))>.0001:return false
 for key in ["cycles","swim_distance","visits","max_depth"]:
  if typeof(state.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(state[key])) or float(state[key])<0.:return false
 return float(state.cycles)<=2. and float(state.max_depth)<.6
func restore_agent(a:Dictionary,d:Dictionary)->void:
 var canonical_lane:float=selected[a.id].lane;selected[a.id]=d.duplicate(true);selected[a.id].lane=canonical_lane
func metrics(m:AnimalA21Manager)->Dictionary:
 var swimming:Dictionary={"duck":0,"goose":0};var distances:Dictionary={"duck":0.,"goose":0.};var visits:Dictionary={"duck":0,"goose":0};var outside:int=0
 for a in m.agents:
  if not handles(a):continue
  if a.mode=="swim" and (PONDS[a.species] as Rect2).has_point(a.position+ORIGIN):swimming[a.species]+=1
  distances[a.species]+=float(selected[a.id].swim_distance);visits[a.species]+=int(selected[a.id].visits)
  if not (PENS[a.species] as Rect2).has_point(a.position+ORIGIN):outside+=1
 return {"selected":selected.size(),"currently_swimming":swimming,"actual_swim_distance_m":distances,"pond_visits":visits,"pen_escapes":outside}
