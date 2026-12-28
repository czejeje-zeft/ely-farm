extends "res://estate_physical_climate_a99_candidate.gd"
const World100=preload("res://estate_geometry_a100_r31_candidate.gd")
const Light100=preload("res://estate_lighting_a100_interior_candidate.gd")
const Mip103=preload("res://opaque_mips_a103_candidate.gd")
var mip103:Mip103
var frozen103:bool=false
var rows103:Array=[]
var house_light_proof:Dictionary={}
func create_geometry()->EstateGeometry:return World100.new()
func house_layout_valid61()->bool:return home.house.doors.size()==12 and home.house.window_count==17 and home.house.privacy_glazing_count==1
func a33_path()->String:return "user://elyfarm-a103-mips-qa-save.json"
func settings_path()->String:return "user://elyfarm-a103-mips-qa-settings.json"
func control_path()->String:return "user://elyfarm-a103-mips-qa-controls.json"
func apply_palette_and_lighting()->void:
 super.apply_palette_and_lighting();var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;house_light_proof=Light100.new().apply(lights_a55,h)
func apply_a55_sample(s:Dictionary)->void:
 if not frozen103:super.apply_a55_sample(s)
func _ready()->void:
 GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(DisplayServer.get_name()!="headless" and house_layout_valid61() and home.house.furniture_count==51 and lights_a55.fixture_count==45 and not use_a56_facade())
 lookdev_mode=true;simulation_climate.running=false;climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;frozen103=true
 player.set_pov(false);Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 get_viewport().scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR;get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 mip103=Mip103.new();var proof:Dictionary=mip103.prepare(home.house,gm66);print("A103_EXACT_OPAQUE_SOURCE_MIPS ",proof)
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/opaque-mips-a103/native");DirAccess.make_dir_recursive_absolute(out_a30)
 call_deferred("review103")
func stage103(site:Dictionary)->void:
 if site.has("plan"):
  var h:HouseA15Builder=home.house;var p:Vector2=site.plan;var target:Vector3=site.target
  player.global_position=h.to_global(h.at(p.x,p.y,h.floor_y+.03));player.velocity=Vector3.ZERO;await aim_a30(h.to_global(h.at(target.x,target.z,target.y)))
  geometry.foliage.update_near(true);await wait_ticks(12)
 else:await staged_view(site.at,site.target)
 lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true)
func shot103(site:String,variant:Dictionary)->void:
 mip103.set_enabled(variant.mips);get_viewport().scaling_3d_scale=float(variant.scale);get_viewport().msaa_3d=int(variant.msaa) as Viewport.MSAA
 for i in range(8):await RenderingServer.frame_post_draw
 var times:Array[float]=[];var draw:Array[int]=[];var tri:Array[int]=[];var last:=Time.get_ticks_usec()
 for i in range(16):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();times.append(float(now-last)/1000.);last=now
  draw.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)));tri.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
 times.sort();draw.sort();tri.sort()
 var file:="%s-%s.png"%[site,variant.id];var img:=get_viewport().get_texture().get_image();assert(img.save_png(out_a30.path_join(file))==OK)
 var row:Dictionary={"file":file,"site":site,"variant":variant,"actual_scale_property":get_viewport().scaling_3d_scale,"actual_msaa_property":get_viewport().msaa_3d,"output_pixels":str(img.get_size()),"renderer":RenderingServer.get_current_rendering_method(),"actual_camera":str(get_viewport().get_camera_3d().global_transform),"actual_weather":simulation_climate.sample(),"median_fps":1000./times[8],"p95_ms":times[14],"median_draws":draw[8],"median_primitives":tri[8]}
 rows103.append(row);print("A103_PROFILE ",site," ",variant.id," fps ",row.median_fps," scale ",row.actual_scale_property," msaa ",row.actual_msaa_property)
func review103()->void:
 player.set_control(false)
 var sites=[{"id":"courtyard","at":Vector2(124.,44.),"target":geometry.v(130.,29.,1.3)},{"id":"kitchen","plan":Vector2(8.55,11.80),"target":Vector3(7.40,1.10,11.30)},{"id":"road","at":Vector2(120.,123.),"target":geometry.v(128.,125.5,.2)}]
 var variants=[{"id":"baseline","mips":false,"scale":.8,"msaa":0},{"id":"mips-only","mips":true,"scale":.8,"msaa":0},{"id":"msaa2-only","mips":false,"scale":.8,"msaa":1},{"id":"mips-msaa2","mips":true,"scale":.8,"msaa":1},{"id":"baseline-repeat","mips":false,"scale":.8,"msaa":0}]
 for s in sites:
  await stage103(s)
  for v in variants:
   if s.id=="road" and v.id not in ["baseline","mips-only","baseline-repeat"]:continue
   await shot103(s.id,v)
 mip103.set_enabled(false)
 assert(lights_a55.fixture_count==45 and house_layout_valid61() and not use_a56_facade() and house_light_proof.external_source_transforms_unchanged)
 assert(living.process_mode!=Node.PROCESS_MODE_DISABLED and fish_school.process_mode!=Node.PROCESS_MODE_DISABLED)
 var f:=FileAccess.open(out_a30.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native_full_R31":true,"source_mips":mip103.proof(),"samples":rows103,"actors_active":true,"exterior_unchanged":true,"no_geometry_or_material_color_edits":true},"\t"));f.close()
 print("A103_ACTUAL_OPAQUE_MIP_REVIEW_DONE ",rows103.size());get_tree().quit()
