extends "res://estate_a53_profile.gd"
const NewField=preload("res://grass_a54_field.gd")
const StreamGrass=preload("res://grass_a54_streaming.gd")
const Belt=preload("res://forest_belt_a54.gd")
const Batch=preload("res://static_batch_a53.gd")
var lawn_a54:Node3D
var stream_a54:Node3D
var forest_a54:Node3D
var house_batches:Array[Node3D]=[]
var exact_proof:Array=[]
var sofa_bounds:AABB
func swap_shader_a54(m:ShaderMaterial,path:String)->void:
 var values:Dictionary={};for item in m.shader.get_shader_uniform_list():values[item.name]=m.get_shader_parameter(item.name)
 m.shader=load(path);for info in m.shader.get_shader_uniform_list():
  if values.has(info.name) and values[info.name]!=null:m.set_shader_parameter(info.name,values[info.name])
func replace_sofa(home:EstateHomesteadA30)->void:
 var root:=home.house.interior.get_node("family-sofa") as Node3D;assert(root)
 for n in root.find_children("*","MeshInstance3D",true,false):n.hide()
 var pivot:=Node3D.new();pivot.name="SourceReviewedModernLinenSofa";pivot.rotation.y=PI*.5;root.add_child(pivot)
 var model:Node3D=(load("res://assets/generated/sofa-a54/modern-timber-linen-sofa-lod1.glb") as PackedScene).instantiate();pivot.add_child(model)
 var first:bool=true;for n in model.find_children("*","MeshInstance3D",true,false):
  var b:AABB=(root.global_transform.affine_inverse()*n.global_transform)*n.mesh.get_aabb();sofa_bounds=b if first else sofa_bounds.merge(b);first=false
 assert(sofa_bounds.size.x<=.83 and sofa_bounds.size.y<=.92 and sofa_bounds.size.z<=2.66,"model stays inside existing collision footprint")
 print("A54_ACTUAL_SOFA_BOUNDS ",sofa_bounds.size)
