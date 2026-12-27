extends Node3D
var sedan:SedanA36Builder
var camera:Camera3D
var out:String
var rendered:bool
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";out=ProjectSettings.globalize_path("res://../qa/quality/M4/sedan-a36/"+("native" if rendered else "headless"));DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();var sky:=Sky.new();var pano:=PanoramaSkyMaterial.new();pano.panorama=load("res://assets/generated/courtyard-a23/courtyard-sky.hdr");pano.energy_multiplier=.78;sky.sky_material=pano;sky.radiance_size=Sky.RADIANCE_SIZE_256;env.sky=sky;env.background_mode=Environment.BG_SKY;env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;env.ambient_light_energy=.80;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var world:=WorldEnvironment.new();world.environment=env;add_child(world)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-46,-32,0);sun.light_energy=.90;sun.light_color=Color("#f1f0ea");sun.shadow_enabled=true;sun.directional_shadow_max_distance=20.;add_child(sun)
 var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-38,145,0);fill.light_energy=.38;fill.light_color=Color("#dbe6f6");add_child(fill)
 var ground:=MeshInstance3D.new();var p:=PlaneMesh.new();p.size=Vector2(50,50);var m:=StandardMaterial3D.new();m.albedo_texture=load("res://assets/generated/road-a31/asphalt-diffuse.jpg");m.normal_enabled=true;m.normal_texture=load("res://assets/generated/road-a31/asphalt-nor_gl.jpg");m.normal_scale=.45;m.roughness_texture=load("res://assets/generated/road-a31/asphalt-rough.jpg");m.uv1_scale=Vector3(25,25,1);p.material=m;ground.mesh=p;ground.position.y=-.005;add_child(ground)
 sedan=SedanA36Builder.new();sedan.name="OriginalSedanA36";add_child(sedan);sedan.build()
 camera=Camera3D.new();camera.fov=34.;camera.near=.025;camera.far=80.;add_child(camera);camera.make_current()
 call_deferred("review")
func shot(name:String,position:Vector3,target:Vector3)->void:
 if not rendered:return
 camera.position=position;camera.look_at(target)
 for i in range(18):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(out.path_join(name+".png"))==OK)
func review()->void:
 assert(sedan.doors.size()==4 and sedan.wheels.size()==4 and sedan.steering.size()==4)
 await shot("01-front-three-quarter",Vector3(5.5,2.7,-6.7),Vector3(0,.73,0))
 await shot("02-rear-three-quarter",Vector3(-5.5,2.6,6.7),Vector3(0,.73,0))
 await shot("03-profile",Vector3(8.8,1.8,0),Vector3(0,.73,0))
 await shot("04-front-detail",Vector3(2.8,1.4,-4.7),Vector3(.0,.55,-1.55))
 sedan.doors[0].rotation.y=-.83;sedan.doors[2].rotation.y=.83
 await shot("05-open-doors",Vector3(-5.4,2.4,-2.8),Vector3(0,.80,0))
 await shot("06-interior-detail",Vector3(-1.55,1.54,-.55),Vector3(0,.82,-.12))
 for d in sedan.doors:d.rotation.y=0.
 var mesh_count:int=0;var triangles:int=0;var bounds:=AABB();var first:=true
 for n in sedan.find_children("*","MeshInstance3D",true,false):
  mesh_count+=1;var b:AABB=n.global_transform*n.mesh.get_aabb();bounds=b if first else bounds.merge(b);first=false
  for i in range(n.mesh.get_surface_count()):
   var arrays:Array=n.mesh.surface_get_arrays(i)
   if arrays[Mesh.ARRAY_INDEX]!=null and not arrays[Mesh.ARRAY_INDEX].is_empty():triangles+=arrays[Mesh.ARRAY_INDEX].size()/3
   else:triangles+=arrays[Mesh.ARRAY_VERTEX].size()/3
 for n in sedan.find_children("*","MultiMeshInstance3D",true,false):
  for i in range(n.multimesh.mesh.get_surface_count()):
   var a:Array=n.multimesh.mesh.surface_get_arrays(i)
   var tris:int=a[Mesh.ARRAY_INDEX].size()/3 if a[Mesh.ARRAY_INDEX]!=null and not a[Mesh.ARRAY_INDEX].is_empty() else a[Mesh.ARRAY_VERTEX].size()/3
   triangles+=tris*n.multimesh.instance_count
 var exporter:=GLTFDocument.new();var state:=GLTFState.new();var result:int=exporter.append_from_scene(sedan,state)
 var export_ok:bool=false
 if result==OK:export_ok=exporter.write_to_filesystem(state,out.path_join("sedan-a36-original.glb"))==OK
 var report={"rendered":rendered,"original_geometry":true,"mesh_nodes":mesh_count,"triangle_count":triangles,"bounds_m":[bounds.size.x,bounds.size.y,bounds.size.z],"separate_doors":4,"rolling_wheels":4,"steering_pivots":4,"exported_GLTF":export_ok,"qualification":"actual visual review pending; door transforms manually posed, no vehicle dynamics or collision gameplay"}
 var f:=FileAccess.open(out.path_join("specimen.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close();print("SEDAN_A36_SPECIMEN_OK ",report);get_tree().quit()
