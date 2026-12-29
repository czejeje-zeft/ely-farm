extends Node
class_name RiceClockHandoffS12
## Same actual shared clock receipt for the real machine movement and crop
## ledger. Explicitly staged until the actual world seat/controller is bound.
var runtime
var body
var swath:RiceSwathAuthorityS11
var active:bool=false
var last_frame:int=-1
var last_receipt:Dictionary={}
var apply_kitchen:Callable
func configure(shared,machine,authority:RiceSwathAuthorityS11,kitchen_callback:Callable=Callable())->bool:
 if shared==null or not shared.ready or not is_instance_valid(machine) or authority==null or authority.runtime!=shared or authority.machine!=machine:return false
 runtime=shared;body=machine;swath=authority;apply_kitchen=kitchen_callback;return true
func start()->bool:
 if active or runtime==null or not is_instance_valid(body) or not body.has_driver() or not body.engine_running or runtime.director.last_game_ms!=runtime.climate.clock.game_ms:return false
 if not runtime.climate.claim_physics_clock(self):return false
 active=true;last_frame=-1
 # The most recent idle frame has already been consumed. Anchor both physical
 # and clock provenance to that exact instant before first actual movement.
 swath.last_ms=runtime.director.last_game_ms;swath.previous=body.global_position
 return true
func step(command:float,dt:float,operator_present:bool,explicit_sleep:bool=false)->Dictionary:
 if not active or runtime==null or not is_instance_valid(body) or not Engine.is_in_physics_frame() or Engine.get_physics_frames()<=last_frame:return {"ok":false,"reason":"physics ownership"}
 last_frame=Engine.get_physics_frames()
 # Fixed approved field-only source route; actual machine refuses leaving it.
 var safe:float=clampf(command,-1.,1.5) if operator_present and not explicit_sleep else 0.
 if not is_finite(safe) or not is_finite(dt) or dt<=0. or dt>.1:return {"ok":false,"reason":"invalid command"}
 var next:Vector3=body.global_position+body.global_basis.z*safe*dt
 if absf(next.x+150.)>.005 or next.z<-84.001 or next.z>-67.509:safe=0.
 var motion:Dictionary=body.drive_tick(safe,dt)
 if not motion.get("ok",false) or not runtime.climate.advance_owned(self,dt):return {"ok":false,"reason":"source drive/clock"}
 var rec:Dictionary=runtime.climate.last_receipt
 var applied:Dictionary=runtime.consume_receipt(rec)
 if not applied.ok:return applied
 if apply_kitchen.is_valid():apply_kitchen.call(applied.get("kitchen_receipts",[]))
 var gain:=swath.observe(rec,dt,explicit_sleep or not operator_present or body.get_slide_collision_count()>0)
 last_receipt=rec.duplicate(true)
 return {"ok":true,"gained":gain,"receipt":last_receipt,"collision_count":body.get_slide_collision_count()}
func stop()->bool:
 if not active or not is_instance_valid(body) or body.has_driver() or body.engine_running or not swath.save_safe():return false
 if not runtime.climate.release_physics_clock(self):return false
 active=false;return true
func _exit_tree()->void:
 if active and runtime!=null:runtime.climate.release_physics_clock(self)
 active=false
