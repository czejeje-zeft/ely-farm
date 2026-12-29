extends EstateHomesteadA30
const Builder=preload("res://house_a115_r61_seating_overlay.gd")
func _ready()->void:
 position+=Vector3(.5,.04,0.);rendered=DisplayServer.get_name()!="headless";high=request_detail;rng.seed=712323
 house=Builder.new();add_child(house);house.build();garden=Node3D.new();garden.name="Canonical private courtyard";add_child(garden)
 terrain();stepping_stones()
 if rendered:landscape();lawn()
