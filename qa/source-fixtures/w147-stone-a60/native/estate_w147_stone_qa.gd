extends "res://estate_integrated_a124_farm_life_review.gd"
const W147=preload("res://stone_w147_binding.gd")
const SurfaceWet=preload("res://surface_moisture_a29.gd")
var binder147:=W147.new()
var out147:String
var start147:int
var cam147:Camera3D
var shots147:Array=[]
var protected147:Array=[]
var failed147:bool=false
func a33_path()->String:return "user://ely-w147-stone-qa-save.json"
func settings_path()->String:return "user://ely-w147-stone-qa-settings.json"
func control_path()->String:return "user://ely-w147-stone-qa-controls.json"
func write_a30_save()->bool:return false
func reject147(reason:String)->bool:
 if failed147:return false
 failed147=true
 if binder147.active:binder147.enable(false)
 print("W147_NATIVE_REJECTED ",reason);push_error("W147 "+reason);get_tree().quit(1);return false
func checkpoint147(tag:String)->void:
 print("W147_NATIVE_CHECKPOINT ",tag," ms=",Time.get_ticks_msec()-start147)
func write147(name:String,data:Variant)->bool:
 var f:=FileAccess.open(out147.path_join(name),FileAccess.WRITE)
 if not f:return reject147("write "+name)
 f.store_string(JSON.stringify(data,"\t"));f.close();return true
func _ready()->void:
 start147=Time.get_ticks_msec();out147=OS.get_environment("ELY_W147_OUT")
 if DisplayServer.get_name()=="headless" or out147.is_empty() or "--w147-actual-stone-ab" not in OS.get_cmdline_user_args():
  reject147("explicit native flag/output required");return
 if DirAccess.make_dir_recursive_absolute(out147)!=OK or FileAccess.file_exists(a33_path()) or FileAccess.file_exists(settings_path()) or FileAccess.file_exists(control_path()):
  reject147("isolated XDG save namespace required");return
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 checkpoint147("inherited-ready-start");await super._ready();checkpoint147("inherited-ready-complete")
 if not simulation_fault.is_empty() or not source_ready8 or not source_ready12 or not lawn_pbr_proof_a125r2.applied:
  reject147("actual R5 FarmLife source not ready");return
 call_deferred("run147")
func seek147(wet:bool)->Dictionary:
 var t:float=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":12 if wet else 25,"hour":14 if wet else 11,"minute":30,"second":0}))
 var st:Dictionary=simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
 if not simulation_climate.clock.restore(st):return {}
 simulation_climate._sync();simulation_climate.running=false
 climate_director.apply_sample()
 var sample:Dictionary=simulation_climate.sample()
 if absf(float(sample.cloud_cover_pct)-(72. if wet else 13.5))>.01 or absf(float(sample.solar_wm2)-(408. if wet else 794.))>.01 or absf(float(sample.rain_mm_per_hr)-(1.2 if wet else 0.))>.01:return {}
 # Coherent, source-model reconstructed surface moisture from the preceding six
 # historical hours, 5-minute actual bank samples. Not measured soil moisture.
 var replay:=SurfaceWet.new()
 var rain_receipt:Array=[]
 for i in range(72):
  var from_time:float=t-21600.+300.*float(i)
  var w:Dictionary=simulation_climate.history.sample(from_time,simulation_climate.seed_value)
  if w.is_empty():return {}
  replay.advance(5.,float(w.rain));rain_receipt.append([from_time,w.source_local_unix,w.rain_mm_per_hr,w.rain])
 if not wet and (replay.saturation>.12 or float(sample.rain)>.05 or replay.ponding>.12):return {}
 if wet and (replay.saturation<.55 or replay.saturation>.60 or replay.ponding>.12):return {}
 if not moisture.restore(replay.state()):return {}
 geometry.update_weather_appearance(sample);apply_a55_sample(sample)
 home.apply_wet(moisture,get_viewport().get_camera_3d())
 return {"historical_sample":sample,"source_moisture_replay":rain_receipt,"observed_model_state":moisture.state(),"condition":"wet" if wet else "dry","source_model_replay_not_measured_soil":true}
func material_stamp147(m:Material)->Variant:
 if m is ShaderMaterial:
  var q:Dictionary={}
  for u in m.shader.get_shader_uniform_list():q[u.name]=str(m.get_shader_parameter(u.name))
  return [m.get_instance_id(),m.shader.resource_path,m.shader.code.sha256_text(),q]
 if m is StandardMaterial3D:return [m.get_instance_id(),str(m.albedo_color),m.roughness,m.metallic_specular,str(m.albedo_texture),str(m.normal_texture)]
 return m.get_instance_id() if m else 0
