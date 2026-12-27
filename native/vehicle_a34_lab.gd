extends Node3D
const PATH:String="res://assets/generated/vehicles-a34/"
var camera:Camera3D
var root_model:Node3D
var report:Array=[]
var out:String
var rendered:bool
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless"
 out=ProjectSettings.globalize_path("res://../qa/quality/M4/vehicles-a34/"+("headless" if not rendered else "native"))
 DirAccess.make_dir_recursive_absolute(out)
 if rendered:
  var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#a9b5bb");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e2e6e8");env.ambient_light_energy=.52;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
  var world:=WorldEnvironment.new();world.environment=env;add_child(world)
  var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-50.,-45.,0.);key.light_energy=1.08;key.shadow_enabled=true;key.directional_shadow_max_distance=22.;key.light_color=Color("#f8ecca");add_child(key)
  var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-25.,125.,0.);fill.light_energy=.26;fill.light_color=Color("#dce9ff");add_child(fill)
  var ground:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(18.,18.)
  var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#9ea19d");mat.roughness=.92;mat.albedo_texture=load("res://assets/generated/crop-a16/concrete-neutral.jpg");mat.normal_enabled=true;mat.normal_texture=load("res://assets/generated/crop-a16/concrete_floor-nor_gl.jpg");mat.normal_scale=.2;mat.uv1_scale=Vector3(6,6,1);plane.material=mat;ground.mesh=plane;ground.position.y=-.01;add_child(ground)
  camera=Camera3D.new();camera.fov=35.;camera.near=.03;camera.far=45.;add_child(camera);camera.make_current()
 call_deferred("review")
func bounds_of(root:Node3D)->AABB:
 var bound:AABB
 var first:=true
 var list:Array[Node]=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:list.push_front(root)
 for n in list:
  var a:AABB=n.global_transform*n.mesh.get_aabb()
  if first:bound=a;first=false
  else:bound=bound.merge(a)
 assert(not first);return bound
func shot(filename:String)->void:
 for i in range(15):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out.path_join(filename))==OK)
func review()->void:
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PATH+"manifest.json"));assert(not data.entries.is_empty())
 for entry in data.entries:
  var file:String=entry.file;var packed:=load(PATH+file) as PackedScene;assert(packed)
  var holder:=Node3D.new();add_child(holder);root_model=packed.instantiate() as Node3D;holder.add_child(root_model)
  var original:=bounds_of(holder)
  var dims:Variant=entry.get("advertised_dimensions_width_length_height_m")
  if not dims is Array or dims.is_empty():dims=entry.get("target_game_dimensions_width_length_height_m",[.82,2.12,1.15])
  if original.size.x>original.size.z:root_model.rotation.y=PI*.5
  var b:=bounds_of(holder);var scale:float=float(dims[1])/maxf(b.size.z,.001)
  root_model.scale*=scale;b=bounds_of(holder)
  holder.position=-Vector3(b.get_center().x,b.position.y,b.get_center().z);var final:=bounds_of(holder)
  var name:String=file.trim_suffix(".glb");var images:Array=[]
  if rendered:
   var len:float=final.size.z;var focus:=Vector3(0,final.size.y*.43,0)
   for rec in [["three-quarter",Vector3(1.15,.60,1.4)],["opposite-quarter",Vector3(-1.15,.63,-1.4)],["profile",Vector3(1.88,.28,.03)],["detail",Vector3(.80,.42,.72)]]:
    var offset:Vector3=rec[1]*len*.94;camera.position=focus+offset;camera.look_at(focus)
    var filename:String=name+"-"+str(rec[0])+".png";await shot(filename);images.append(filename)
  report.append({"file":file,"source_triangle_count":entry.triangles,"raw_extent":[original.size.x,original.size.y,original.size.z],"normalized_extent":[final.size.x,final.size.y,final.size.z],"uniform_scale":scale,"target_width_length_height":dims,"rendered":rendered,"views":images,"qualified_for_driving":false,"qualification":"visual review pending; original static specimen, no wheel/door/cabin guarantee"})
  holder.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("specimens.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close();print("A34_VEHICLE_SPECIMENS_OK ",report.size()," rendered=",rendered);get_tree().quit()
