extends SceneTree
func _initialize()->void:
 call_deferred("test")
func test()->void:
 for id in ["island_tree_01","island_tree_02"]:
  var measure_space:=Node3D.new();root.add_child(measure_space);var scene:=load("res://assets/generated/tree-a26/"+id+"-detail.glb") as PackedScene;var n:=scene.instantiate() as Node3D;measure_space.add_child(n);var actual:=TreeA26Root.measure(n,measure_space);var cached:=TreeA26Root.cached_measure(id)
  assert(not cached.is_empty() and actual.anchor.distance_to(cached.anchor)<.0001,"cached source anchor exact")
  assert(actual.bounds.position.distance_to(cached.bounds.position)<.0001 and actual.bounds.size.distance_to(cached.bounds.size)<.0001,"cached exact source bounds")
  assert(absf(actual.root_radius_p90_m-cached.root_radius_p90_m)<.0001,"cached actual root radius");measure_space.free()
 var tree:=TreeA26.new();root.add_child(tree);tree.build("island_tree_02",6.5,false)
 assert(absf(tree.canopy_offset.z)>1.0,"root not separated from asymmetric canopy center")
 assert(tree.root_radius>.2 and tree.trunk_collision_radius>.18)
 await physics_frame
 var space:=tree.get_world_3d().direct_space_state;var q:=PhysicsRayQueryParameters3D.create(Vector3(-3.,1.,0.),Vector3(3.,1.,0.),1)
 var hit:=space.intersect_ray(q);assert(not hit.is_empty() and hit.collider.name=="Measured trunk collision","actual trunk physics")
 var c:TreeFarA26=tree.far_model.get_child(0);assert(c.get_child_count()==1 and c.images.size()==4);c.update_direction(Vector3(0.,0.,10.));assert(c.current_view==0);c.update_direction(Vector3(10.,0.,0.));assert(c.current_view==1);c.update_direction(Vector3(0.,0.,-10.));assert(c.current_view==2);c.update_direction(Vector3(-10.,0.,0.));assert(c.current_view==3)
 var x:=tree.metrics();assert(x.near_visible or x.mid_visible);print("TREE_A26_ROOT_OK anchor=",x.source_root_anchor," canopy_offset=",x.canopy_offset_m," trunk_collision_radius=",x.trunk_collision_radius_m," directional_billboard_views=4")
 tree.queue_free();quit()
