extends Node3D
# Controlled camera comparison: old alpha-tested grass versus actual solid source-textured curved blades.
const A22:String="res://assets/generated/pasture-a22/"
const PLANTS:String="res://assets/generated/plant-a12/"
var player:EstatePlayer
var cam:Camera3D
var old:Node3D
var field:GrassA24Field
var old_material:ShaderMaterial
var old_shader:Shader
var old_unshaded:Shader
var rendered:bool
var high:bool
var out:String
var metrics:Dictionary={}
var route:Array=[]
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";high="--grass-detail" in OS.get_cmdline_user_args()
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/grass-a24/"+("detail" if high else "eco"));DirAccess.make_dir_recursive_absolute(out)
 var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pano:=PanoramaSkyMaterial.new();pano.panorama=load("res://assets/generated/courtyard-a23/courtyard-sky.hdr");pano.energy_multiplier=.82;sky.sky_material=pano;e.sky=sky
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d7e3d7");e.ambient_light_energy=.44;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 if high and RenderingServer.get_current_rendering_method()=="forward_plus":e.ssao_enabled=true;e.ssao_radius=.15;e.ssao_intensity=.75
 var w:=WorldEnvironment.new();w.environment=e;add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-52,-36,0);sun.light_energy=.6;sun.light_color=Color("#fff3df");sun.shadow_enabled=true;sun.light_angular_distance=2.5;sun.directional_shadow_max_distance=16;add_child(sun)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_4X if high else Viewport.MSAA_2X
 var ground:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(45,.10,45);ground.mesh=box;ground.position.y=-.05;add_child(ground);ground.create_trimesh_collision()
 var mat:=ShaderMaterial.new();mat.shader=load("res://grass_a24_ground.gdshader")
 for v in [["grass_dark","Grass001-color.jpg"],["grass_mix","Grass004-color.jpg"],["normal_dark","Grass001-normalgl.jpg"],["normal_mix","Grass004-normalgl.jpg"]]:mat.set_shader_parameter(v[0],load(A22+v[1]))
 ground.material_override=mat
 player=EstatePlayer.new();player.position=Vector3(0,.12,3.9);player.interaction_enabled=false;add_child(player);player.set_orientation(0,-.05)
 cam=Camera3D.new();cam.fov=59;cam.near=.02;cam.far=80;add_child(cam)
 if rendered:
  field=GrassA24Field.new();add_child(field);field.build(10.,8.,high)
  make_old()
 if "--grass-play" not in OS.get_cmdline_user_args():call_deferred("test")
func make_old()->void:
 old=Node3D.new();add_child(old)
 var helper:=PastureA22Field.new();old_material=helper.blade_mat(load(A22+"bermuda-dilated-alpha.png"),load(A22+"bermuda-dilated-normal.jpg"),.16,false);helper.free()
 old_shader=load("res://courtyard_a23_blade.gdshader");old_unshaded=Shader.new();old_unshaded.code=old_shader.code.replace("render_mode cull_disabled,","render_mode unshaded,cull_disabled,")
 old_material.shader=old_shader;set_old_parameters()
 var rng:=RandomNumberGenerator.new();rng.seed=112224
 for v in range(2):
  var pack:=load(PLANTS+"bermuda-sward-%d-%s.glb"%[v,"mid" if high else "low"]) as PackedScene;var src:=pack.instantiate();var mi:MeshInstance3D=src.find_children("*","MeshInstance3D",true,false)[0];var mesh:=mi.mesh.duplicate() as ArrayMesh
  for i in range(mesh.get_surface_count()):mesh.surface_set_material(i,old_material)
  var coords:Array[Transform3D]=[];var step:float=.33 if high else .42
  for x in range(ceili(10./step)):
   for z in range(ceili(8./step)):
    if (x+z)%2!=v:continue
    var p:=Vector3(-5+x*step+rng.randf_range(-.05,.05),.002,-4+z*step+rng.randf_range(-.05,.05))
    var b:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(1,.68,1));coords.append(Transform3D(b,p))
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=mesh;mm.instance_count=coords.size()
  for i in range(coords.size()):mm.set_instance_transform(i,coords[i]);mm.set_instance_color(i,Color.WHITE)
  var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;old.add_child(n);src.free()
 old.hide()
func set_old_parameters()->void:
 old_material.set_shader_parameter("atlas",load(A22+"bermuda-dilated-alpha.png"));old_material.set_shader_parameter("atlas_normal",load(A22+"bermuda-dilated-normal.jpg"));old_material.set_shader_parameter("tuft_height",.16)
func mode(name:String)->void:
 field.visible=name=="solid";field.enabled=name=="solid";old.visible=name!="solid"
 if name!="solid":
  old_material.shader=old_unshaded if name=="alpha_unshaded" else old_shader;set_old_parameters()
func move_to(z:float)->void:
 var n:int=0
 while absf(player.position.z-z)>.14 and n<280:
  player.set_orientation(0. if player.position.z>z else PI,0);Input.action_press("forward");await get_tree().physics_frame;n+=1
 Input.action_release("forward");player.velocity.x=0;player.velocity.z=0
 assert(absf(player.position.z-z)<.25);route.append({"goal_z":z,"actual":[player.position.x,player.position.y,player.position.z],"input_frames":n})
func test()->void:
 for i in range(10):await get_tree().physics_frame
 for z in [1.7,-.6,-2.8]:await move_to(z)
 if rendered:
  player.set_control(false);cam.make_current()
  for kind in ["alpha_shaded","alpha_unshaded","solid"]:
   mode(kind)
   for a in [["eye",Vector3(0,1.68,3.6),Vector3(0,.04,-1.6)],["grazing",Vector3(.3,.22,2.2),Vector3(.3,.05,.0)],["macro",Vector3(.42,.105,.72),Vector3(.42,.035,.30)],["overhead",Vector3(0,5,0.01),Vector3.ZERO]]:
    cam.position=a[1];cam.look_at(a[2],Vector3.FORWARD if a[0]=="overhead" else Vector3.UP)
    field.update_lod(true)
    for i in range(12):await RenderingServer.frame_post_draw
    var start:=Time.get_ticks_usec();var prev:=start;var times:Array=[]
    for i in range(45):
     await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();times.append(float(now-prev)/1000.);prev=now
    var elapsed:=float(Time.get_ticks_usec()-start)/1000000.;times.sort();var file:String=kind+"-"+a[0];var im:=get_viewport().get_texture().get_image();assert(im.save_png(out.path_join(file+".png"))==OK)
    metrics[file]={"fps":45./elapsed,"p95_ms":times[42],"triangles":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"field":field.metrics() if kind=="solid" else {},"size":[im.get_width(),im.get_height()]}
  mode("solid");cam.position=Vector3(.3,.22,2.2);cam.look_at(Vector3(.3,.05,0));field.update_lod(true)
  for i in range(2):
   for j in range(25):await RenderingServer.frame_post_draw
   assert(get_viewport().get_texture().get_image().save_png(out.path_join("wind-%d.png"%i))==OK)
 var f:=FileAccess.open(out.path_join("metrics.json" if rendered else "headless.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"renderer":RenderingServer.get_current_rendering_method(),"rendered":rendered,"route":route,"metrics":metrics},"\t"));f.close();print("GRASS_A24_ROUTE_OK ",route);get_tree().quit()
