extends Node3D
const PATH:String="res://assets/generated/tree-a26/"
var camera:Camera3D
var out:String
var metrics:Dictionary={}
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/tree-a26/specimens");DirAccess.make_dir_recursive_absolute(out)
 var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#9fa99d");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d0dbcd");e.ambient_light_energy=.45;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=e;add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48,-42,0);sun.light_energy=.59;sun.light_color=Color("#fff1db");sun.shadow_enabled=true;sun.directional_shadow_max_distance=55.;sun.light_angular_distance=1.2;add_child(sun)
 var g:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(80,80);g.mesh=mesh;var m:=StandardMaterial3D.new();m.albedo_color=Color("#777568");m.roughness=.96;g.material_override=m;add_child(g)
 get_viewport().msaa_3d=Viewport.MSAA_4X;camera=Camera3D.new();camera.fov=47.;camera.near=.025;camera.far=150.;add_child(camera);camera.make_current();call_deferred("test")
func source(id:String,mode:String)->Node3D:
 var pack:=load(PATH+id+"-"+mode+".glb") as PackedScene;assert(pack!=null);var n:=pack.instantiate() as Node3D;add_child(n)
 return n
func normalise(n:Node3D,measured:Dictionary,height:float)->void:
 var b:AABB=measured.bounds;var a:Vector3=measured.anchor;var s:float=height/b.size.y;n.scale=Vector3.ONE*s;n.position=-a*s
 for o in n.find_children("*","MeshInstance3D",true,false):
  for i in range(o.mesh.get_surface_count()):
   var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
   if mat:
    mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.2;mat.backlight_enabled=true;mat.backlight=Color(.13,.21,.09)
func capture(name:String)->void:
 for i in range(12):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out.path_join(name+".png"))==OK)
func test()->void:
 camera.position=Vector3(0,38.,.01);camera.look_at(Vector3.ZERO,Vector3.FORWARD);await capture("no-shadow")
 for id in ["island_tree_01","island_tree_02"]:
  var ref:=source(id,"detail");var measured:=TreeA26Root.measure(ref,self);var bounds:AABB=measured.bounds;var a:Vector3=measured.anchor;ref.queue_free();await get_tree().process_frame
  var s:float=6.5/bounds.size.y;var center:Vector3=(bounds.get_center()-a)*s
  for mode in ["detail","eco","mid","shadow"]:
   var n:=source(id,mode);normalise(n,measured,6.5)
   var name:String=id+"-"+mode;var tris:int=0
   for mi in n.find_children("*","MeshInstance3D",true,false):
    for i in range(mi.mesh.get_surface_count()):tris+=mi.mesh.surface_get_array_index_len(i)/3
   metrics[name]={"triangles":tris,"original_bounds_m":[bounds.size.x,bounds.size.y,bounds.size.z],"source_root_anchor":[a.x,a.y,a.z],"trunk_sample_vertices":measured.trunk_sample_vertices,"root_radius_p90_m_at_6_5m":measured.root_radius_p90_m*s,"canopy_offset_m_at_6_5m":[center.x,center.y,center.z]}
   # Same measured root and centre for all four tiers; whole-tree view scaled to the wide coastal canopy.
   for v in [["quarter",center+Vector3(9.,3.8,10.),center],["distance",center+Vector3(-24.,3.,18.),center],["root",Vector3(1.7,1.35,2.5),Vector3(0,1.0,0)]]:
    camera.position=v[1];camera.look_at(v[2]);await capture(name+"-"+v[0])
   if mode=="eco" or mode=="shadow":
    for mi in n.find_children("*","MeshInstance3D",true,false):mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
    camera.position=Vector3(0,38.,.01);camera.look_at(Vector3.ZERO,Vector3.FORWARD);await capture(name+"-actual-shadow")
   n.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(metrics,"\t"));f.close();print("TREE_A26_SPECIMENS_OK ",metrics.size());get_tree().quit()
