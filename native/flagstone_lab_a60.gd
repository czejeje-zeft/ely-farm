extends Node3D
const Stone=preload("res://flagstone_a60.gd")
var gen:Node3D
var camera:Camera3D
var clay:StandardMaterial3D
func _ready()->void:
 var e:=WorldEnvironment.new();var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#b6c6ce");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_energy=.32;env.ambient_light_color=Color("#e3e5e2");e.environment=env;add_child(e);var sun:=DirectionalLight3D.new();sun.light_energy=.8;sun.rotation_degrees=Vector3(-34,-48,0);sun.shadow_enabled=true;add_child(sun);camera=Camera3D.new();camera.current=true;camera.fov=51.;add_child(camera);clay=StandardMaterial3D.new();clay.albedo_color=Color("#a5a5a0");clay.roughness=.94;gen=Stone.new();add_child(gen);gen.setup();var g:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(4.,.1,4.);var gm:=StandardMaterial3D.new();gm.albedo_color=Color("#7c7769");gm.roughness=.9;box.material=gm;g.mesh=box;g.position.y=-.065;add_child(g);call_deferred("run")
func run()->void:
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M1/flagstone-a60/"+RenderingServer.get_current_rendering_method());DirAccess.make_dir_recursive_absolute(out);assert(DisplayServer.get_name()!="headless")
 for i in range(4):
  var root:=Node3D.new();root.name="Flagstone_%02d"%i;add_child(root);var stone:=MeshInstance3D.new();stone.mesh=gen.meshes[i];root.add_child(stone);camera.position=Vector3(.85,.43,.95);camera.look_at(Vector3(0,.03,0),Vector3.UP)
  for is_clay in [false,true]:
   stone.material_override=clay if is_clay else null;for j in range(25):await RenderingServer.frame_post_draw
   assert(get_viewport().get_texture().get_image().save_png(out.path_join("variant-%d-"%i+("clay" if is_clay else "pbr")+".png"))==OK)
  stone.material_override=null;var doc:=GLTFDocument.new();var state:=GLTFState.new();assert(doc.append_from_scene(root,state)==OK);assert(doc.write_to_filesystem(state,out.path_join("flagstone-%d.glb"%i))==OK);root.queue_free();await get_tree().process_frame
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"renders":8,"mesh_variants":gen.model_metrics,"exported_glb":4,"texture_off_clay":true},"\t"));f.close();print("A60_STONE_LAB_PASS 4 GLB 8 renders");get_tree().quit()
