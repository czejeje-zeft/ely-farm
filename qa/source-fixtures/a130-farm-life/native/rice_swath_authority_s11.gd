extends "res://sim_mechanized_swath_candidate.gd"
class_name RiceSwathAuthorityS11
## Exact physical source swath + authoritative S0 real-step receipt. Preserve
## actual geometry proof, not independently timed work or fake coverage count.
const Proof=preload("res://rice_swath_proof_s11.gd")
var runtime
var active_uid:String=""
var trace:Array=[]
var last_frame:int=-1
var in_finish:bool=false
func bind(shared,split:RiceSplitPortS11,body,source:Dictionary)->bool:
 if shared==null or not shared.ready or not source.get("ok",false) or source.get("source_sha")!=Proof.SOURCE_SHA or source.get("plan_sha")!=Proof.PLAN_SHA or source.get("plot_id")!=shared.registry.RICE or float(source.get("area_m2",0.))!=Proof.AREA:return false
 if source.get("rice_sites",[]).size()!=6 or source.get("reserved_sites",[]).size()!=84 or source.get("tiles",[]).size()!=40:return false
 runtime=shared
 var profile:Dictionary={"combine-harvester":{"method":"combine","asset_sha":Proof.MACHINE_SHA,"asset_path":body.asset_path,"cargo_zone":Proof.TANK,"speed_mps":1.5,"capacity_m2_game_h":Proof.CAPACITY}}
 if not split.configure(shared,self) or not commission(split,body,body.head,body.blade,body.cargo,profile,"combine-harvester"):return false
 active_uid=shared.registry.active(shared.registry.RICE)
 if active_uid.is_empty() or shared.registry.active_record(shared.registry.RICE).get("crop")!="rice_inpari32":return false
 return register_plot(active_uid,source.polygon,source.tiles)
func observe(receipt:Dictionary,real_delta:float,explicit_sleep:bool=false)->int:
 if runtime==null or active_uid.is_empty() or not plots.has(active_uid):return 0
 # Runtime holds the exact current shared-clock receipt; reject caller-crafted
 # payloads even if timestamps superficially happen to be valid.
 if receipt!=runtime.climate.last_receipt or int(receipt.get("to_ms",-1))!=runtime.director.last_game_ms:return 0
 var frame:int=Engine.get_physics_frames()
 if frame<=last_frame or machine.previous_physics_frame!=frame:return 0
 last_frame=frame
 # Fixed source straight route only, unlike arbitrary same-speed motion.
 if absf(machine.global_position.x+150.)>.005 or absf(machine.proof_local_y()-.05)>.015 or machine.global_basis.z.distance_to(Vector3.BACK)>.001 or machine.global_position.z<-84.001 or machine.global_position.z>-67.509:explicit_sleep=true
 var prior:int=int(plots[active_uid].work_game_ms)
 var covered:Dictionary=plots[active_uid].covered.duplicate()
 var gain:int=super.observe(receipt,real_delta,explicit_sleep)
 var now:Dictionary=plots[active_uid]
 if int(now.work_game_ms)>prior:
  var pos:Vector3=machine.global_position
  var vertices:Array=[]
  for p in current_footprint():vertices.append([p.x,p.y])
  var new_tiles:Array=[]
  for i in now.covered:
   if not covered.has(i):new_tiles.append(i)
  new_tiles.sort()
  trace.append({"from_ms":int(receipt.from_ms),"to_ms":int(receipt.to_ms),"dt":real_delta,"physics_frame":frame,"pos":[pos.x,machine.proof_local_y(),pos.z],"distance_m":machine.get_position_delta().dot(machine.global_basis.z.normalized()),"foot":vertices,"new_tiles":new_tiles})
 return gain
func current_proof()->Dictionary:
 var p:Dictionary=plots.get(active_uid,{})
 return {"source_sha":Proof.SOURCE_SHA,"plan_sha":Proof.PLAN_SHA,"machine_sha":Proof.MACHINE_SHA,"cycle_uid":active_uid,"tile_count":40,"area_m2":Proof.AREA,"capacity_m2_game_h":Proof.CAPACITY,"work_game_ms":p.get("work_game_ms",0),"distance_m":p.get("distance_m",0.),"ticks":trace.duplicate(true)}
func finish_registered(tx:String)->Dictionary:
 if in_finish or not plots.has(active_uid) or runtime.registry.active(runtime.registry.RICE)!=active_uid:return {"ok":false,"reason":"invalid active cycle"}
 var proof:=current_proof()
 if not Proof.check_proof(proof,active_uid,runtime.climate.clock.game_ms):return {"ok":false,"reason":"incomplete or unauthenticated source coverage/work"}
 director.pending_proof=proof;in_finish=true
 var r:Dictionary=super.finish_plot(active_uid,tx,false)
 in_finish=false;director.pending_proof={}
 if not r.ok and plots[active_uid].covered.is_empty():trace=[]
 return r
func save_safe()->bool:
 if machine==null or not is_instance_valid(machine):return false
 if machine.mounted or machine.engine_running or absf(machine.actual_driven_speed)>.05 or machine.global_position.distance_to(machine.parked_world_position)>.005:return false
 var p:Dictionary=plots.get(active_uid,{})
 return p.is_empty() or bool(p.committed) or (p.covered.is_empty() and int(p.work_game_ms)==0 and trace.is_empty())
