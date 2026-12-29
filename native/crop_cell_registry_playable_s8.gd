extends "res://crop_cell_playable_s4.gd"
class_name CropCellRegistryPlayableS8
## Production successor of the existing exact A47 paired maize visual cell.
## It intentionally permits maize replant only until rotation-specific
## source models and crate/logistics have passed native visual integration.
const S8Control=preload("res://crop_registry_interaction_s8.gd")
const S8Registry=preload("res://sim_crop_plot_registry_s8.gd")
var registry_control:S8Control=S8Control.new()
var registry:S8Registry
var binding_ok:bool=false
func configure_registry(r:S8Registry)->bool:
 if r==null or r.director!=runtime.director:return false
 registry=r
 return true
func _ready()->void:
 super._ready()
 binding_ok=registry_control.bind(runtime,registry,actor,self)
 if not binding_ok:push_error("S8 paired source field binding failed")
 else:
  last_work_receipt_ms=registry_control.last_ms;sync_projection(false)
func active_cycle_id()->String:return registry.active(S8Registry.MAIZE) if registry!=null else PLOT_ID
func selected_phase()->String:
 if registry==null:return "empty"
 var q:Dictionary=registry.active_record(S8Registry.MAIZE)
 if q.is_empty() or (q.ended and registry.prepared(str(q.id))):return "empty"
 if q.ended:return "harvested"
 var d:float=float(q.dev)
 if d<7.:return "sown"
 if d<18.:return "seedling"
 if d<48.:return "vegetative"
 if d<84.:return "reproductive"
 return "mature"
func prompt()->String:
 return registry_control.prompt() if binding_ok else "Crop binding unavailable"
func toggle(actor_world:Vector3)->bool:
 input_calls+=1
 if not binding_ok:return false
 var r:bool=registry_control.action(actor_world)
 last_message=registry_control.message
 sync_projection()
 action_results.append({"op":"registered-crop-action","ok":r,"reason":last_message})
 return r
func sync_projection(emit_harvest:bool=true)->void:
 work_active=not registry_control.mode.is_empty()
 worked_seconds=registry_control.work_seconds()
 var uid:=registry.active(S8Registry.MAIZE)
 var q:Dictionary=registry.active_record(S8Registry.MAIZE)
 if q.get("ended",false) and harvested_receipt.get("plot_id")!=uid:
  for event in runtime.director.events.values():
   if event.get("kind")=="harvest" and event.get("details",{}).get("crop_receipt",{}).get("plot_id")==uid:
    var receipt:Dictionary=event.details.crop_receipt
    if harvested_receipt.get("event_id")!=receipt.event_id:
     harvested_receipt=receipt.duplicate(true)
     if emit_harvest:harvest_ready.emit(receipt)
 elif not q.get("ended",false):harvested_receipt={}
 sync_visual()
func consume_live_receipt(receipt:Dictionary,explicit_sleep:bool=false)->void:
 if not binding_ok:return
 if not receipt.is_empty():registry_control.consume_live_receipt(receipt,explicit_sleep)
 last_work_receipt_ms=registry_control.last_ms
 sync_projection()
func flush_registered_work()->bool:
 if not binding_ok:return false
 if not registry_control.pause():return false
 sync_projection();return true
