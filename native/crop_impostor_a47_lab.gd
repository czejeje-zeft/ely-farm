extends Node
const ROOT:="res://assets/generated/crop-a44-native/"
var view:SubViewport
var stage:Node3D
var cam:Camera3D
var out:String
func _ready()->void:
 assert(DisplayServer.get_name()!="headless")
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/crop-a47-impostors");DirAccess.make_dir_recursive_absolute(out)
 view=SubViewport.new();view.own_world_3d=true;view.transparent_bg=true;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;view.size=Vector2i(768,384);add_child(view)
 stage=Node3D.new();view.add_child(stage)
 var e:=Environment.new();e.background_mode=Environment.BG_CLEAR_COLOR;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e7ebdd");e.ambient_light_energy=.65;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var world:=WorldEnvironment.new();world.environment=e;stage.add_child(world)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48.,-36.,0.);sun.light_energy=.67;sun.shadow_enabled=true;sun.directional_shadow_max_distance=20.;stage.add_child(sun)
 cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.near=.01;cam.far=35.;stage.add_child(cam);cam.make_current();call_deferred("bake")
func bounds(root:Node3D)->AABB:
 var ns:Array[Node]=root.find_children("*","MeshInstance3D",true,false);if root is MeshInstance3D:ns.push_front(root)
 var b:AABB;var first:=true
 for n in ns:
  if not n.mesh:continue
  var a:AABB=n.global_transform*n.mesh.get_aabb()
  if first:b=a;first=false
  else:b=b.merge(a)
 assert(not first);return b
func bake()->void:
 var result:Array=[]
 for kind in ["corn-row","young-corn-row","dry-corn-row","meadow-grass-patch","grass-clump","young-pumpkin-vine","common-reed"]:
  var model:Node3D=(load(ROOT+kind+"-lod0.glb") as PackedScene).instantiate();stage.add_child(model)
  var b:=bounds(model);model.position-=Vector3(b.get_center().x,b.position.y,b.get_center().z);b=bounds(model);assert(CropA44Material.adapt(model,b.size.y,false)>0)
  var center:=Vector3(0,b.size.y*.5,0.)
  for side in ["front","side"]:
   var wide:float=b.size.x if side=="front" else b.size.z
   view.size=Vector2i(768,384) if wide/b.size.y>1.3 else Vector2i(384,512)
   var aspect:=float(view.size.x)/view.size.y;cam.size=maxf(b.size.y*1.10,wide*1.10/aspect)
   cam.position=center+(Vector3(0,0,7.0) if side=="front" else Vector3(7.0,0,0));cam.look_at(center)
   for i in range(15):await RenderingServer.frame_post_draw
   var file:String=kind+"-"+side+".png";var im:=view.get_texture().get_image();assert(im.save_png(out.path_join(file))==OK)
   result.append({"file":file,"kind":kind,"side":side,"world_width_m":cam.size*aspect,"world_height_m":cam.size,"center_y_m":center.y,"source_bounds_m":[b.size.x,b.size.y,b.size.z],"rendered":true})
  model.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("atlas.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"	"));f.close();print("A47_IMPOSTORS_BAKED ",result.size());get_tree().quit()
