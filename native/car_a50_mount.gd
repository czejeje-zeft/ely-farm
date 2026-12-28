extends TractorA18Mount
class_name CarA50Mount
func prompt()->String:return "Enter driver seat" if not vehicle.has_driver() else "Occupied"
func toggle(actor_world:Vector3)->bool:
 if not vehicle.driver_door.opened or vehicle.driver_door.moving:last_message="Open driver door first";return false
 return super.toggle(actor_world)
