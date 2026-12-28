extends Node3D
const BASE:="res://assets/generated/crop-a44-native/"
var camera:Camera3D
var rendered:bool
var out:String
var records:Array=[]
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";out=ProjectSettings.globalize_path("res://../qa/quality/M1/crop-a44/"+("native" if rendered else "headless"));DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();var s:=Sky.new();var p:=PanoramaSkyMaterial.new();p.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");p.energy_multiplier=.90;s.sky_material=p;env.sky=s;env.background_mode=Environment.BG_SKY;env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;env.ambient_light_energy=.70;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=env;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-54.,-35.,0.);sun.light_energy=.75;sun.shadow_enabled=true;sun.directional_shadow_max_distance=25.;add_child(sun)
 var dirt:=StandardMaterial3D.new();dirt.albedo_texture=load("res://assets/generated/terrain-scans/mud_forest/diffuse.jpg");dirt.albedo_color=Color("#c7b5a2");dirt.normal_enabled=true;dirt.normal_texture=load("res://assets/generated/terrain-scans/mud_forest/nor_gl.jpg");dirt.normal_scale=.42;dirt.roughness=.9;dirt.uv1_scale=Vector3(15,15,1)
 var n:=MeshInstance3D.new();var pm:=PlaneMesh.new();pm.size=Vector2(30,30);pm.material=dirt;n.mesh=pm;n.position.y=-.01;add_child(n)
 camera=Camera3D.new();camera.fov=42.;camera.near=.025;camera.far=80.;add_child(camera);camera.make_current();call_deferred("review")
func bounds(n:Node3D)->AABB:
 var ns:Array[Node]=n.find_children("*","MeshInstance3D",true,false);if n is MeshInstance3D:ns.push_front(n)
 var b:AABB;var first:=true
 for m in ns:
  if not m.mesh:continue
  var a:AABB=m.global_transform*m.mesh.get_aabb()
  if first:b=a;first=false
  else:b=b.merge(a)
 assert(not first);return b
func shot(fn:String,at:Vector3,target:Vector3)->void:
 if not rendered:return
 camera.global_position=at;camera.look_at(target)
 for i in range(12):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out.path_join(fn))==OK)
func review()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE+"manifest.json"))
 assert(m.entries.size()==21)
 for entry in m.entries:
  var res:=load(BASE+entry.file) as PackedScene;assert(res)
  var holder:=Node3D.new();add_child(holder);var node:=res.instantiate() as Node3D;holder.add_child(node)
  var raw:=bounds(holder);holder.position=-Vector3(raw.get_center().x,raw.position.y,raw.get_center().z);var b:=bounds(holder)
  var corrected:int=CropA44Material.adapt(node,b.size.y,false);assert(corrected>0)
  var scale_m:=maxf(.25,maxf(b.size.x,maxf(b.size.z,b.size.y)))
  var target:=Vector3(0,b.size.y*.46,0)
  var stem:String=entry.file.trim_suffix(".glb");var shots:Array=[]
  for s in [["quarter",Vector3(.94,.55,1.50)],["side",Vector3(0.15,.28,1.55)]]:
   var fn:=stem+"-"+str(s[0])+".png";await shot(fn,target+s[1]*scale_m,target);shots.append(fn)
  records.append({"file":entry.file,"actual_source_scale_m":[b.size.x,b.size.y,b.size.z],"triangles":entry.triangles,"corrected_materials":corrected,"rendered":rendered,"images":shots})
  holder.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("specimens.json"),FileAccess.WRITE);f.store_string(JSON.stringify(records,"	"));f.close();print("A44_CROP_SPECIMENS_OK ",records.size()," rendered=",rendered);get_tree().quit()
