extends Node3D
const Base="res://assets/generated/vehicles-a38/"
const IDS=["flagship-luxury-saloon","luxury-suv","desert-performance-pickup","race-sport-bike","jump-dirt-bike","grand-touring-bike"]
var actor:EstatePlayer
var observer:Camera3D
var fleet_root:Node3D
var vehicles:Dictionary={}
var controllers:Dictionary={}
var failures:int=0
var baseline:bool=false
var startup_only:bool=false
func check(ok:bool,label:String)->void:
 if ok:print("PASS ",label)
 else:failures+=1;push_error("FAIL "+label)
func _ready()->void:
 baseline="--baseline" in OS.get_cmdline_user_args();startup_only="--startup" in OS.get_cmdline_user_args()
 call_deferred("run")
func bounds(root:Node3D)->AABB:
 var first:=true;var b:=AABB()
 for m:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  if not m.mesh or not m.is_visible_in_tree():continue
  var a:=m.global_transform*m.mesh.get_aabb()
  b=a if first else b.merge(a);first=false
 return b
func tris(root:Node3D)->int:
 var count:int=0
 for m:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  if not m.mesh or not m.is_visible_in_tree():continue
  for i in range(m.mesh.get_surface_count()):
   var a:Array=m.mesh.surface_get_arrays(i)
   count+=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3
 return count
func build_fleet()->bool:
 fleet_root=Node3D.new();add_child(fleet_root);vehicles={};controllers={}
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Base+"manifest.json"))
 for i in range(IDS.size()):
  var id:String=IDS[i];var entry:Dictionary={}
  for row in data.entries:
   if row.file==id+".glb":entry=row;break
  if entry.is_empty():return false
  var holder:=Node3D.new();holder.position=Vector3(-150.+60.*i,0.,0.);holder.name=id;fleet_root.add_child(holder)
  var model:Node3D=(load(Base+entry.file) as PackedScene).instantiate() as Node3D;holder.add_child(model)
  for n:Node3D in model.find_children("*","Node3D",true,false):
   if str(n.name).ends_with("_LOD1") or str(n.name).ends_with("_LOD2") or str(n.name).begins_with("COL_"):n.hide()
  var b:=bounds(model);var correction:=holder.to_local(Vector3(b.get_center().x,b.position.y,b.get_center().z));model.position-=correction
  var size:=b.size;var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0
  var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(size.x*.74,size.y*.35,size.z*.94);cs.shape=sh;cs.position.y=size.y*.18;body.add_child(cs)
  var upper:=CollisionShape3D.new();var up:=BoxShape3D.new();up.size=Vector3(size.x*.65,size.y*.55,size.z*.42);upper.shape=up;upper.position.y=size.y*.58;body.add_child(upper);holder.add_child(body)
  var panels:Dictionary={}
  for name in entry.hinges:
   var source:=model.find_child(name,true,false) as MeshInstance3D
   if not source or not source.mesh:continue
   var hinge:=VehiclePanelA49.new();hinge.configure(source,entry.hinges[name],name);source.add_child(hinge);panels[name]=hinge
  var v
  if i<3:v=PrivateCarA50.new();v.configure(id,holder,size,panels)
  else:v=PrivateBikeA51.new();v.configure(id,holder,size)
  fleet_root.add_child(v);vehicles[id]=v
  var lod=VehicleLodA51Baseline.new() if baseline else VehicleLodA51.new()
  lod.configure(v,v.model,id);v.add_child(lod);controllers[id]=lod
 return true
func rss_kb()->int:
 var proc:=FileAccess.get_file_as_string("/proc/self/status")
 for line in proc.split("\n"):
  if line.begins_with("VmRSS:"):return int(line.get_slice(":",1).strip_edges().split(" ",false)[0])
 return -1
func count_lows()->int:
 var total:int=0
 for c in controllers.values():
  for n in c.lows:
   if is_instance_valid(n):total+=1
 return total
