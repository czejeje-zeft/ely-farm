extends Node3D
const PATH:String="res://assets/generated/vehicles-a38/"
var camera:Camera3D
var report:Array=[]
var out:String
var rendered:bool
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless"
 out=ProjectSettings.globalize_path("res://../qa/quality/M4/vehicles-a38/"+("headless" if not rendered else "native"));DirAccess.make_dir_recursive_absolute(out)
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
func review()->void:
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PATH+"manifest.json"));assert(data.entries.size()==7)
 for entry in data.entries:
  var file:String=entry.file;var packed:=load(PATH+file) as PackedScene;assert(packed)
  var holder:=Node3D.new();add_child(holder);var model:=packed.instantiate() as Node3D;holder.add_child(model)
  # Inspect default source scene. Separate LOD/collision scenes aren't
  # allowed to overlap the source high tier.
  for n in model.find_children("*","Node3D",true,false):
   if str(n.name).ends_with("_LOD1") or str(n.name).ends_with("_LOD2") or str(n.name).begins_with("COL_"):n.hide()
  var original:=bounds_of(holder);holder.position=-Vector3(original.get_center().x,original.position.y,original.get_center().z);var b:=bounds_of(holder)
  var len:float=b.size.z;var center:=Vector3(0,b.size.y*.43,0);var slug:=file.trim_suffix(".glb");var images:Array=[]
  if rendered:
   for rec in [["front-quarter",Vector3(1.16,.63,1.35)],["rear-quarter",Vector3(-1.16,.63,-1.35)],["profile",Vector3(1.87,.27,.02)],["detail",Vector3(.82,.43,.75)]]:
    var off:Vector3=rec[1]*len*.96;var fn:String=slug+"-"+str(rec[0])+".png";await shot(fn,center+off,center);images.append(fn)
  var hinges:Dictionary={}
  for name in entry.hinges:
   var n:=model.find_child(name,true,false) as Node3D
   if not n:continue
   var op:Dictionary=entry.hinges[name];var a:Array=op.axis
   var old:=n.quaternion;n.quaternion=old*Quaternion(Vector3(a[0],a[1],a[2]).normalized(),deg_to_rad(float(op.deg)))
   hinges[name]={"axis":op.axis,"degrees":op.deg,"changed":not n.quaternion.is_equal_approx(old)}
  if not hinges.is_empty():
   var fn:=slug+"-open-hinges.png";await shot(fn,center+Vector3(1.05,.64,1.15)*len,center);images.append(fn)
  var anim_names:Array=[];var lean_test:bool=false
  var ap:AnimationPlayer
  # find_children matches by name/type, find_child doesn't take a type;
  # locate actual imported AnimationPlayer from the source scene.
  if not ap:
   var aps:=model.find_children("*","AnimationPlayer",true,false);if not aps.is_empty():ap=aps[0]
  if ap:
   anim_names.assign(ap.get_animation_list());var clip:String=""
   for a in anim_names:
    if "Lean" in str(a):clip=str(a);break
   if not clip.is_empty():
    ap.play(clip);ap.seek(ap.get_animation(clip).length*.24,true);ap.pause();lean_test=true
    var fn:=slug+"-lean-animation.png";await shot(fn,center+Vector3(1.3,.44,1.2)*len,center);images.append(fn)
  report.append({"file":file,"asset_credit":entry.asset_copyright,"source_scenes":entry.scenes,"source_dimensions_m":[b.size.x,b.size.z,b.size.y],"source_scale_preserved":true,"tested_hinges":hinges,"imported_animations":anim_names,"lean_animation_pose":lean_test,"native_rendered":rendered,"images":images,"qualification":"individual visual review pending; animation specimen only, no real driving dynamics"})
  holder.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("specimens.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close();print("A38_PREMIUM_SPECIMENS_OK ",report.size()," rendered=",rendered);get_tree().quit()
