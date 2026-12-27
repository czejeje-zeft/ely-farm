extends SceneTree
func _initialize()->void:
 call_deferred("test")
func test()->void:
 var field:=GrassA24Field.new();root.add_child(field)
 field.high=false
 for v in range(2):
  for lod in range(3):
   var mesh:=field.tile_mesh(v,lod);var stat:Dictionary=field.mesh_stats["%d-%d"%[v,lod]]
   assert(mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)==int(stat.triangles)*3)
   var arrays:=mesh.surface_get_arrays(0);assert(arrays[Mesh.ARRAY_VERTEX].size()>0 and arrays[Mesh.ARRAY_NORMAL].size()==arrays[Mesh.ARRAY_VERTEX].size())
   assert(mesh.get_aabb().size.y>.022 and mesh.get_aabb().size.y<.14)
   var material:=mesh.surface_get_material(0) as ShaderMaterial
   assert(material.get_shader_parameter("leaf_color")!=null and material.get_shader_parameter("leaf_normal")!=null)
 field.high=true;var high:=field.tile_mesh(0,0);assert(high.surface_get_array_index_len(0)==1100*4*4*3)
 field.build(4.,4.,false,func(p:Vector3)->bool:return absf(p.x)>.5)
 var initial:Array=field.sites.duplicate(true);assert(initial.size()>0 and initial.size()<64)
 var cam:=Camera3D.new();root.add_child(cam);cam.position=Vector3(0,1.68,1.5);cam.make_current();field.update_lod(true)
 var a:Dictionary=field.metrics();cam.position=Vector3(4.,1.68,0.);field.update_lod(true);var b:Dictionary=field.metrics()
 assert(initial==field.sites and a.stable_tiles==b.stable_tiles and a.triangles!=b.triangles)
 for site in field.sites:assert(absf(site.pos.x)>.5)
 print("GRASS_A24_GEOMETRY_OK physical_opaque_blades=",field.AMOUNTS[0]," stable_tiles=",initial.size()," triangle_lod_changed=",a.triangles!=b.triangles)
 field.queue_free();cam.queue_free();quit()
