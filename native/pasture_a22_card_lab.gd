extends Node3D
var vp:SubViewport
var camera:Camera3D
var out:String
var details:Dictionary={}
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../assets/source-pasture-a22")
 vp=SubViewport.new();vp.size=Vector2i(512,512);vp.transparent_bg=true;vp.own_world_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;vp.msaa_3d=Viewport.MSAA_4X;add_child(vp)
 var e:=Environment.new();e.background_mode=Environment.BG_CLEAR_COLOR;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color.WHITE;e.ambient_light_energy=.78;e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 var w:=WorldEnvironment.new();w.environment=e;vp.add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-62,-33,0);sun.light_energy=.22;sun.light_color=Color.WHITE;vp.add_child(sun)
 camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.near=.001;camera.far=6.;vp.add_child(camera);camera.make_current()
 call_deferred("bake")
func bake()->void:
 for i in range(5):
  var sc:=load("res://assets/generated/pasture-a22/grass02-v"+str(i)+"-lod0.glb") as PackedScene;var n:=sc.instantiate() as Node3D;vp.add_child(n);var bb:=AABB();var first:=true
  for o in n.find_children("*","MeshInstance3D",true,false):
   var b:AABB=o.global_transform*o.get_aabb();bb=b if first else bb.merge(b);first=false
   for j in range(o.mesh.get_surface_count()):
    var m:=o.mesh.surface_get_material(j) as StandardMaterial3D
    if m:m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;m.alpha_scissor_threshold=.28;m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  n.position-=Vector3(bb.get_center().x,bb.position.y,bb.get_center().z)
  var extent:float=maxf(bb.size.y,maxf(bb.size.x,bb.size.z))*1.15;camera.size=extent
  for side in [0,1]:
   camera.position=Vector3(0,bb.size.y*.5,1.) if side==0 else Vector3(1.,bb.size.y*.5,0);camera.look_at(Vector3(0,bb.size.y*.5,0))
   for j in range(16):await RenderingServer.frame_post_draw
   var im:=vp.get_texture().get_image();var alpha_min:=1.;var alpha_max:=0.;var opaque:=0
   for y in range(0,512,4):
    for x in range(0,512,4):
     var a:=im.get_pixel(x,y).a;alpha_min=minf(alpha_min,a);alpha_max=maxf(alpha_max,a)
     if a>.5:opaque+=1
   assert(alpha_min<.05 and alpha_max>.95 and opaque>10,"Actual silhouette alpha missing")
   var name:="grass02-v%d-card%d.png"%[i,side];assert(im.save_png(out.path_join(name))==OK);details[name]={"ortho_size_m":extent,"source_bounds_m":[bb.size.x,bb.size.y,bb.size.z],"opaque_sample_fraction":float(opaque)/(128*128),"actual_render":true}
  n.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("card-metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(details,"\t"));f.close();print("PASTURE_A22_CARDS_OK ",details.size());get_tree().quit()