func cache_count()->int:
 var n:int=0
 for id in IDS:
  for k in [1,2]:
   if ResourceLoader.has_cached(VehicleLodA51.BASE+id+"-lod"+str(k)+".glb"):n+=1
 return n
func frame(count:int=1)->void:
 for i in range(count):await get_tree().process_frame
func physics(count:int)->void:
 for i in range(count):await get_tree().physics_frame
func set_distance(v:Node3D,d:float)->void:
 observer.global_position=v.global_position+Vector3(0,0,d)
 actor.global_position=observer.global_position
 observer.make_current()
func visible_count(c)->int:
 var n:int=1 if c.high.visible else 0
 for model in c.lows:
  if is_instance_valid(model) and model.visible:n+=1
 return n
func wait_lod(c,tier:int,max_frames:int=600)->bool:
 for i in range(max_frames):
  if c.current==tier:return true
  if c.desired!=3 and visible_count(c)!=1:return false
  await get_tree().process_frame
 return false
func wait_broker_idle(ms:int=10000)->bool:
 var deadline:int=Time.get_ticks_msec()+ms
 while Time.get_ticks_msec()<deadline:
  if get_tree().get_nodes_in_group("vehicle_low_request_brokers").is_empty():return true
  await get_tree().process_frame
 return get_tree().get_nodes_in_group("vehicle_low_request_brokers").is_empty()
func source_aux_ids(v)->Dictionary:
 var out:Dictionary={"seated_driver":v.seated_driver.get_instance_id(),"human":v.seated_driver.human.get_instance_id(),"skeleton":v.seated_driver.skeleton.get_instance_id(),"seat_body":v.seat_target.body.get_instance_id()}
 if v is PrivateCarA50:
  out["steering"]=v.steering_wheel.get_instance_id()
  for k in v.wheels:out[k]=v.wheels[k].get_instance_id()
  for k in v.panels:out[k]=[v.panels[k].panel.get_instance_id(),v.panels[k].collider.get_instance_id()]
 elif v is PrivateBikeA51:
  out["fork"]=v.fork.get_instance_id();out["front"]=v.front_wheel.get_instance_id();out["rear"]=v.rear_wheel.get_instance_id();out["rider_shape"]=v.rider_shape.get_instance_id()
 return out
func source_collision_ids(v)->Array:
 var out:Array=[]
 for child in v.get_children():
  if child is CollisionShape3D:out.append([child.get_instance_id(),child.shape.get_instance_id()])
 return out
