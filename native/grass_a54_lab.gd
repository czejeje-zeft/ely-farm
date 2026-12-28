extends Node3D
const NewField=preload("res://grass_a54_field.gd")
var old:GrassA24Field
var fresh:Node3D
var camera:Camera3D
var out:String
var proof:Array=[]
var detail:bool=false
func _ready()->void:
 assert(DisplayServer.get_name()!="headless");detail=RenderingServer.get_current_rendering_method()=="forward_plus"
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/grass-a54/"+("forward" if detail else "compatibility"));DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();env.background_mode=Environment.BG_SKY;var sky:=Sky.new();sky.radiance_size=Sky.RADIANCE_SIZE_128;var sky_mat:=PanoramaSkyMaterial.new();sky_mat.panorama=load("res://assets/generated/sky-a54/kloppenheim_03_puresky.hdr");sky_mat.energy_multiplier=1.35;sky.sky_material=sky_mat;env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY if detail else Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#d8e5d8");env.ambient_light_energy=.47;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.adjustment_enabled=true;env.adjustment_saturation=.94
 if detail:env.ssao_enabled=true;env.ssao_radius=.45;env.ssao_intensity=1.55;env.ssil_enabled=true;env.ssil_radius=.7;env.ssil_intensity=.48
 var w:=WorldEnvironment.new();w.environment=env;add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48.,-44.,0.);sun.light_color=Color("#fff3df");sun.light_energy=.65;sun.shadow_enabled=true;sun.shadow_blur=1.5;sun.light_angular_distance=.65;sun.directional_shadow_max_distance=14.;add_child(sun)
 var g:=StandardMaterial3D.new();var base:="res://assets/generated/pasture-a22/Grass001-";g.albedo_texture=load(base+"color.jpg");g.normal_enabled=true;g.normal_texture=load(base+"normalgl.jpg");g.normal_scale=.85;g.roughness_texture=load(base+"roughness.jpg");g.roughness=1.;g.ao_enabled=true;g.ao_texture=load(base+"ambientocclusion.jpg");g.albedo_color=Color("#c7d6bc");g.uv1_scale=Vector3(4.2,5.0,1.);g.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 var floor:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(9.,10.);plane.material=g;floor.mesh=plane;add_child(floor)
 var extra:=MeshInstance3D.new();var surround:=PlaneMesh.new();surround.size=Vector2(80.,80.);var ground:=g.duplicate() as StandardMaterial3D;ground.uv1_scale=Vector3(36.,36.,1.);surround.material=ground;extra.mesh=surround;extra.position.y=-.007;add_child(extra)
 camera=Camera3D.new();camera.near=.012;camera.far=140.;camera.fov=70.;add_child(camera);camera.make_current();get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_4X if detail else Viewport.MSAA_2X
 if detail:get_viewport().use_taa=true
 old=GrassA24Field.new();add_child(old);old.build(9.,10.,detail)
 fresh=NewField.new();fresh.lawn=true;add_child(fresh);fresh.setup(9.,10.,detail);fresh.hide();fresh.process_mode=Node.PROCESS_MODE_DISABLED;call_deferred("run")
func shot(name:String)->Dictionary:
 for i in range(12):await RenderingServer.frame_post_draw
 var times:Array[float]=[];var t0:=Time.get_ticks_usec();for i in range(35):
  await RenderingServer.frame_post_draw;var t:=Time.get_ticks_usec();times.append(float(t-t0)/1000.);t0=t
 times.sort();var file:=name+".png";assert(get_viewport().get_texture().get_image().save_png(out.path_join(file))==OK);return {"file":file,"median_fps":1000./times[17],"p95_ms":times[33],"mode":RenderingServer.get_current_rendering_method()}
func run()->void:
 var poses=[{"name":"eye","position":Vector3(0.,1.63,3.85),"target":Vector3(.1,.05,-1.7),"fov":65.},{"name":"low","position":Vector3(-.22,.43,2.7),"target":Vector3(.25,.085,.2),"fov":57.},{"name":"macro","position":Vector3(.12,.20,.86),"target":Vector3(.05,.065,.28),"fov":44.},{"name":"top","position":Vector3(0.,4.8,.20),"target":Vector3(0.,0.,0.),"fov": sixty()}]
 for i in range(2):
  old.visible=i==0;old.process_mode=Node.PROCESS_MODE_INHERIT if i==0 else Node.PROCESS_MODE_DISABLED;fresh.visible=i==1;fresh.process_mode=Node.PROCESS_MODE_INHERIT if i==1 else Node.PROCESS_MODE_DISABLED
  for p in poses:
   camera.position=p.position;camera.fov=p.fov;camera.look_at(p.target,Vector3.FORWARD if p.name=="top" else Vector3.UP);old.update_lod(true);fresh.refresh(true);var row:=await shot(("old" if i==0 else "new")+"-"+p.name);row["geometry"]=old.metrics() if i==0 else fresh.report();proof.append(row);print("A54_GRASS_ACTUAL ",row.file," ",row.median_fps)
 var f:=FileAccess.open(out.path_join("comparison.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"renderer":RenderingServer.get_current_rendering_method(),"actual_samples":proof,"physical_android":false},"\t"));f.close();print("A54_GRASS_NATIVE_OK ",proof.size());get_tree().quit()
func sixty()->float:return 60.
