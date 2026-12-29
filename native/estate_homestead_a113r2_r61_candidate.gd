extends EstateHomesteadA30
## Exact R5.1 house layout and external homestead behavior; R6.1 art only.
const Builder=preload("res://house_a112_interior_r61_candidate.gd")
func _ready()->void:
 position+=Vector3(.5,.04,0.);rendered=DisplayServer.get_name()!="headless";high=request_detail;rng.seed=712323
 house=Builder.new();add_child(house);house.build();garden=Node3D.new();garden.name="Canonical private courtyard";add_child(garden)
 terrain();stepping_stones()
 if rendered:landscape();lawn()