func run()->void:
 GameState.quality=0
 var floor:=StaticBody3D.new();add_child(floor);var cs:=CollisionShape3D.new();floor.add_child(cs);var shape:=BoxShape3D.new();shape.size=Vector3(500,.2,500);cs.shape=shape;cs.position.y=-.1
 actor=EstatePlayer.new();add_child(actor);actor.set_physics_process(false);actor.global_position=Vector3(0,0,200);actor.interaction_enabled=true
 observer=Camera3D.new();add_child(observer);observer.position=Vector3(0,0,200);observer.make_current()
 var started:=Time.get_ticks_msec()
 if not build_fleet():check(false,"actual six source vehicles");get_tree().quit(1);return
 var construction_ms:=Time.get_ticks_msec()-started
 await physics(6);await frame(4)
 print("STARTUP_MEASURE ",JSON.stringify({"baseline":baseline,"construction_ms":construction_ms,"current_rss_kib":rss_kb(),"low_nodes":count_lows(),"cached_low_scenes":cache_count(),"six_high_source":vehicles.size()}))
 if "--continue-parked" in OS.get_cmdline_user_args():
  var saved=JSON.parse_string(FileAccess.get_file_as_string("user://vehicle-lazy-parked.json"))
  var okay:bool=saved is Dictionary
  if okay:
   for id in IDS:
    var v=vehicles[id]
    okay=okay and saved.has(id) and v.restore_parked(saved[id]) and v.global_position.is_equal_approx(Vector3(saved[id].position[0],saved[id].position[1],saved[id].position[2])) and is_equal_approx(float(v.odometer),float(saved[id].odometer))
  check(okay and count_lows()==0,"separate-process real parked Continue restores six vehicle positions/odometer with zero eager lows")
  var cont=controllers[IDS[0]];cont.forced=1;cont.refresh()
  check(visible_count(cont)==1 and await wait_lod(cont,1),"separate-process Continue source tier loaded while high remains visible")
  fleet_root.free();vehicles={};controllers={}
  check(await wait_broker_idle() and cache_count()==0,"separate-process Continue teardown leaves no pending low load tokens")
  print("RESULT failures=",failures);get_tree().quit(0 if failures==0 else 1);return
 if "--burst" in OS.get_cmdline_user_args():
  for v in controllers.values():v.forced=1;v.refresh()
  var previous_count:int=count_lows();var deadline:int=Time.get_ticks_msec()+12000;var okay:=true
  while count_lows()<6 and Time.get_ticks_msec()<deadline:
   await get_tree().process_frame
   var n:=count_lows();okay=okay and n-previous_count<=1;previous_count=n
   for v in controllers.values():okay=okay and visible_count(v)==1
  check(okay and count_lows()==6,"actual six simultaneous prefetches materialized at most one low source per frame, no visible gaps")
  for v in controllers.values():v.forced=2;v.refresh()
  deadline=Time.get_ticks_msec()+12000;previous_count=count_lows();okay=true
  while count_lows()<12 and Time.get_ticks_msec()<deadline:
   await get_tree().process_frame
   var n:=count_lows();okay=okay and n-previous_count<=1;previous_count=n
   for v in controllers.values():okay=okay and visible_count(v)==1
  check(okay and count_lows()==12,"actual six simultaneous LOD2 completions serialized and high/LOD1 fallback retained")
  for v in controllers.values():v.forced=3;v.refresh()
  await frame(195)
  check(count_lows()==0 and await wait_broker_idle(),"actual burst model resources released after far grace")
  print("RESULT failures=",failures);get_tree().quit(0 if failures==0 else 1);return
 if "--quit-pending" in OS.get_cmdline_user_args():
  var pending=controllers[IDS[0]];pending.forced=1;pending.refresh()
  check(pending.requested[0] and pending.current==0,"application quits with live threaded request and visible high fallback")
  get_tree().quit(0 if failures==0 else 1);return
 if startup_only:
  check(count_lows()==(12 if baseline else 0),"measured exact initial low-node count")
  get_tree().quit(0 if failures==0 else 1);return
 if baseline:push_error("baseline intended startup only");get_tree().quit(1);return
 check(count_lows()==0 and cache_count()==0 and vehicles.size()==6,"actual all six high source built; zero eager low nodes/cache")
 var source_models:Dictionary={};var source_hulls:Dictionary={};var source_aux:Dictionary={}
 for id in IDS:
  source_models[id]=vehicles[id].model.get_instance_id();source_hulls[id]=source_collision_ids(vehicles[id]);source_aux[id]=source_aux_ids(vehicles[id]);controllers[id].forced=3;controllers[id].refresh()
 # Real source tiers all six: prefetch, switch without gap, grace release.
 for id in IDS:
  var v=vehicles[id];var c=controllers[id];c.forced=-1
  var near:float=4.5 if id in PrivateBikeA51.SPECS else 5.7
  var mid:float=17. if id in PrivateBikeA51.SPECS else 24.
  set_distance(v,near-1.);c.refresh()
  check(c.current==0 and visible_count(c)==1 and c.requested[0],"actual high visible while async prefetched near "+id)
  for i in range(600):
   if is_instance_valid(c.lows[0]):break
   await get_tree().process_frame
  check(is_instance_valid(c.lows[0]) and c.current==0,"prefetch ready without hiding high "+id)
  set_distance(v,near+2.);c.refresh()
  check(await wait_lod(c,1),"actual LOD1 switch "+id)
  check(tris(c.lows[0])==VehicleLodA51.TRIANGLES[id][1],"actual source LOD1 triangles "+id)
  set_distance(v,mid+2.);c.refresh()
  check(visible_count(c)==1 and c.current in [1,2],"old visible tier retained until LOD2 "+id)
  check(await wait_lod(c,2),"actual LOD2 switch "+id)
  check(tris(c.lows[1])==VehicleLodA51.TRIANGLES[id][2],"actual source LOD2 triangles "+id)
  set_distance(v,120.);c.refresh()
  check(c.current==3 and visible_count(c)==0 and is_instance_valid(c.lows[1]),"far hide intentional but grace retains cache "+id)
  await frame(195)
  check(not is_instance_valid(c.lows[0]) and not is_instance_valid(c.lows[1]),"far grace released both independent low nodes "+id)
  set_distance(v,mid+2.);await frame(1)
  check(visible_count(c)==1 and c.current in [0,2],"rapid >105m reentry no visible gap "+id)
  check(await wait_lod(c,2),"return loads correct tier "+id)
  c.forced=3;c.refresh();set_distance(v,120.);await frame(195)
  check(v.model.get_instance_id()==source_models[id] and source_collision_ids(v)==source_hulls[id] and source_aux_ids(v)==source_aux[id],"high model/hull/panel/rig/wheel identities unchanged "+id)
 # Actual car door source panel & mounted controller (not stub).
 var car:PrivateCarA50=vehicles[IDS[0]];var c=controllers[IDS[0]];c.forced=-1
 actor.global_position=car.driver_door.focus_world()+Vector3(1.,0.,0.)
 check(car.driver_door.toggle(actor.global_position),"actual source driver door opens")
 for i in range(100):
  if not car.driver_door.moving:break
  await get_tree().physics_frame
 var source_door:Quaternion=car.driver_door.panel.quaternion
 set_distance(car,12.);c.refresh();check(await wait_lod(c,1),"open door car actual low tier")
 var low_door:=c.lows[0].find_child("Door_FL_LOD1",true,false) as Node3D
 check(low_door!=null and low_door.quaternion.is_equal_approx(source_door),"exact low door quaternion synchronized")
 actor.global_position=car.seat_target.global_position+Vector3(.7,0,0)
 check(car.seat_target.toggle(actor.global_position),"actual car source mount interaction")
 check(car.has_driver() and c.current==0 and car.model.get_instance_id()==source_models[IDS[0]] and car.seated_driver.visible,"mounted car immediately high, retained actual rig")
 for i in range(100):
  if not car.driver_door.moving:break
  await get_tree().physics_frame
 car.ignition()
 var wheel_before:Quaternion=car.wheels.wheel_FL.quaternion
 Input.action_press("forward");Input.action_press("right");await physics(90);Input.action_release("forward");Input.action_release("right");await physics(150)
 check(car.odometer>.1 and not car.wheels.wheel_FL.quaternion.is_equal_approx(wheel_before) and c.current==0,"actual car source drove with wheel/steering updates while high retained")
 check(car.seated_driver.contacts.size()>0,"actual seated driver grip target updates retained")
 check(car.dismount(),"actual source car exit")
 actor.set_physics_process(false);observer.make_current();set_distance(car,12.);c.refresh();check(await wait_lod(c,1),"parked car low after real driving")
 var wheel_low:=c.lows[0].find_child("Wheel_FL_LOD1",true,false) as Node3D
 check(wheel_low!=null and wheel_low.quaternion.is_equal_approx(car.wheels.wheel_FL.quaternion),"actual parked wheel quaternion retained on low mesh")
 var steering_low:=c.lows[0].find_child("Steering_Wheel_LOD1",true,false) as Node3D
 check(steering_low!=null and steering_low.quaternion.is_equal_approx(car.steering_wheel.quaternion) and source_aux_ids(car)==source_aux[IDS[0]],"actual low steering matches unchanged high source pivots and driver rig")
 # Actual bike source mounted rig and wheels/fork.
 var bike:PrivateBikeA51=vehicles[IDS[3]];var bctl=controllers[IDS[3]];bctl.forced=-1
 set_distance(bike,10.);bctl.refresh();check(await wait_lod(bctl,1),"actual source bike LOD1 pre-mount")
 actor.global_position=bike.seat_target.global_position+Vector3(.5,0,0)
 check(bike.seat_target.toggle(actor.global_position),"actual source bike mount")
 check(bike.has_driver() and bctl.current==0 and bike.seated_driver.visible,"mounted bike instantly source high")
 bike.ignition();Input.action_press("forward");Input.action_press("right");await physics(80);Input.action_release("forward");Input.action_release("right");Input.action_press("back");await physics(100);Input.action_release("back")
 check(bike.odometer>.1 and absf(bike.front_spin)>0. and bctl.current==0 and bike.seated_driver.contacts.size()>0,"actual bike drive, wheel/fork, rider grip update while high")
 check(bike.dismount(),"actual bike source dismount")
 actor.set_physics_process(false);observer.make_current()
 set_distance(bike,10.);bctl.refresh();check(await wait_lod(bctl,1),"actual bike low after riding")
 var fork_low:=bctl.lows[0].find_child("Fork_LOD1",true,false) as Node3D
 var front_low:=bctl.lows[0].find_child("Wheel_Front_LOD1",true,false) as Node3D
 var rear_low:=bctl.lows[0].find_child("Wheel_Rear_LOD1",true,false) as Node3D
 check(fork_low!=null and front_low!=null and rear_low!=null and fork_low.quaternion.is_equal_approx(bike.fork.quaternion) and front_low.quaternion.is_equal_approx(bike.front_wheel.quaternion) and rear_low.quaternion.is_equal_approx(bike.rear_wheel.quaternion) and source_aux_ids(bike)==source_aux[IDS[3]],"actual parked bike fork/wheel low pivots match unchanged original source rig")
 var saved:Dictionary={}
 for id in IDS:saved[id]=vehicles[id].parked_snapshot()
 var f:=FileAccess.open("user://vehicle-lazy-parked.json",FileAccess.WRITE);f.store_string(JSON.stringify(saved));f.close()
 # Pending broker requests must survive old-owner destruction without stale
 # node injection. Request a released remote tier and destroy immediately.
 var remote=controllers[IDS[2]];remote.forced=1;remote.refresh()
 fleet_root.free();vehicles={};controllers={}
 # Recreate immediately with the old broker possibly still resolving.
 # Its weak old owner must never receive newly constructed low nodes.
 actor.global_position=Vector3(0,0,200);observer.global_position=actor.global_position
 if not build_fleet():check(false,"actual fresh source fleet");get_tree().quit(1);return
 var rd=JSON.parse_string(FileAccess.get_file_as_string("user://vehicle-lazy-parked.json"))
 var restored:=true
 for id in IDS:restored=restored and vehicles[id].restore_parked(rd[id])
 check(restored and count_lows()==0,"actual parked file restore fresh source fleet no eager lows")
 var fresh=controllers[IDS[2]];fresh.forced=1;fresh.refresh();fresh.forced=2;fresh.refresh();fresh.forced=1;fresh.refresh()
 check(visible_count(fresh)==1 and await wait_lod(fresh,1),"rapid conflicting low requests keep visible model and resolve newest tier")
 check(await wait_broker_idle(),"orphan and stale brokers consume requests and self-remove")
 check(fresh.loads<=2 and fresh.failures==0 and visible_count(fresh)==1 and not fresh.requested[0] and not fresh.requested[1],"fresh scene no duplicate low roots or pending request leak")
 print("FINAL_MEASURE ",JSON.stringify({"fresh_low_nodes":count_lows(),"cached_low_scenes":cache_count(),"current_rss_kib":rss_kb(),"metrics":fresh.metrics()}))
 fleet_root.free();vehicles={};controllers={}
 check(await wait_broker_idle() and cache_count()==0,"final world destruction releases all low scene refs and broker tickets")
 print("RESULT failures=",failures)
 get_tree().quit(0 if failures==0 else 1)
