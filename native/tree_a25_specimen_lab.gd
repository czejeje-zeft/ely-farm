extends Node3D
# Four new derivatives compared to the two actual original tree models.
const A25:String="res://assets/generated/tree-a25/"
const PATHS:Dictionary={"jacaranda":"res://assets/generated/pasture-a22/jacaranda-a22-lod1.glb","broadleaf":"res://assets/generated/tree-candidates/broadleaf-mid.glb"}
var camera:Camera3D
var out:String
var metrics:Dictionary={}
var ground:MeshInstance3D
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/tree-a25/specimens");DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#a6b2a5");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e0e7da");env.ambient_light_energy=.45;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var world:=WorldEnvironment.new();world.environment=env;add_child(world);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48,-42,0);sun.light_energy=.74;sun.light_color=Color("#fff2db");sun.shadow_enabled=true;sun.directional_shadow_max_distance=32.;sun.light_angular_distance=1.2;add_child(sun)
 ground=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(40,40);ground.mesh=mesh;var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#b2b0a5");mat.roughness=.92;ground.material_override=mat;add_child(ground)
 get_viewport().msaa_3d=Viewport.MSAA_4X
 camera=Camera3D.new();camera.fov=48.;camera.near=.02;camera.far=90;add_child(camera);camera.make_current();call_deferred("test")
func bounds(n:Node3D)->AABB:
 var first:=true;var bb:=AABB()
 for o in n.find_children("*","MeshInstance3D",true,false):
  var a:AABB=o.global_transform*o.get_aabb();bb=a if first else bb.merge(a);first=false
 assert(not first);return bb
func normalise(n:Node3D,b:AABB)->void:
 var s:float=8./b.size.y;n.scale=Vector3.ONE*s;n.position=-Vector3(b.get_center().x,b.position.y,b.get_center().z)*s
 for o in n.find_children("*","MeshInstance3D",true,false):
  for i in range(o.mesh.get_surface_count()):
   var mat:=o.mesh.surface_get_material(i) as StandardMaterial3D
   if mat:
    mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
     mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.2
func capture(name:String)->void:
 for i in range(12):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out.path_join(name+".png"))==OK)
func test()->void:
 camera.position=Vector3(0.,22.,0.01);camera.look_at(Vector3.ZERO,Vector3.FORWARD);await capture("no-shadow")
 for species in PATHS.keys():
  var src:=load(PATHS[species]) as PackedScene;var ref:=src.instantiate() as Node3D;add_child(ref);var b:=bounds(ref);ref.queue_free();await get_tree().process_frame
  for mode in ["original","mid-distance","shadow"]:
   var pack:=src if mode=="original" else load(A25+species+"-"+mode+".glb") as PackedScene
   var n:=pack.instantiate() as Node3D;add_child(n);normalise(n,b)
   var name:String=species+"-"+mode;var tris:int=0
   for o in n.find_children("*","MeshInstance3D",true,false):
    for i in range(o.mesh.get_surface_count()):tris+=o.mesh.surface_get_array_index_len(i)/3
   metrics[name]={"triangles":tris,"reference_height_m":8,"identical_reference_transform":true}
   for a in [["quarter",Vector3(12.,5.,13.),Vector3(0,3.9,0)],["distance",Vector3(-15.,2.,13.),Vector3(0,3.8,0)],["bark",Vector3(1.2,1.6,1.25),Vector3(0,1.5,0)]]:
    camera.position=a[1];camera.look_at(a[2]);await capture(name+"-"+a[0])
   if mode!="mid-distance":
    for o in n.find_children("*","MeshInstance3D",true,false):o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
    camera.position=Vector3(0.,22.,0.01);camera.look_at(Vector3.ZERO,Vector3.FORWARD);await capture(name+"-actual-shadow")
   n.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(metrics,"\t"));f.close();print("TREE_A25_SPECIMENS_OK ",metrics.size());get_tree().quit()
