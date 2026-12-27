extends SceneTree
func _initialize()->void:call_deferred("test")
func test()->void:
 var source=load("res://assets/generated/animals-a21/tevy-cow-lod2.glb") as PackedScene;var n:=source.instantiate() as Node3D;root.add_child(n);await process_frame
 var a:=AnimalA21Bake.make_pose(n,"walk",.0);var b:=AnimalA21Bake.make_pose(n,"walk",.37);var c:=AnimalA21Bake.make_pose(n,"graze",.37)
 var pa:PackedVector3Array=a.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var pb:PackedVector3Array=b.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var pc:PackedVector3Array=c.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var diff:=0.;var diff2:=0.
 for j in range(pa.size()):diff=maxf(diff,pa[j].distance_to(pb[j]));diff2=maxf(diff2,pa[j].distance_to(pc[j]))
 print("ANIMAL_A21_FAR_BAKE delta walk=",diff," graze=",diff2," bounds=",a.get_aabb())
 assert(diff>.05 and diff2>.10);assert(a.get_aabb().size.y>1.0 and a.get_aabb().size.y<2.1);n.queue_free();await process_frame;quit()
