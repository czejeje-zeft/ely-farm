extends Node3D
var camera:Camera3D
var out:String
var proof:Array=[]
var low:bool=false
func _ready()->void:
 low="--fish-lod" in OS.get_cmdline_user_args();out=ProjectSettings.globalize_path("res://../qa/quality/M4/fish-a52/"+("lod1" if low else "native"));DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#394d50");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e5e9e3");env.ambient_light_energy=.68;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;var w:=WorldEnvironment.new();w.environment=env;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-48,0);sun.light_energy=1.1;sun.light_color=Color("#f6f2e4");add_child(sun)
 var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-12,125,0);fill.light_energy=.52;fill.light_color=Color("#b8d4df");add_child(fill)
 camera=Camera3D.new();camera.fov=34.;camera.near=.004;camera.far=6.;add_child(camera);camera.make_current();call_deferred("review")
func bounds(n:Node3D)->AABB:
 var a:AABB;var first:=true
 for child in n.find_children("*","MeshInstance3D",true,false):
  if not child.mesh:continue
  var b:AABB=child.global_transform*child.mesh.get_aabb()
  if first:a=b;first=false
  else:a=a.merge(b)
 assert(not first);return a
func review()->void:
 assert(DisplayServer.get_name()!="headless")
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/fish-a52/manifest.json"));assert(data.entries.size()==5)
 for e in data.entries:
  var n:Node3D=(load("res://assets/generated/fish-a52/"+(e.lod_file if low else e.file)) as PackedScene).instantiate();add_child(n);var b:=bounds(n);n.position-=b.get_center();var len:float=b.size.z;var list:Array=[];var triangles:int=0
  for m in n.find_children("*","MeshInstance3D",true,false):
   for i in range(m.mesh.get_surface_count()):var arrays:Array=m.mesh.surface_get_arrays(i);triangles+=arrays[Mesh.ARRAY_INDEX].size()/3
  for a in [["side",Vector3(1.86,.13,0)],["front-quarter",Vector3(1.35,.42,1.3)],["rear-quarter",Vector3(-1.35,.38,-1.3)],["top",Vector3(.15,1.75,.10)]]:
   camera.position=a[1]*len;camera.look_at(Vector3.ZERO);for f in range(14):await RenderingServer.frame_post_draw
   var file:String=e.id+"-"+a[0]+".png";assert(get_viewport().get_texture().get_image().save_png(out.path_join(file))==OK);list.append(file)
  proof.append({"species":e.id,"native_dimensions_m":[b.size.x,b.size.y,b.size.z],"native_triangles":triangles,"images":list,"rendered":true});n.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("specimens.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();print("A52_FISH_SPECIMENS_OK ",proof.size());get_tree().quit()
