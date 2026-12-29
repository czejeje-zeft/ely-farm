extends Node3D
class_name EstateInteractable
## Shared contract for raycast interactions; specialized objects own physics/state.
var last_message:String=""
func prompt()->String:
	return ""
func toggle(_actor_world:Vector3)->bool:
	return false
func state()->Dictionary:
	return {}
func restore(_data:Dictionary)->bool:
	return false

func interaction_animation()->String:
	return "Interact"

func interaction_audio()->String:
	return "gate"
