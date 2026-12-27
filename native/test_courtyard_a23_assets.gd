extends SceneTree
func _initialize()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/courtyard-a23/manifest.json"));var total:int=0;var flowers:int=0
 for r in m.files:
  if not str(r.file).ends_with(".glb"):continue
  var sc:=load("res://assets/generated/courtyard-a23/"+str(r.file)) as PackedScene
  if sc==null:push_error("missing "+str(r.file));quit(1);return
  var n:=sc.instantiate();var count:=0
  for o in n.find_children("*","MeshInstance3D",true,false):
   for i in range(o.mesh.get_surface_count()):
    var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
    if mat==null or mat.albedo_texture==null or mat.normal_texture==null:push_error("texture missing "+str(r.file));quit(1);return
    count+=1
    if str(r.file).begins_with("flower"):
     if mat.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:push_error("flower mask missing "+str(r.file));quit(1);return
     flowers+=1
  if count==0:push_error("mesh missing "+str(r.file));quit(1);return
  total+=1;n.free()
 var masonry:=MasonryA23.new();var mesh:=masonry.column(.3,.25,2.84,false);var first:Dictionary=masonry.last_stats.duplicate()
 var detailed:=masonry.column(.3,.25,2.84,true)
 assert(total==36 and flowers>=16)
 assert(first.relief_max_m-first.relief_min_m>.02 and masonry.last_stats.triangles>first.triangles)
 assert(mesh.get_aabb().size.x>.30 and detailed.get_aabb().size.z>.25)
 print("COURTYARD_A23_ASSETS_OK models=",total," flower_meshes=",flowers," physical_relief=",first.relief_max_m-first.relief_min_m);quit()
