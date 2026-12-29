extends "res://house_visual_prototype_cache_a115.gd"
## Candidate only: transfer exact chair source visual and original collision
## shape before A53 batching; every R61 wall, doorway and furniture remains.
const ChairOwnershipA112=preload("res://chair_source_ownership_a112.gd")
var seat_source_proof:Dictionary={}
func build()->void:
 super.build();seat_source_proof=ChairOwnershipA112.prepare(self);assert(seat_source_proof.ok,"Exact R61 chair ownership not available")
