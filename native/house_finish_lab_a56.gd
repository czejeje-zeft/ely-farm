extends Node3D
const Finish=preload("res://house_finish_a56.gd")
var a:Node3D
var camera:Camera3D
var world:Environment
var sun:DirectionalLight3D
var lamp:SpotLight3D
func _ready()->void:
 var e:=WorldEnvironment.new();world=Environment.new();e.environment=world;world.background_mode=Environment.BG_COLOR;world.background_color=Color("#a7bac4");world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;world.ambient_light_color=Color("#e1e8eb");world.ambient_light_energy=.45;add_child(e)
 sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-55,0);sun.light_energy=.85;sun.shadow_enabled=true;add_child(sun)
 a=Finish.new();add_child(a);a.setup_materials()
 for spec in [[-1.40,1.3,a.plaster],[0.,1.3,a.backing],[1.4,1.3,a.plaster]]:
  var mi:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=Vector3(1.34,2.55,.18);b.material=spec[2];mi.mesh=b;mi.position=Vector3(spec[0],spec[1],-.12);add_child(mi)
 a.add_board_panel(Vector3(0.,1.25,-.014),1.32,2.44,0.);a.bake_boards();a.stone_panel(Vector3(1.4,.85,-.014),1.31,1.65,0.)
 var ground:=MeshInstance3D.new();var g:=BoxMesh.new();g.size=Vector3(10,.1,10);var gm:=StandardMaterial3D.new();gm.albedo_color=Color("#79786f");gm.roughness=.92;g.material=gm;ground.mesh=g;ground.position.y=-.08;add_child(ground)
 lamp=SpotLight3D.new();lamp.position=Vector3(0,2.8,1.22);lamp.rotation_degrees=Vector3(-60,0,0);lamp.spot_range=5.;lamp.spot_angle=56.;lamp.light_color=Color("#ffd9ab");lamp.light_energy=0.;lamp.shadow_enabled=true;add_child(lamp)
 camera=Camera3D.new();add_child(camera);camera.current=true;camera.fov=48.;camera.position=Vector3(3.1,1.65,5.4);camera.look_at(Vector3(0,1.35,0),Vector3.UP)
 call_deferred("render_test")
func render_test()->void:
 var p:=ProjectSettings.globalize_path("res://../qa/quality/M1/house-finish-a56/rev2/"+RenderingServer.get_current_rendering_method());DirAccess.make_dir_recursive_absolute(p);assert(DisplayServer.get_name()!="headless")
 for day in [true,false]:
  sun.light_energy=.57 if day else 0.;world.ambient_light_energy=.30 if day else .12;world.ambient_light_color=Color("#e6e9e9") if day else Color("#95a7c8");world.background_color=Color("#a5b9c6") if day else Color("#131a23");lamp.light_energy=0. if day else 2.5
  var idx:int=0
  for view in [[2.6,1.65,5.4,0.,1.3],[-.9,1.48,1.5,-1.40,1.35],[.72,1.5,1.5,0.,1.35],[2.45,.85,1.45,1.4,.85]]:
   camera.position=Vector3(view[0],view[1],view[2]);camera.look_at(Vector3(view[3],view[4],0),Vector3.UP);for i in range(22):await RenderingServer.frame_post_draw
   assert(get_viewport().get_texture().get_image().save_png(p.path_join(("day" if day else "night")+"-"+str(idx)+".png"))==OK);idx+=1
 export_specimens(p);print("A56_MATERIAL_LAB_OK 8 actual renders boards=",a.board_count," displaced triangles=",a.stone_triangles);get_tree().quit()

func export_specimens(path:String)->void:
 var specimen:=Node3D.new();specimen.name="MineralPlaster1_34x2_55m";add_child(specimen);var m:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(1.34,2.55,.18);box.material=a.plaster;m.mesh=box;specimen.add_child(m);write_glb(specimen,path.path_join("mineral-plaster.glb"));specimen.queue_free()
 specimen=Node3D.new();specimen.name="VerticalTimber1_32x2_44m";add_child(specimen);var board_mesh:Mesh;for ch in a.get_children():
  if ch is MultiMeshInstance3D:board_mesh=ch.multimesh.mesh;break
 assert(board_mesh);for b in a.boards:
  m=MeshInstance3D.new();m.mesh=board_mesh;m.transform=Transform3D(b.basis,b.position);specimen.add_child(m)
 write_glb(specimen,path.path_join("vertical-timber.glb"));specimen.queue_free()
 specimen=Node3D.new();specimen.name="DisplacedStone1_31x1_65m";add_child(specimen);for ch in a.get_children():
  if ch is MeshInstance3D and ch.mesh is ArrayMesh:
   m=MeshInstance3D.new();m.mesh=ch.mesh;specimen.add_child(m)
 assert(specimen.get_child_count()>0);write_glb(specimen,path.path_join("displaced-stone.glb"));specimen.queue_free()
func write_glb(n:Node3D,path:String)->void:
 var doc:=GLTFDocument.new();var state:=GLTFState.new();assert(doc.append_from_scene(n,state)==OK);assert(doc.write_to_filesystem(state,path)==OK);print("A56_EXPORTED_SPECIMEN ",path)
