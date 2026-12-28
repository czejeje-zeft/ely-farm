extends "res://water_treatment_station_s6.gd"
## A104-specific modal ownership gate; inherited finite treatment unchanged.
class_name WaterTreatmentStationS6A104
var world_guard:Callable
func toggle(who:Vector3)->bool:
 if not is_instance_valid(actor) or not actor.control_enabled or not world_guard.is_valid() or not bool(world_guard.call()):
  last_result={"ok":false,"reason":"Close active menu and return to world control"};last_message=last_result.reason;return false
 return super.toggle(who)
