extends TractorA18Mount
class_name BikeA51Mount
func prompt()->String:return "Mount motorcycle" if not vehicle.has_driver() else "Occupied"