func protected_snapshot147()->Dictionary:
 var collision:Array=[]
 for n in find_children("*","CollisionShape3D",true,false):
  var c:CollisionShape3D=n as CollisionShape3D
  if c.get_parent()==player:continue
  collision.append([str(c.get_path()),str(c.global_transform),c.disabled,c.shape.get_instance_id() if c.shape else 0])
 var world_mesh:Array=[]
 for n in geometry.find_children("*","MeshInstance3D",true,false):
  var m:MeshInstance3D=n as MeshInstance3D
  world_mesh.append([str(m.get_path()),str(m.global_transform),m.mesh.get_instance_id() if m.mesh else 0,m.layers,m.visible])
 var other_mm:Array=[]
 for n in geometry.find_children("*","MultiMeshInstance3D",true,false):
  var m:MultiMeshInstance3D=n as MultiMeshInstance3D
  if binder147.groups.has(m) or binder147.candidate_nodes.has(m):continue
  if m.multimesh:other_mm.append([str(m.get_path()),m.multimesh.get_instance_id(),m.multimesh.mesh.get_instance_id() if m.multimesh.mesh else 0,m.multimesh.instance_count,m.visible,str(m.global_transform),var_to_bytes(m.multimesh.buffer).hex_encode().sha256_text()])
 var mats:Array=[]
 for m in geometry.terrain_materials:mats.append(material_stamp147(m))
 return {"colliders_sha":JSON.stringify(collision).sha256_text(),"colliders_count":collision.size(),"source_world_mesh_sha":JSON.stringify(world_mesh).sha256_text(),"other_multimesh_sha":JSON.stringify(other_mm).sha256_text(),"other_multimesh_count":other_mm.size(),"terrain_materials_sha":JSON.stringify(mats).sha256_text(),"sky_material_sha":JSON.stringify(material_stamp147(climate_director.sky_shader)).sha256_text(),"clock":simulation_climate.clock.state(),"moisture":moisture.state(),"a55_facade":home.house.facade_a55_proof(),"fixtures":lights_a55.fixture_count,"goods":JSON.stringify(shared_runtime.director.goods.state()).sha256_text(),"inventory":JSON.stringify(shared_runtime.call("tool_inventory_state")).sha256_text()}
