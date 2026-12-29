extends Node3D
class_name VehicleLodA51
# Phase1: high model, collision, source interaction and actual mounted rigs
# remain owned by vehicle. Only independent LOD1/2 visual roots are lazy.
const BASE:="res://assets/generated/vehicle-lod-a51/"
const TRIANGLES={"flagship-luxury-saloon":[176403,67565,20076],"luxury-suv":[183103,70387,19618],"desert-performance-pickup":[177287,73666,20774],"race-sport-bike":[93504,35367,5618],"jump-dirt-bike":[79582,32199,4280],"grand-touring-bike":[94232,35210,6413]}
const FAR_LIMIT:float=105.
const RELEASE_GRACE:float=3.
const NEAR_PREFETCH:float=2.
const MID_PREFETCH:float=5.
const FAR_PREFETCH:float=8.
# Threaded loader requests cannot cancel. This transient root-owned broker
# consumes completed requests even when old scene/owner has disappeared.
# It never retains a PackedScene after handing it to a still-interested owner.
class LowRequestBroker extends Node:
 var tasks:Dictionary={}
 func _ready()->void:
  process_mode=Node.PROCESS_MODE_ALWAYS
  add_to_group("vehicle_low_request_brokers")
 func _exit_tree()->void:
  # Root removal/engine quit only; normal world scene changes leave this
  # transient broker alive. Consume outstanding loader tokens before shutdown.
  # This may wait for a pending load at app exit; never blocks a live LOD switch.
  for path in tasks.keys():
   var status:int=ResourceLoader.load_threaded_get_status(path)
   if status in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED]:
    ResourceLoader.load_threaded_get(path)
  tasks.clear()
 func request(path:String,receiver:Node,tier:int)->bool:
  if not tasks.has(path):
   var status:int=ResourceLoader.load_threaded_get_status(path)
   if status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
    var err:int=ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_REUSE)
    if err!=OK and ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:return false
   tasks[path]=[]
  for ticket in tasks[path]:
   if ticket.receiver.get_ref()==receiver and int(ticket.tier)==tier:return true
  tasks[path].append({"receiver":weakref(receiver),"tier":tier})
  return true
 func _process(_dt:float)->void:
  # PackedScene instantiation must happen on the main thread. Cap completion
  # delivery to one source path per frame to avoid a six-vehicle spike.
  var delivered:int=0
  for path in tasks.keys():
   var status:int=ResourceLoader.load_threaded_get_status(path)
   if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS or delivered>=1:continue
   delivered+=1
   var scene:PackedScene
   if status==ResourceLoader.THREAD_LOAD_LOADED:scene=ResourceLoader.load_threaded_get(path) as PackedScene
   elif status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(path)
   var tickets:Array=tasks[path];tasks.erase(path)
   for ticket in tickets:
    var receiver=ticket.receiver.get_ref()
    if is_instance_valid(receiver) and receiver.is_inside_tree() and not receiver.is_queued_for_deletion():receiver.call("_accept_low",int(ticket.tier),scene)
   scene=null
  if tasks.is_empty():queue_free()
static var _broker_ref:WeakRef
var vehicle:Node3D
var high:Node3D
var id:String
var lows:Array[Node3D]=[null,null]
var bindings:Array=[[],[]]
var requested:Array[bool]=[false,false]
var wanted:Array[bool]=[false,false]
var retry_after:Array[float]=[0.,0.]
var current:int=-1 # actual displayed tier
var desired:int=0 # requested tier, independently pending
var forced:int=-1
var changes:int=0
var timer:float=0.
var far_elapsed:float=0.
var last_distance:float=INF
var requests:int=0
var loads:int=0
var discarded:int=0
var releases:int=0
var failures:int=0
func configure(v:Node3D,h:Node3D,name_id:String)->void:vehicle=v;high=h;id=name_id
func _ready()->void:
 assert(is_instance_valid(vehicle) and is_instance_valid(high) and TRIANGLES.has(id))
 # No synchronous low model load or node instantiate at startup.
 if vehicle.has_signal("state_changed"):vehicle.connect("state_changed",_on_vehicle_state)
 _apply(0)
