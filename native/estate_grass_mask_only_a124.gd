extends EstateGrassA50
## Preserve canonical A50 exclusion and image semantics; only skip obsolete A43 renderer.
func _ready()->void:
 var t:=load("res://assets/generated/world/vegetation-mask.png") as Texture2D
 assert(t!=null)
 mask=t.get_image()
 if mask.is_compressed():mask.decompress()
 assert(mask.get_size()==Vector2i(1600,1000))
 set_process(false)
func obsolete_visual_receipt()->Dictionary:
 return {"mask":str(mask.get_size()),"legacy_multimeshes":geom_batches.size(),"legacy_materials":materials.size(),"generator":is_instance_valid(generator),"children":get_child_count(),"legacy_capacity_skipped":4600}
