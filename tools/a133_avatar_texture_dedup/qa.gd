extends Node
## Actual imported resource parity. Holds model roots and textures alive across
## all 3 models so texture instance counts measure real simultaneous sharing.
var held:Array[Node]=[]
var texture_ids:Dictionary={}
var texture_digest:Dictionary={}
var image_cache:Dictionary={}
func hash_bytes(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func hash_variant(v:Variant)->String:return hash_bytes(var_to_bytes(v))
func texture_record(t:Texture2D)->Dictionary:
 var id:=t.get_instance_id()
 texture_ids[id]=true
 if not image_cache.has(id):
  var im:=t.get_image();assert(im!=null and not im.is_empty())
  image_cache[id]={"size":[im.get_width(),im.get_height()],"format":im.get_format(),"mipmaps":im.has_mipmaps(),"mipmap_count":im.get_mipmap_count(),"compressed":im.is_compressed(),"data_sha256":hash_bytes(im.get_data())}
 var r:Dictionary=image_cache[id].duplicate()
 r["path"]=t.resource_path
 return r
func material_record(m:Material)->Dictionary:
 if not m:return {}
 assert(m is StandardMaterial3D,"Unexpected imported material type")
 var vals:Dictionary={};var tex:Dictionary={}
 for p:Dictionary in m.get_property_list():
  var name:String=p.name
  if not(p.usage&PROPERTY_USAGE_STORAGE) or name in ["resource_path","resource_name","resource_local_to_scene","resource_scene_unique_id","script"]:continue
  var value:Variant=m.get(name)
  if value is Texture2D:tex[name]=texture_record(value)
  elif typeof(value)!=TYPE_OBJECT:vals[name]=hash_variant(value)
  else:assert(value==null,"Unexpected nontexture resource "+name)
 return {"class":m.get_class(),"name":m.resource_name,"values":vals,"textures":tex}
func mesh_record(mesh:Mesh)->Dictionary:
 if not mesh:return {}
 var s:Array=[];var geo:Array=[]
 for i in mesh.get_surface_count():
  var a:Array=mesh.surface_get_arrays(i)
  var raw:Dictionary=RenderingServer.mesh_get_surface(mesh.get_rid(),i)
  # Preserve actual powerful compressed vertex/index/attribute/LOD data,
  # but do not compare material RID/path as it intentionally changes.
  raw.erase("material")
  var normalized:Dictionary={}
  for key in raw:
   var val:Variant=raw[key]
   if typeof(val)==TYPE_RID:continue
   normalized[key]=hash_variant(val)
  geo.append({"arrays_sha256":hash_variant(a),"packed":normalized,"blend_shapes_sha256":hash_variant(mesh.surface_get_blend_shape_arrays(i))})
  s.append(material_record(mesh.surface_get_material(i)))
 return {"name":mesh.resource_name,"aabb":str(mesh.get_aabb()),"surface_count":mesh.get_surface_count(),"geometry":geo,"materials":s}
func node_record(node:Node,path:String,arr:Array)->void:
 var row:Dictionary={"node_path":path,"node_class":node.get_class()}
 if node is Node3D:row["transform_sha256"]=hash_variant(node.transform)
 if node is MeshInstance3D:
  row["mesh"]=mesh_record(node.mesh)
  var overrides:Array=[]
  for i in node.get_surface_override_material_count():overrides.append(material_record(node.get_surface_override_material(i)))
  row["override_materials"]=overrides
  if node.skin:
   var binds:Array=[]
   for i in node.skin.get_bind_count():binds.append({"name":str(node.skin.get_bind_name(i)),"bone":node.skin.get_bind_bone(i),"pose_sha256":hash_variant(node.skin.get_bind_pose(i))})
   row["skin"]=binds
 if node is Skeleton3D:
  var bones:Array=[]
  for i in node.get_bone_count():
   bones.append([node.get_bone_name(i),node.get_bone_parent(i),hash_variant(node.get_bone_rest(i)),hash_variant(node.get_bone_pose(i))])
  row["skeleton_bones"]=bones
 if node is MeshInstance3D and node.mesh is ArrayMesh:
  var shapes:Array=[]
  for i in node.mesh.get_blend_shape_count():shapes.append(str(node.mesh.get_blend_shape_name(i)))
  row["blend_shapes"]=shapes
  row["blend_shape_mode"]=node.mesh.blend_shape_mode
 if node is AnimationPlayer:
  var clips:Dictionary={}
  for name in node.get_animation_list():
   var a:Animation=node.get_animation(name)
   var tracks:Array=[]
   for i in a.get_track_count():
    var keys:Array=[]
    for j in a.track_get_key_count(i):
     var v:Variant=a.track_get_key_value(i,j)
     assert(typeof(v)!=TYPE_OBJECT)
     keys.append([a.track_get_key_time(i,j),hash_variant(v)])
    tracks.append({"type":a.track_get_type(i),"path":str(a.track_get_path(i)),"keys":keys})
   clips[name]={"length":a.length,"tracks":tracks}
  row["animations"]=clips
 arr.append(row)
 for child in node.get_children():node_record(child,path+"/"+str(child.name),arr)
func _ready()->void:call_deferred("run")
func run()->void:
 assert(DisplayServer.get_name()=="headless")
 var files:Array=JSON.parse_string(FileAccess.get_file_as_string("res://a133_avatar_stage_models.json"))
 assert(files.size()==3)
 var models:Dictionary={}
 var start:=Time.get_ticks_usec()
 for p:String in files:
  var s:=load(p) as PackedScene;assert(s)
  var r:=s.instantiate();assert(r);held.append(r)
  var arr:Array=[]
  node_record(r,str(r.name),arr)
  models[p]=arr
  print("A133_ACTUAL_IMPORTED ",p," nodes=",arr.size()," unique textures=",texture_ids.size())
 var proof={"actual_imported_godot":true,"models":models,"unique_texture_resources":texture_ids.size(),"texture_images":image_cache.size(),"elapsed_ms":float(Time.get_ticks_usec()-start)/1000.}
 var f:=FileAccess.open("user://a133-actual-import-proof.json",FileAccess.WRITE);f.store_string(JSON.stringify(proof));f.close()
 print("A133_ACTUAL_IMPORT_PARITY_PROOF ",models.size()," models ",texture_ids.size()," distinct runtime textures")
 for r in held:r.free()
 held.clear();image_cache.clear();texture_ids.clear();get_tree().quit(0)