func _on_vehicle_state()->void:
 if is_instance_valid(vehicle) and vehicle.has_driver():
  desired=0
  _apply(0)
func _process(dt:float)->void:
 for i in range(2):retry_after[i]=maxf(0.,retry_after[i]-dt)
 if vehicle.has_driver() and current!=0:_on_vehicle_state()
 # Do not let low visual doors/wheels lag hidden high source pivots.
 if current in [1,2]:_sync(current)
 if desired==3:
  far_elapsed+=dt
  if far_elapsed>=RELEASE_GRACE:
   wanted=[false,false]
   _release_lows()
 else:far_elapsed=0.
 # Far visibility is exceptional: wake immediately on re-entry rather
 # than leaving an intentional far hide visible for a whole 0.2s interval.
 if current==3 and forced<0 and not vehicle.has_driver():
  var camera_now:=get_viewport().get_camera_3d()
  if camera_now!=null:
   var d_now:float=vehicle.global_position.distance_to(camera_now.global_position)
   for p in get_tree().get_nodes_in_group("estate_player"):d_now=minf(d_now,vehicle.global_position.distance_to(p.global_position))
   if d_now<FAR_LIMIT:
    timer=0.;refresh();return
 timer+=dt
 if timer<.20:return
 timer=0.;refresh()
func refresh()->void:
 if vehicle.has_driver():
  wanted=[false,false];select(0);return
 if forced>=0:
  wanted=[forced==1,forced==2];select(forced);return
 var cam:=get_viewport().get_camera_3d()
 if not cam:return
 var d:float=vehicle.global_position.distance_to(cam.global_position)
 for p in get_tree().get_nodes_in_group("estate_player"):d=minf(d,vehicle.global_position.distance_to(p.global_position))
 var is_bike:bool=id in PrivateBikeA51.SPECS
 var extra:float=3. if GameState.quality>0 else 0.
 var near_limit:float=(4.5 if is_bike else 5.7)+extra
 var mid_limit:float=(17. if is_bike else 24.)+extra
 var next:int=0 if d<near_limit else 1 if d<mid_limit else 2 if d<FAR_LIMIT else 3
 # Same original hysteresis thresholds, based on requested stable band.
 if absf(d-near_limit)<.45 and desired in [0,1]:next=desired
 if absf(d-mid_limit)<1.0 and desired in [1,2]:next=desired
 var approaching:bool=is_finite(last_distance) and d<last_distance-.05
 last_distance=d
 if approaching and d>=FAR_LIMIT and d<FAR_LIMIT+FAR_PREFETCH:far_elapsed=0.
 # Prefetch when actual camera/player distance is approaching a band edge.
 # Far-outside request only on observed approach; no idle far asset load.
 wanted=[next==1 or (d>=near_limit-NEAR_PREFETCH and d<mid_limit+MID_PREFETCH),next==2 or (d>=mid_limit-MID_PREFETCH and (d<FAR_LIMIT or (approaching and d<FAR_LIMIT+FAR_PREFETCH)))]
 for i in range(2):
  if wanted[i]:_request(i+1)
 select(next)
func _request(lod:int)->void:
 var slot:=lod-1
 if is_instance_valid(lows[slot]) or requested[slot] or retry_after[slot]>0.:return
 var broker:LowRequestBroker
 if _broker_ref!=null:broker=_broker_ref.get_ref() as LowRequestBroker
 if not is_instance_valid(broker) or broker.is_queued_for_deletion():
  broker=LowRequestBroker.new();broker.name="VehicleLowRequestBrokerA51"
  get_tree().root.add_child(broker);_broker_ref=weakref(broker)
 var path:=BASE+id+"-lod"+str(lod)+".glb"
 if broker.request(path,self,lod):
  requested[slot]=true;requests+=1
 else:failures+=1;retry_after[slot]=2.
