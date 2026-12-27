extends SceneTree
func _initialize()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/pasture-a22/manifest.json"));var total:=0
 for r in m.files:
  if not str(r.file).ends_with(".glb"):continue
  var sc:=load("res://assets/generated/pasture-a22/"+str(r.file)) as PackedScene
  if sc==null:push_error("missing "+str(r.file));quit(1);return
  var n:=sc.instantiate();var count:=0
  for o in n.find_children("*","MeshInstance3D",true,false):
   for i in range(o.mesh.get_surface_count()):
    var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
    if mat==null or mat.albedo_texture==null or mat.normal_texture==null:push_error("texture missing "+str(r.file));quit(1);return
    count+=1
  if count==0:push_error("mesh missing "+str(r.file));quit(1);return
  total+=1;n.free()
 print("PASTURE_A22_SHARED_TEXTURES_OK models=",total);quit()
