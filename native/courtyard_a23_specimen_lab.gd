extends Node3D
var cam:Camera3D
var out:String
var metrics:Dictionary={}
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/courtyard-a23/specimens");DirAccess.make_dir_recursive_absolute(out);get_viewport().msaa_3d=Viewport.MSAA_4X
 var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#a4aaa3");var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.8;sky.sky_material=pm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d7e1d7");e.ambient_light_energy=.46;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=e;add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-53,-35,0);sun.light_energy=.43;sun.light_color=Color("#f2f2e5");sun.shadow_enabled=true;sun.directional_shadow_max_distance=18;sun.light_angular_distance=1.5;add_child(sun)
 var base:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(80,80);base.mesh=plane;base.position.y=-.007;var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#776f60");mat.roughness=.89;base.material_override=mat;add_child(base)
 cam=Camera3D.new();cam.fov=40;cam.near=.001;cam.far=180;add_child(cam);cam.make_current();call_deferred("review")
func shot(name:String,p:Vector3,target:Vector3)->void:
 cam.position=p;cam.look_at(target)
 for i in range(5):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image();assert(im.save_png(out.path_join(name+".png"))==OK)
func review()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/courtyard-a23/manifest.json"))
 for item in m.files:
  if str(item.file).ends_with(".glb"):
   var pack:=load("res://assets/generated/courtyard-a23/"+str(item.file)) as PackedScene;var n:=pack.instantiate() as Node3D;add_child(n);var bb:=AABB();var first:=true
   for o in n.find_children("*","MeshInstance3D",true,false):
    var a:AABB=o.global_transform*o.get_aabb();bb=a if first else bb.merge(a);first=false
    for i in range(o.mesh.get_surface_count()):
     var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
     if mat==null:continue
     mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
     if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
      mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.alpha_scissor_threshold=.34;mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.20
   assert(not first);var original_bounds:=bb.size;var factor:float=1.2/maxf(.03,maxf(bb.size.x,maxf(bb.size.y,bb.size.z)));n.scale=Vector3.ONE*factor;n.position=-Vector3(bb.get_center().x,bb.position.y,bb.get_center().z)*factor;bb.size*=factor
   var ext:float=maxf(bb.size.x,maxf(bb.size.y,bb.size.z));var h:=bb.size.y;var name:String=item.file.get_basename();var center:=Vector3(0,h*.48,0)
   await shot(name+"-quarter",Vector3(ext*1.18,h*.78,ext*1.4),center);await shot(name+"-side",Vector3(ext*1.65,h*.58,0),center)
   var target:=Vector3(0,h*.33 if name.begins_with("jacaranda") else h*.58,0);await shot(name+"-detail",Vector3(ext*.37,h*.25,ext*.50) if name.begins_with("jacaranda") else Vector3(ext*.65,h*.85,ext*.78),target)
   metrics[name]={"source_triangles":item.triangles,"bounds_m":[original_bounds.x,original_bounds.y,original_bounds.z],"specimen_scale":factor,"actual_rendered":true};print("COURTYARD_A23_SPECIMEN ",name,bb.size);n.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(metrics,"\t"));f.close();print("COURTYARD_A23_SPECIMENS_OK ",metrics.size());get_tree().quit()