func _accept_low(lod:int,scene:PackedScene)->void:
 var slot:=lod-1;requested[slot]=false
 if scene==null:
  failures+=1;retry_after[slot]=2.;return
 if is_instance_valid(lows[slot]) or (not wanted[slot] and desired!=lod) or (desired==3 and far_elapsed>=RELEASE_GRACE):
  discarded+=1;return
 if not is_instance_valid(high) or not is_instance_valid(high.get_parent()):discarded+=1;return
 var node:=scene.instantiate() as Node3D
 if node==null:failures+=1;retry_after[slot]=2.;return
 node.name="ReviewedLOD"+str(lod);node.transform=high.transform;node.hide()
 high.get_parent().add_child(node);lows[slot]=node;loads+=1
 _bind_pivots(lod)
 _sync(lod)
 if desired==lod and not vehicle.has_driver():_apply(lod)
func _bind_pivots(lod:int)->void:
 var root:Node3D=lows[lod-1]
 var pair:Array=[]
 if vehicle is PrivateCarA50:
  for key in vehicle.panels:
   var n:=root.find_child(key+"_LOD"+str(lod),true,false) as Node3D
   if n:pair.append([n,vehicle.panels[key].panel])
  for key in vehicle.wheels:
   var source:Node3D=vehicle.wheels[key]
   var n:=root.find_child(str(source.name)+"_LOD"+str(lod),true,false) as Node3D
   if n:pair.append([n,source])
  var steer:=root.find_child("Steering_Wheel_LOD"+str(lod),true,false) as Node3D
  if steer and is_instance_valid(vehicle.steering_wheel):pair.append([steer,vehicle.steering_wheel])
 elif vehicle is PrivateBikeA51:
  for source in [vehicle.fork,vehicle.front_wheel,vehicle.rear_wheel]:
   if not is_instance_valid(source):continue
   var n:=root.find_child(str(source.name)+"_LOD"+str(lod),true,false) as Node3D
   if n:pair.append([n,source])
 bindings[lod-1]=pair
func _sync(lod:int)->void:
 if not is_instance_valid(lows[lod-1]):return
 lows[lod-1].transform=high.transform
 for pair in bindings[lod-1]:
  if is_instance_valid(pair[0]) and is_instance_valid(pair[1]):pair[0].quaternion=pair[1].quaternion
func select(lod:int)->void:
 assert(lod>=0 and lod<=3)
 if vehicle.has_driver():lod=0
 desired=lod
 if lod!=3:far_elapsed=0.
 if lod in [0,3]:_apply(lod);return
 wanted[lod-1]=true
 if is_instance_valid(lows[lod-1]):_apply(lod);return
 _request(lod)
 # Retain last visible model until replacement fully instantiated and synced.
 # Return from intentionally hidden far state to high immediately, no hole.
 if current==3 or current<0:_apply(0)
func _apply(lod:int)->void:
 if lod in [1,2]:
  if not is_instance_valid(lows[lod-1]):return
  _sync(lod)
 if current==lod:return
 # Both changes occur in same main-thread call before next rendering frame.
 for i in range(lows.size()):
  if is_instance_valid(lows[i]):lows[i].visible=(lod==i+1)
 high.visible=lod==0
 current=lod;changes+=1
func _release_lows()->void:
 # Only release when intentionally hidden; active low remains visible.
 if current!=3:return
 for i in range(2):
  if is_instance_valid(lows[i]):
   bindings[i]=[]
   lows[i].queue_free();lows[i]=null;releases+=1
func metrics()->Dictionary:
 var resident:int=0
 for n in lows:
  if is_instance_valid(n):resident+=1
 return {"id":id,"lod":current,"desired_lod":desired,"native_triangles":TRIANGLES[id][current] if current>=0 and current<3 else 0,"switches":changes,"low_nodes":resident,"pending_low_requests":int(requested[0])+int(requested[1]),"load_requests":requests,"low_instantiated":loads,"discarded":discarded,"low_released":releases,"load_failures":failures}
