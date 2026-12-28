extends Node3D
const Grass=preload("res://grass_a57_field.gd")
const Ground=preload("res://ground_a57.gd")
var entries:Array=[]
func _ready()->void:
 call_deferred("export_models")
func write_model(root:Node3D,path:String,meta:Dictionary)->void:
 var d:=GLTFDocument.new();var s:=GLTFState.new();assert(d.append_from_scene(root,s)==OK);assert(d.write_to_filesystem(s,path)==OK);meta["file"]=path.get_file();entries.append(meta);root.queue_free()
func export_models()->void:
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M1/ground-a57/specimens");DirAccess.make_dir_recursive_absolute(out);var gen:=Grass.new();gen.lawn=true;add_child(gen)
 for v in range(4):
  for lod in range(3):
   var mesh:ArrayMesh=gen.mesh_for(v,lod);var mat:=StandardMaterial3D.new();mat.albedo_texture=load("res://assets/generated/grass-a24/bermuda-leaf-%d-color.png"%(9+v%2));mat.normal_enabled=true;mat.normal_texture=load("res://assets/generated/grass-a24/bermuda-leaf-%d-normal.png"%(9+v%2));mat.vertex_color_use_as_albedo=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.roughness=.88;mesh.surface_set_material(0,mat);var root:=Node3D.new();root.name="Lawn%d_LOD%d"%[v,lod];add_child(root);var node:=MeshInstance3D.new();node.mesh=mesh;root.add_child(node);var stats:Dictionary=gen.mesh_stats[str(v)+":"+str(lod)].duplicate();stats["runtime_material"]="grass_a57_leaf.gdshader wind/lighting; static GLB uses source color and normal preview";write_model(root,out.path_join("grass-%d-lod%d.glb"%[v,lod]),stats)
 var g:=Ground.new();g.lab=true;add_child(g);g.min_corner=Vector2(-2.,-2.);g.extent=Vector2(4.,4.);g.init_maps();var mat:=StandardMaterial3D.new();mat.albedo_texture=load("res://assets/generated/pasture-a22/Grass001-color.jpg");mat.normal_enabled=true;mat.normal_texture=load("res://assets/generated/pasture-a22/Grass001-normalgl.jpg");mat.roughness=.91;var root:=Node3D.new();root.name="ActualRelief4x4m";add_child(root);var node:=MeshInstance3D.new();node.mesh=g.terrain_mesh(g.min_corner,g.extent,.15,mat);root.add_child(node);write_model(root,out.path_join("terrain-relief.glb"),{"triangles":g.triangles,"vertices":g.vertices,"height_range_m":[g.height_min,g.height_max],"runtime_material":"actual multi-layer PBR is courtyard_a57_ground.gdshader; GLB uses one static scan"})
 var f:=FileAccess.open(out.path_join("manifest.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"specimens":entries,"actual_geometry":true},"\t"));f.close();print("A57_EXPORTED_MODELS ",entries.size());get_tree().quit()
