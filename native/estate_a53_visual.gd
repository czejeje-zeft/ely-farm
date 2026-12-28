extends "res://estate_a53_profile.gd"
const BatchScript=preload("res://static_batch_a53.gd")
var batches:Array[Node3D]=[]
var batch_proof:Array=[]
func swap_shader(m:ShaderMaterial,path:String)->void:
 var values:Dictionary={}
 for item in m.shader.get_shader_uniform_list():values[item.name]=m.get_shader_parameter(item.name)
 m.shader=load(path)
 for info in m.shader.get_shader_uniform_list():
  if values.has(info.name) and values[info.name]!=null:m.set_shader_parameter(info.name,values[info.name])
func setup_exact_batches()->void:
 var home:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 for r in [home.house.shell,home.house.interior,home.house.roof,home.garden]:
  var b:Node3D=BatchScript.new();b.name="ExactStaticBatchA53";r.add_child(b);batch_proof.append({"root":r.name,"stats":b.batch(r,6.)});batches.append(b)
func enable_batches(on:bool)->void:
 for b in batches:b.set_batched(on)
func apply_visual_candidate()->void:
 var home:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
 for m in geometry.terrain_materials:swap_shader(m,"res://estate_terrain_a53.gdshader")
 swap_shader(home.ground_wet,"res://courtyard_a53_ground.gdshader")
 for mm in home.grass_field.batches.values():
  var mat:ShaderMaterial=mm.mesh.surface_get_material(0);swap_shader(mat,"res://grass_a53_lawn.gdshader");mat.set_shader_parameter("color_gain",.80)
 for m in (grass as EstateGrassA43).materials:swap_shader(m,"res://grass_a53_field.gdshader")
 swap_shader(climate_director.sky_shader,"res://climate_sky_a53.gdshader")
 var p:StandardMaterial3D=home.house.mats.plaster;p.albedo_color=Color("#ded9ca");p.normal_scale=.055;p.roughness=.90
 var t:StandardMaterial3D=home.house.mats.timber;t.albedo_color=Color("#8c735b");t.normal_scale=.33;t.roughness=.68
 var g:StandardMaterial3D=home.house.mats.glass;g.albedo_color=Color(.45,.54,.51,.12);g.roughness=.055;g.metallic=.08;g.metallic_specular=.68
 var env:=geometry.world_environment;env.adjustment_enabled=true;env.adjustment_brightness=.99;env.adjustment_contrast=1.065;env.adjustment_saturation=.89
 geometry.sun.shadow_blur=1.9;geometry.sun.directional_shadow_max_distance=31.;climate_director.apply_sample();geometry.sun.light_energy*=.92;env.ambient_light_energy*=1.12;env.ambient_light_color=Color("#e1e5de")
 var materials:Dictionary={}
 for n in geometry.find_children("*","MeshInstance3D",true,false):
  if not n.mesh:continue
  for i in range(n.mesh.get_surface_count()):
   var mat:=n.get_active_material(i) as StandardMaterial3D
   if mat and not materials.has(mat.get_instance_id()):materials[mat.get_instance_id()]=mat
 for mat in materials.values():
  if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.13
 print("A53_VISUAL_APPLIED materials ",materials.size())
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless")
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/visual-a53/wide");DirAccess.make_dir_recursive_absolute(out_a30)
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"porch-lawn","at":Vector2(123.1,48.),"target":geometry.v(127.5,40.5,.38)},{"id":"living-room","at":Vector2(125.85,31.9),"target":geometry.v(123.7,33.5,1.05)},{"id":"crop-lane","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.0)},{"id":"animal-pond","at":Vector2(296.,213.6),"target":geometry.v(296.,205.,.05)},{"id":"garage","at":Vector2(136.,61.),"target":geometry.v(136.,54.,1.2)}]
 for s in sites:
  await staged_view(s.at,s.target);profile.append(await measure(s.id,"before"))
 setup_exact_batches();enable_batches(true)
 for s in sites:
  await staged_view(s.at,s.target);profile.append(await measure(s.id,"batch-only"))
 apply_visual_candidate()
 for s in sites:
  await staged_view(s.at,s.target);profile.append(await measure(s.id,"visual-after"))
 var home:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;assert(home.house.doors.size()==15 and home.house.furniture_count==44)
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"samples":profile,"static_batches":batch_proof,"doors":home.house.doors.size(),"furniture":home.house.furniture_count,"physical_android":false,"note":"Actual matched world cameras; batch-exact material groups retain triangles, colliders and separate animated doors. Visual candidate at native 1x with actual MSAA2. Not gameplay or release approval."},"\t"));f.close();print("A53_NATIVE_VISUAL_OK ",profile.size());get_tree().quit()