func shot147(tag:String,expect_active:bool,baseline:Dictionary,pose:Transform3D,distance:float)->bool:
 if not binder147.exact_state(expect_active) or protected_snapshot147()!=baseline or cam147.global_transform!=pose:
  return reject147("pre-shot protected source changed "+tag)
 checkpoint147("shot-start "+tag)
 var count:Array[int]=[0];var callback:=func():count[0]+=1
 RenderingServer.frame_post_draw.connect(callback)
 var deadline:int=Time.get_ticks_msec()+60000
 while count[0]<3:
  await get_tree().process_frame
  if Time.get_ticks_msec()>deadline:
   RenderingServer.frame_post_draw.disconnect(callback);return reject147("render timeout "+tag)
 RenderingServer.frame_post_draw.disconnect(callback)
 var im:Image=get_viewport().get_texture().get_image()
 if not im or im.is_empty() or im.get_size()!=Vector2i(1280,720) or im.save_png(out147.path_join(tag+".png"))!=OK:return reject147("capture "+tag)
 if not binder147.exact_state(expect_active) or protected_snapshot147()!=baseline or cam147.global_transform!=pose:return reject147("post-shot protected source changed "+tag)
 shots147.append({"tag":tag,"camera":str(pose),"distance_m":distance,"game_ms":simulation_climate.clock.game_ms,"render_frames":count[0],"source_protected":true,"candidate_active":expect_active,"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})
 checkpoint147("shot-done "+tag);return true
func run147()->void:
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false)
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false)
 get_window().size=Vector2i(1280,720);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
 Engine.max_fps=0;checkpoint147("historical dry seek start")
 var dry:Dictionary=seek147(false)
 if dry.is_empty():reject147("coherent dry historical sample not established");return
 if not write147("weather-source.json",dry):return
 var center:Vector3=home.to_global(home.stone_positions[9]);var target:Vector3=center+Vector3.UP*.049
 var horizontal:=Vector3(.32,0.,.9474).normalized()
 var behind:Vector3=center+horizontal*7.2
 checkpoint147("stage source view start")
 await staged_view(Vector2(behind.x+200.,behind.z+125.),target)
 checkpoint147("stage source view done")
 player.set_physics_process(false);fish_school.process_mode=Node.PROCESS_MODE_DISABLED;living.process_mode=Node.PROCESS_MODE_DISABLED
 var pc:Camera3D=get_viewport().get_camera_3d()
 if not pc:reject147("native source camera missing");return
 cam147=Camera3D.new();cam147.name="W147ActualQAStoneCamera";cam147.fov=pc.fov;cam147.near=pc.near;cam147.far=pc.far;cam147.cull_mask=pc.cull_mask;add_child(cam147);cam147.current=true
 if not binder147.bind(stone60,home,float(moisture.saturation)):
  reject147("actual A60 binding rejected");return
 if not write147("source-binding.json",binder147.receipt):return
 checkpoint147("actual 183 physical-visual rays start")
 await get_tree().physics_frame
 var support:Dictionary=binder147.support_gate(player)
 if support.is_empty():reject147("actual support/ground gate rejected before images");return
 if not write147("actual-support.json",support):return
 checkpoint147("actual 183 physical-visual rays pass")
 var dry_binder:RefCounted=binder147
 for v in [{"id":"09m","distance":.9,"height":.62},{"id":"2m","distance":2.,"height":1.2},{"id":"6m","distance":6.,"height":1.65}]:
  if not await capture_view147(v,"dry",target,horizontal):return
 if not binder147.exact_state(false):reject147("dry original restoration");return
 var dry_state:Dictionary={"clock":simulation_climate.clock.state(),"moisture":moisture.state(),"sky":material_stamp147(climate_director.sky_shader),"material":material_stamp147(stone60.stone_mat)}
 if not write147("dry-proof.json",{"shots":shots147,"all_19_source_restored":true,"support":support.max_abs_top_error_m,"source_state":dry_state}):return
 dry_binder.release();await get_tree().process_frame;await get_tree().process_frame
 checkpoint147("historic wet seek start")
 var wet:Dictionary=seek147(true)
 if wet.is_empty():reject147("coherent wet historical replay not established");return
 if not write147("weather-source-wet.json",wet):return
 binder147=W147.new()
 if not binder147.bind(stone60,home,float(moisture.saturation)):reject147("wet actual A60 source binding");return
 if not write147("source-binding-wet.json",binder147.receipt):return
 checkpoint147("wet actual 183 physical-visual rays start")
 await get_tree().physics_frame
 var wet_support:Dictionary=binder147.support_gate(player)
 if wet_support.is_empty():reject147("wet actual support/ground gate");return
 if not write147("actual-support-wet.json",wet_support):return
 checkpoint147("wet actual 183 physical-visual rays pass")
 if not await capture_view147({"id":"2m","distance":2.,"height":1.2},"wet",target,horizontal):return
 if not binder147.exact_state(false):reject147("wet original restoration");return
 binder147.release();await get_tree().process_frame;await get_tree().process_frame
 if seek147(false).is_empty():reject147("restore exact dry weather");return
 var restored_state:Dictionary={"clock":simulation_climate.clock.state(),"moisture":moisture.state(),"sky":material_stamp147(climate_director.sky_shader),"material":material_stamp147(stone60.stone_mat)}
 if restored_state!=dry_state or not dry_binder.originals_restored():reject147("dry weather or original source restore mismatch");return
 if not write147("weather-restoration.json",{"dry_restored":true,"same_exact_source_state":true,"all_19_originals_restored":true,"state":restored_state}):return
 if not write147("proof.json",{"actual_world":true,"qa_only":true,"source_centers_preserved":19,"physical_collision_objects_preserved":19,"candidate_subset_indices":[8,9,10],"actual_ray_samples_per_condition":183,"dry_max_abs_top_error_m":support.max_abs_top_error_m,"wet_max_abs_top_error_m":wet_support.max_abs_top_error_m,"source_grass_sky_unchanged_within_pairs":true,"dry_source":true,"wet_source":true,"source_restored":true,"shots":shots147,"protected":protected147,"grass_clipping_visual_review_required":true,"full_scan":false,"visual_acceptance":false}):return
 print("W147_ACTUAL_DRY_WET_THREE_STONES_AB_CAPTURED_REVIEW_REQUIRED");get_tree().quit(0)
func capture_view147(v:Dictionary,condition:String,target:Vector3,horizontal:Vector3)->bool:
 var distance:float=v.distance;var h:float=v.height;var ahead:float=sqrt(distance*distance-h*h)
 cam147.global_position=target+horizontal*ahead+Vector3.UP*h;cam147.look_at(target)
 if absf(cam147.global_position.distance_to(target)-distance)>.00001:return reject147("camera distance")
 checkpoint147("source stream refresh "+str(v.id))
 lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true);trees86.refresh(true)
 # Grass/soil and all other actual source ownership frozen during each pair.
 var pose:Transform3D=cam147.global_transform
 var baseline:Dictionary=protected_snapshot147()
 if baseline.fixtures!=45 or not baseline.a55_facade.all_wall_surfaces_exact_material:return reject147("A55 source facade/lights")
 protected147.append({"view":v.id,"condition":condition,"source":baseline})
 if not await shot147(condition+"-"+str(v.id)+"-original",false,baseline,pose,distance):return false
 if not binder147.enable(true):return reject147("candidate switch")
 if not await shot147(condition+"-"+str(v.id)+"-candidate",true,baseline,pose,distance):return false
 if not binder147.enable(false):return reject147("source restore switch")
 if not await shot147(condition+"-"+str(v.id)+"-restored",false,baseline,pose,distance):return false
 return true
