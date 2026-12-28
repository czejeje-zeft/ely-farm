extends "res://estate_a55_lighting_visual.gd"
const Finish=preload("res://house_finish_a56.gd")
var finish_a56:Node3D
var gi_a56:VoxelGI
var a56_records:Array=[]
func set_high_a56(on:bool)->void:
 var e:Environment=geometry.world_environment;e.ssao_enabled=on;e.ssao_radius=.85;e.ssao_intensity=1.6;e.ssil_enabled=on;e.ssil_radius=1.35;e.ssil_intensity=.68;e.glow_enabled=on;e.glow_bloom=.045;e.glow_intensity=.38;e.volumetric_fog_enabled=on;e.volumetric_fog_density=.0013;e.volumetric_fog_length=65.;e.volumetric_fog_albedo=Color("#e0e3e5");geometry.sun.light_angular_distance=.65 if on else 0.;geometry.sun.shadow_blur=1.6
func capture_a56(site:Dictionary,minute:float,tag:String,high:bool)->void:
 set_time_a55(minute);await staged_view(site.at,site.target);lawn_a54.refresh(true);stream_a54.refresh(true);set_high_a56(high);if high:geometry.world_environment.ambient_light_energy=.26 if minute<900. else .06
 var row:=await measure(site.id,tag);row["time"]=climate.time_label();row["ssao"]=geometry.world_environment.ssao_enabled;row["ssil"]=geometry.world_environment.ssil_enabled;row["volumetric_fog"]=geometry.world_environment.volumetric_fog_enabled;row["glow"]=geometry.world_environment.glow_enabled;row["voxelgi_data"]=gi_a56!=null and gi_a56.data!=null;a56_records.append(row)
func install_gi_a56(home:EstateHomesteadA30)->void:
 gi_a56=VoxelGI.new();gi_a56.name="HouseLocalVoxelIndirectLight";gi_a56.size=Vector3(17.2,4.8,20.2);gi_a56.subdiv=VoxelGI.SUBDIV_64;home.house.add_child(gi_a56);gi_a56.position=Vector3(0.,1.9,0.)
 for n in home.house.find_children("*","MeshInstance3D",true,false):
  var m:=n as MeshInstance3D;if not m.is_visible_in_tree() or not m.mesh:continue
  var excluded:bool=false;for i in range(m.mesh.get_surface_count()):
   var mat:=m.get_active_material(i);if mat is StandardMaterial3D and mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:excluded=true;break
  m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED if excluded else GeometryInstance3D.GI_MODE_STATIC
 gi_a56.bake(home.house,false);assert(gi_a56.data!=null,"actual voxel GI bake failed");gi_a56.data.interior=true;gi_a56.data.energy=1.1;print("A56_ACTUAL_VOXEL_GI_BAKED ",gi_a56.data.get_bounds())
func run_profile()->void:
 assert(DisplayServer.get_name()!="headless");var high:bool=RenderingServer.get_current_rendering_method()=="forward_plus";out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/visual-a56/high-v1/"+("forward" if high else "compatibility"));DirAccess.make_dir_recursive_absolute(out_a30)
 apply_new_candidate();apply_palette_and_lighting();climate_director.process_mode=Node.PROCESS_MODE_DISABLED;var home:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"living-room","at":Vector2(125.85,31.9),"target":geometry.v(123.7,33.5,1.05)},{"id":"wall-detail","at":Vector2(126.4,40.8),"target":geometry.v(128.75,41.5,1.42)}]
 if high:
  # Local high-profile demonstration only; no Forward+ forced on mobile or the user's old laptop.
  for s in sites.slice(0,2):await capture_a56(s,1260.,"a55-no-high",false)
 else:
  for s in sites:await capture_a56(s,720.,"a55-noon",false);await capture_a56(s,1260.,"a55-night",false)
 finish_a56=Finish.new();finish_a56.name="ReviewedMaterialFinishA56";home.house.add_child(finish_a56);finish_a56.apply_house(home);finish_a56.add_warm_facade_lamps(lights_a55,home);assert(finish_a56.board_count>30 and finish_a56.stone_triangles>1000)
 if high:
  for s in sites.slice(0,2):await capture_a56(s,1260.,"a56-high-night",true)
  install_gi_a56(home);await get_tree().create_timer(4.).timeout;for s in sites.slice(0,2):await capture_a56(s,1260.,"a56-voxel-night",true);await capture_a56(s,720.,"a56-voxel-day",true)
 else:
  for s in sites:await capture_a56(s,720.,"a56-noon",false);await capture_a56(s,1260.,"a56-night",false)
 var f:=FileAccess.open(out_a30.path_join("visual.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"renderer":RenderingServer.get_current_rendering_method(),"board_count":finish_a56.board_count,"displaced_stone_triangles":finish_a56.stone_triangles,"samples":a56_records,"doors":home.house.doors.size(),"windows":home.house.window_count,"physical_android":false,"visual_gate":"pending visual review"},"\t"));f.close();print("A56_WORLD_RENDER_OK ",a56_records.size());get_tree().quit()
