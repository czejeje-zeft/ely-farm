extends Node3D
const PATH:String="res://assets/generated/vehicles-a38/"
var camera:Camera3D
var report:Array=[]
var out:String
var rendered:bool
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless"
 out=ProjectSettings.globalize_path("res://../qa/quality/M4/vehicle-lod-a51/"+("headless" if not rendered else "native"));DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();var sky:=Sky.new();var pano:=PanoramaSkyMaterial.new();pano.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pano.energy_multiplier=.90;sky.sky_material=pano;sky.radiance_size=Sky.RADIANCE_SIZE_256;env.sky=sky;env.background_mode=Environment.BG_SKY;env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;env.ambient_light_energy=.80;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var world:=WorldEnvironment.new();world.environment=env;add_child(world)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-50.,-45.,0.);sun.light_energy=.78;sun.shadow_enabled=true;sun.directional_shadow_max_distance=25.;sun.light_color=Color("#f8efe2");add_child(sun)
 var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-25.,120.,0.);fill.light_energy=.20;fill.light_color=Color("#dee7f1");add_child(fill)
 var ground:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(30.,30.);var mat:=StandardMaterial3D.new();mat.albedo_texture=load("res://assets/generated/road-a31/asphalt-diffuse.jpg");mat.normal_enabled=true;mat.normal_texture=load("res://assets/generated/road-a31/asphalt-nor_gl.jpg");mat.normal_scale=.45;mat.roughness=.90;mat.uv1_scale=Vector3(15,15,1);plane.material=mat;ground.mesh=plane;ground.position.y=-.01;add_child(ground)
 camera=Camera3D.new();camera.fov=35.;camera.near=.03;camera.far=55.;add_child(camera);camera.make_current();call_deferred("review")
func bounds_of(root:Node3D)->AABB:
 var bound:AABB;var first:=true
 var list:Array[Node]=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:list.push_front(root)
 for n in list:
  if not n.is_visible_in_tree():continue
  var a:AABB=n.global_transform*n.mesh.get_aabb()
  if first:bound=a;first=false
  else:bound=bound.merge(a)
 assert(not first);return bound
func shot(name:String,position:Vector3,target:Vector3)->void:
 if not rendered:return
 camera.position=position;camera.look_at(target)
 for i in range(15):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out.path_join(name))==OK)
func count_triangles(root:Node3D)->int:
 var sum:int=0
 for n in root.find_children("*","MeshInstance3D",true,false):
  if not n.mesh or not n.is_visible_in_tree():continue
  for i in range(n.mesh.get_surface_count()):
   var a:Array=n.mesh.surface_get_arrays(i);sum+=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3
 return sum
func review()->void:
 assert(rendered)
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/vehicle-lod-a51/manifest.json"));assert(data.entries.size()==12)
 var ids:Array=[]
 for e in data.entries:
  var id:String=e.source_file.trim_suffix(".glb")
  if id not in ids:ids.append(id)
 for id in ids:
  var holder:=Node3D.new();add_child(holder)
  var high:Node3D=(load(PATH+id+".glb") as PackedScene).instantiate();holder.add_child(high)
  var box:=bounds_of(high);holder.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z);var high_count:=count_triangles(high);var center:=Vector3(0,box.size.y*.43,0);var len:float=box.size.z;var variants:Array=[]
  for lod in [0,1,2]:
   var n:Node3D=high
   if lod>0:
    high.hide();n=(load("res://assets/generated/vehicle-lod-a51/"+id+"-lod"+str(lod)+".glb") as PackedScene).instantiate();holder.add_child(n)
   var b:=bounds_of(n);var tris:=count_triangles(n);assert(tris>0 and (lod==0 or tris<high_count))
   var f1:String=id+"-lod"+str(lod)+"-quarter.png";var f2:String=id+"-lod"+str(lod)+"-profile.png"
   await shot(f1,center+Vector3(1.16,.63,1.35)*len*.96,center);await shot(f2,center+Vector3(1.87,.27,.02)*len*.96,center)
   variants.append({"lod":lod,"native_triangles":tris,"native_size_m":[b.size.x,b.size.y,b.size.z],"actual_center_offset_m":b.get_center().length(),"images":[f1,f2]})
   if lod>0:n.queue_free();await get_tree().process_frame
  report.append({"id":id,"variants":variants});holder.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("specimens.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"six_source_models":true,"native_views":report,"physical_android":false},"\t"));f.close();print("A51_VEHICLE_LOD_OK ",report.size());get_tree().quit()