func apply_new_candidate()->void:
 var home:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
 if RenderingServer.get_current_rendering_method()=="forward_plus":get_viewport().use_taa=true
 # Actual new full-width/height visual sky; no painted forest in horizon.
 var clear:Texture2D=load("res://assets/generated/sky-a54/kloppenheim_03_puresky.hdr");var cloudy:Texture2D=load("res://assets/generated/sky-a54/overcast_soil_puresky.hdr");climate_director.sky_shader.set_shader_parameter("clear_panorama",clear);climate_director.sky_shader.set_shader_parameter("cloudy_panorama",cloudy)
 for m in geometry.hydrography.water_materials:m.set_shader_parameter("panorama",clear)
 for n in (geometry as EstateGeometryA45).pond_meshes:
  if n.material_override is ShaderMaterial:n.material_override.set_shader_parameter("panorama",clear)
 # Real turf PBR and continuous tillage mask derived from exact crop points.
 for m in geometry.terrain_materials:
  swap_shader_a54(m,"res://estate_terrain_a54.gdshader");m.set_shader_parameter("grass_detail",load("res://assets/generated/pasture-a22/Grass001-color.jpg"));m.set_shader_parameter("grass_normal",load("res://assets/generated/pasture-a22/Grass001-normalgl.jpg"));m.set_shader_parameter("cultivated_mask",load("res://assets/generated/ground-a54/cultivated-mask.png"))
 swap_shader_a54(home.ground_wet,"res://courtyard_a54_ground.gdshader")
 # True new grass, existing exact permitted sites; hide previous render only.
 var old_lawn:Node3D=home.grass_field
 if old_lawn:old_lawn.hide();old_lawn.process_mode=Node.PROCESS_MODE_DISABLED
 lawn_a54=NewField.new();lawn_a54.name="A54NewPhysicalLawn";lawn_a54.position=old_lawn.position if old_lawn else home.house.at(4.,10.5,.002);home.garden.add_child(lawn_a54);lawn_a54.lawn=true
 lawn_a54.setup(34.,32.,false,func(p:Vector3)->bool:
  var local:Vector3=home.to_local(lawn_a54.global_position+p);var site:=Vector2(local.x+7.5,local.z+9.);return home.grass_allowed(site) and home.bed_mask(site)<.70)
 for n in lawn_a54.find_children("*","MultiMeshInstance3D",true,false):n.layers=PlanarReflectionA29.GROUND_LAYER
 assert(lawn_a54.sites.size()==(old_lawn.sites.size() if old_lawn else 1677),"permitted lawn sites unchanged")
 grass.hide();grass.process_mode=Node.PROCESS_MODE_DISABLED;stream_a54=StreamGrass.new();add_child(stream_a54);stream_a54.setup(grass)
 forest_a54=Belt.new();forest_a54.name="ActualSurroundingWoodland";geometry.add_child(forest_a54);forest_a54.build()
 # Clear matte plaster, actual wood normals and real remodelled upholstery.
 var p:StandardMaterial3D=home.house.mats.plaster;p.albedo_color=Color("#dedbd1");p.ao_enabled=false;p.normal_scale=.025;p.roughness=.91
 var t:StandardMaterial3D=home.house.mats.timber;t.albedo_color=Color("#9a806b");t.normal_scale=.26;t.roughness=.72
 var g:StandardMaterial3D=home.house.mats.glass;g.albedo_color=Color(.38,.48,.46,.14);g.roughness=.065
 replace_sofa(home)
 # Batch only house static parts, no garden merge (stepping stone issue).
 for r in [home.house.shell,home.house.interior,home.house.roof]:
  var b:Node3D=Batch.new();b.name="ExactStaticA54";r.add_child(b);exact_proof.append({"root":r.name,"stats":b.batch(r,3.5)});b.set_batched(true);house_batches.append(b)
  if r==home.house.interior:
   for n in b.merged:n.visibility_range_end=42.;n.visibility_range_end_margin=4.
 # Less artificial emissive foliage; keep exact meshes and source textures.
 var seen:Dictionary={}
 for n in geometry.find_children("*","MeshInstance3D",true,false):
  if not n.mesh:continue
  for i in range(n.mesh.get_surface_count()):
   var mat:Material=n.get_active_material(i)
   if not mat or seen.has(mat.get_instance_id()):continue
   seen[mat.get_instance_id()]=true
   if mat is StandardMaterial3D and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;mat.alpha_antialiasing_edge=.14
   elif mat is ShaderMaterial and mat.shader.resource_path.ends_with("crop_a44_leaf.gdshader"):swap_shader_a54(mat,"res://crop_a54_leaf.gdshader")
 for n in geometry.find_children("*","MultiMeshInstance3D",true,false):
  var mesh:Mesh=n.multimesh.mesh if n.multimesh else null;if not mesh:continue
  for i in range(mesh.get_surface_count()):
   var mat:=mesh.surface_get_material(i) as ShaderMaterial
   if mat and not seen.has(mat.get_instance_id()) and mat.shader.resource_path.ends_with("crop_a44_leaf.gdshader"):seen[mat.get_instance_id()]=true;swap_shader_a54(mat,"res://crop_a54_leaf.gdshader")
 geometry.sun.directional_shadow_max_distance=25.;geometry.sun.shadow_blur=1.6;climate_director.apply_sample();geometry.world_environment.adjustment_enabled=true;geometry.world_environment.adjustment_saturation=.93;geometry.world_environment.adjustment_contrast=1.035
 print("A54_VISUAL_READY lawn tiles ",lawn_a54.sites.size()," forest ",forest_a54.count)
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/visual-a54/"+("forward" if RenderingServer.get_current_rendering_method()=="forward_plus" else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"porch-lawn","at":Vector2(123.1,48.),"target":geometry.v(127.5,40.5,.38)},{"id":"living-room","at":Vector2(125.85,31.9),"target":geometry.v(123.7,33.5,1.05)},{"id":"crop-lane","at":Vector2(120.,123.),"target":geometry.v(170.,123.,1.0)},{"id":"animal-pond","at":Vector2(296.,213.6),"target":geometry.v(296.,205.,.05)},{"id":"garage","at":Vector2(136.,61.),"target":geometry.v(136.,54.,1.2)}]
 for s in sites:await staged_view(s.at,s.target);profile.append(await measure(s.id,"before"))
 apply_new_candidate()
 for s in sites:
  await staged_view(s.at,s.target);lawn_a54.refresh(true);stream_a54.refresh(true);profile.append(await measure(s.id,"after"))
 var home:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;assert(home.house.doors.size()==15 and home.house.furniture_count==44)
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":true,"samples":profile,"batch_proof":exact_proof,"forest_tree_cards":forest_a54.count,"lawn_sites":lawn_a54.sites.size(),"sofa_bounds_m":[sofa_bounds.size.x,sofa_bounds.size.y,sofa_bounds.size.z],"doors":home.house.doors.size(),"furniture":home.house.furniture_count,"physical_android":false,"visual_gate":"pending actual visual review"},"\t"));f.close();print("A54_WORLD_NATIVE_OK ",profile.size());get_tree().quit()
