extends RefCounted
## Called after exact R5.1 source furnishings and BEFORE A53 static batch.
## The actual chair source visual and original collision SHAPE are moved to
## one AnimatableBody3D, never duplicated or unhidden after merge.
const ID="dining-seat-0"
const ASSET="dining_chair_02.glb"
static func prepare(h:HouseA15Builder)->Dictionary:
 if not h.has_method("anchor_a100"):return {"ok":false,"reason":"No actual source anchors"}
 var ar:Dictionary=h.call("anchor_a100",ID);var b:AABB=ar.aabb;var expected:Transform3D=h.global_transform*Transform3D(ar.basis,ar.position)
 var visual:Node3D=null;var original:StaticBody3D=null;var shape:CollisionShape3D=null
 for child in h.interior.get_children():
  if child is StaticBody3D:
   var body:=child as StaticBody3D
   for s in body.find_children("*","CollisionShape3D",false,false):
    var c:=s as CollisionShape3D
    if c.shape is BoxShape3D and c.global_position.distance_to(h.to_global(b.get_center()))<.008 and (c.shape as BoxShape3D).size.distance_to(b.size)<.020:
     assert(original==null,"unique exact source chair collision");original=body;shape=c
  elif child is Node3D:
   var candidate:=child as Node3D
   if candidate.global_position.distance_to(expected.origin)>.002 or candidate.global_transform.basis.x.distance_to(expected.basis.x)>.002 or candidate.global_transform.basis.z.distance_to(expected.basis.z)>.002:continue
   var found:bool=false
   for n in candidate.find_children("*","Node3D",true,false):
    if n.scene_file_path.ends_with(ASSET):found=true
   if found:
    assert(visual==null,"unique actual chair source wrapper");visual=candidate
 if not is_instance_valid(original) or not is_instance_valid(visual) or not is_instance_valid(shape):return {"ok":false,"reason":"Exact chair source wrapper/collision not found"}
 var meshes:=visual.find_children("*","MeshInstance3D",true,false);if meshes.size()!=1 or not meshes[0].is_visible_in_tree():return {"ok":false,"reason":"Source chair visual hidden or batched"}
 var vt:=visual.global_transform;var st:=shape.global_transform;var rid:=shape.shape.get_instance_id();var dyn:=AnimatableBody3D.new();dyn.name="MovableDiningSeat0";dyn.sync_to_physics=false;dyn.collision_layer=original.collision_layer;dyn.collision_mask=original.collision_mask;h.interior.add_child(dyn);dyn.global_transform=original.global_transform
 shape.reparent(dyn,true);visual.reparent(dyn,true);original.collision_layer=0;original.collision_mask=0;original.queue_free()
 assert(shape.shape.get_instance_id()==rid and shape.global_transform.is_equal_approx(st) and visual.global_transform.is_equal_approx(vt))
 dyn.set_meta("actual_chair_source_id",ID);dyn.set_meta("actual_chair_original_transform",dyn.global_transform);dyn.set_meta("actual_chair_source_bounds",b);dyn.set_meta("actual_chair_source_wrapper",visual);dyn.set_meta("actual_chair_collision_shape",shape)
 h.set_meta("seating_source_body",dyn)
 return {"ok":true,"actual_source_id":ID,"actual_source_asset":ASSET,"same_original_shape_and_visual":true,"shape_global_unchanged":true,"visual_global_unchanged":true,"dynamic_ancestor":str(dyn.get_path()),"original_empty_body_disabled":true,"actual_shape_size":str((shape.shape as BoxShape3D).size),"actual_source_scale":str(visual.global_transform.basis.get_scale())}
