extends Node3D
var vp:SubViewport
var stage:Node3D
var camera:Camera3D
var out:String
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../assets/source-tree-a26")
 vp=SubViewport.new();vp.size=Vector2i(1024,1024);vp.transparent_bg=true;vp.own_world_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;vp.msaa_3d=Viewport.MSAA_4X;add_child(vp)
 stage=Node3D.new();vp.add_child(stage)
 var e:=Environment.new();e.background_mode=Environment.BG_CLEAR_COLOR;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#f1f0ec");e.ambient_light_energy=.75;e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 var w:=WorldEnvironment.new();w.environment=e;vp.add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-55,-33,0);sun.light_energy=.23;vp.add_child(sun)
 camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.near=.01;camera.far=200.;vp.add_child(camera);camera.make_current();call_deferred("bake")
func bake()->void:
 var data:Dictionary={}
 for id in ["island_tree_01","island_tree_02"]:
  var pack:=load("res://assets/generated/tree-a26/"+id+"-eco.glb") as PackedScene;assert(pack!=null)
  var ref:=load("res://assets/generated/tree-a26/"+id+"-detail.glb").instantiate() as Node3D;stage.add_child(ref);var info:=TreeA26Root.measure(ref,stage);var a:Vector3=info.anchor;var b:AABB=info.bounds;ref.free()
  var n:=pack.instantiate() as Node3D;stage.add_child(n)
  n.position=-a
  for o in n.find_children("*","MeshInstance3D",true,false):
   for i in range(o.mesh.get_surface_count()):
    var m:=o.mesh.surface_get_material(i) as StandardMaterial3D
    if m and m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:m.alpha_scissor_threshold=.34;m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  var horizontal:float=2.*maxf(maxf(absf(b.position.x-a.x),absf(b.end.x-a.x)),maxf(absf(b.position.z-a.z),absf(b.end.z-a.z)))
  var extent:float=maxf(horizontal,b.size.y)*1.10;camera.size=extent
  var h:float=b.size.y
  for i in range(4):
   var ang:float=float(i)*PI*.5;camera.position=Vector3(sin(ang)*48.,h*.5,cos(ang)*48.);camera.look_at(Vector3(0,h*.5,0))
   for j in range(16):await RenderingServer.frame_post_draw
   var im:=vp.get_texture().get_image();var low:float=1.;var high:float=0.;var count:int=0
   for y in range(0,1024,8):
    for x in range(0,1024,8):
     var alpha:float=im.get_pixel(x,y).a;low=minf(low,alpha);high=maxf(high,alpha)
     if alpha>.5:count+=1
   assert(low<.05 and high>.95 and count>150,"actual far tree transparent card check")
   var name:String=str(id)+"-card-%d.png"%i;assert(im.save_png(out.path_join(name))==OK)
   data[name]={"actual_native_render":true,"source_height_m":h,"source_root_anchor":[a.x,a.y,a.z],"ortho_size_m":extent,"coverage":float(count)/(128.*128.),"source_model":id+"-eco.glb"}
  n.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("card-metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(data,"\t"));f.close();print("TREE_A26_CARDS_OK ",data.size());get_tree().quit()
