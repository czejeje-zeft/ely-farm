extends Node3D
var vp:SubViewport
var camera:Camera3D
var out:String
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../assets/source-pasture-a22");vp=SubViewport.new();vp.size=Vector2i(1024,1024);vp.transparent_bg=true;vp.own_world_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;vp.msaa_3d=Viewport.MSAA_4X;add_child(vp)
 var e:=Environment.new();e.background_mode=Environment.BG_CLEAR_COLOR;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color.WHITE;e.ambient_light_energy=.78;e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 var w:=WorldEnvironment.new();w.environment=e;vp.add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-62,-33,0);sun.light_energy=.22;sun.light_color=Color.WHITE;vp.add_child(sun)
 camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.near=.01;camera.far=150.;vp.add_child(camera);camera.make_current();call_deferred("bake")
func bake()->void:
 var pack:=load("res://assets/generated/pasture-a22/jacaranda-a22-lod0.glb") as PackedScene;var n:=pack.instantiate() as Node3D;vp.add_child(n);var bb:=AABB();var first:=true
 for o in n.find_children("*","MeshInstance3D",true,false):
  var b:AABB=o.global_transform*o.get_aabb();bb=b if first else bb.merge(b);first=false
  for i in range(o.mesh.get_surface_count()):
   var m:=o.mesh.surface_get_material(i) as StandardMaterial3D
   if m and m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:m.alpha_scissor_threshold=.33;m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.albedo_color*=Color(.82,.93,.75);m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 assert(not first)
 n.position-=Vector3(bb.get_center().x,bb.position.y,bb.get_center().z);var extent:float=maxf(bb.size.y,maxf(bb.size.x,bb.size.z))*1.15;camera.size=extent
 var out_data:Dictionary={}
 for i in range(4):
  var ang:float=i*PI*.5;camera.position=Vector3(sin(ang)*52.,bb.size.y*.5,cos(ang)*52.);camera.look_at(Vector3(0,bb.size.y*.5,0))
  for j in range(18):await RenderingServer.frame_post_draw
  var im:=vp.get_texture().get_image();var low:=1.;var high:=0.;var count:=0
  for y in range(0,1024,8):
   for x in range(0,1024,8):
    var a:=im.get_pixel(x,y).a;low=minf(low,a);high=maxf(high,a)
    if a>.5:count+=1
  assert(low<.05 and high>.95 and count>150);var name:="jacaranda-card-%d.png"%i;assert(im.save_png(out.path_join(name))==OK);out_data[name]={"source_bounds_m":[bb.size.x,bb.size.y,bb.size.z],"ortho_size_m":extent,"coverage":float(count)/(128.*128.),"actual_native_render":true}
 var f:=FileAccess.open(out.path_join("jacaranda-card-metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(out_data,"\t"));f.close();print("JACARANDA_A22_CARDS_OK ",out_data.size()," ",bb.size);get_tree().quit()
