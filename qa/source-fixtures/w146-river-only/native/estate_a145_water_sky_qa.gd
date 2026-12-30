extends "res://estate_integrated_a124_farm_life_review.gd"
## One matched actual FarmLife source water viewport per explicit run.
## No renderer default, save, physics, weather authority or gameplay changes.
const Water=preload("res://a145_water_sky_binding.gd")
var binder:=Water.new()
var out145:String
var site145:String
var scenario145:String
var begin145:int
var checkpoints145:Array=[]
var shots145:Array=[]
var failed145:bool=false
var camera145:Camera3D
func a33_path()->String:return "user://ely-a145-water-qa-save.json"
func settings_path()->String:return "user://ely-a145-water-qa-settings.json"
func control_path()->String:return "user://ely-a145-water-qa-controls.json"
func write_a30_save()->bool:return false
func reject145(reason:String)->bool:
 if failed145:return false
 failed145=true
 if binder.active:binder.enable(false)
 print("A145_WATER_QA_REJECTED ",reason)
 push_error("A145 water QA rejected "+reason)
 get_tree().quit(1);return false
func checkpoint145(tag:String)->void:
 var r:Dictionary={"tag":tag,"ms":Time.get_ticks_msec()-begin145}
 checkpoints145.append(r);print("A145_WATER_CHECKPOINT ",JSON.stringify(r))
 if not out145.is_empty():
  var f:=FileAccess.open(out145.path_join("checkpoints.json"),FileAccess.WRITE)
  if f:f.store_string(JSON.stringify(checkpoints145,"\t"));f.close()
func write145(name:String,value:Variant)->bool:
 var f:=FileAccess.open(out145.path_join(name),FileAccess.WRITE)
 if not f:return reject145("write "+name)
 f.store_string(JSON.stringify(value,"\t"));f.close();return true
func _ready()->void:
 begin145=Time.get_ticks_msec();out145=OS.get_environment("ELY_A145_WATER_OUT");site145=OS.get_environment("ELY_A145_WATER_SITE");scenario145=OS.get_environment("ELY_A145_WATER_SCENARIO")
 if DisplayServer.get_name()=="headless" or out145.is_empty() or site145!="river" or scenario145 not in ["daylight","night"]:
  reject145("explicit native site/scenario/output required");return
 if DirAccess.make_dir_recursive_absolute(out145)!=OK or FileAccess.file_exists(a33_path()) or FileAccess.file_exists(settings_path()) or FileAccess.file_exists(control_path()):
  reject145("isolated sandbox required");return
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 checkpoint145("inherited-ready-start")
 await super._ready()
 checkpoint145("inherited-ready-complete")
 if not simulation_fault.is_empty() or not source_ready8 or not source_ready12 or not lawn_pbr_proof_a125r2.applied:
  reject145("actual R5 FarmLife world not ready");return
 call_deferred("run145")
func seek145()->Dictionary:
 var day:int=10 if scenario145=="overcast" else 25
 var hour:int=21 if scenario145=="night" else 11
 var minute:int=0 if scenario145=="night" else 30
 var t:float=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":day,"hour":hour,"minute":minute,"second":0}))
 var st:Dictionary=simulation_climate.clock.state()
 st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true
 if not simulation_climate.clock.restore(st):return {}
 simulation_climate._sync();simulation_climate.running=false
 climate_director.apply_sample()
 var sample:Dictionary=simulation_climate.sample()
 geometry.update_weather_appearance(sample);apply_a55_sample(sample)
 var expected_cloud:float=13.5 if scenario145=="daylight" else (97.5 if scenario145=="overcast" else 98.)
 var expected_ghi:float=794. if scenario145=="daylight" else (515. if scenario145=="overcast" else 0.)
 if absf(float(sample.cloud_cover_pct)-expected_cloud)>.01 or absf(float(sample.solar_wm2)-expected_ghi)>.01:return {}
 return sample
func snapshot145()->Dictionary:
 var collisions:Array=[]
 for n in find_children("*","CollisionShape3D",true,false):
  var c:CollisionShape3D=n as CollisionShape3D
  var body:CollisionObject3D=c.get_parent() as CollisionObject3D
  collisions.append([str(c.get_path()),str(c.global_transform),c.disabled,c.shape.get_instance_id() if c.shape else 0,body.collision_layer if body else 0,body.collision_mask if body else 0])
 var meshes:Array=[]
 for n in geometry.find_children("*","MeshInstance3D",true,false):
  var m:MeshInstance3D=n as MeshInstance3D
  meshes.append([str(m.get_path()),str(m.global_transform),m.mesh.get_instance_id() if m.mesh else 0,m.layers,m.cast_shadow])
 var regions:Dictionary={}
 for key in fish_school.cells:
  var c:Dictionary=fish_school.cells[key]
  regions[key]={"rect":str(c.rect),"count":c.count,"edge":c.edge}
 var gates:Dictionary={}
 for key in sluices:
  var data:Array=[]
  for gate in sluices[key]:data.append([str(gate.global_transform),gate.state()])
  gates[key]=data
 return {"collider_count":collisions.size(),"colliders_sha256":JSON.stringify(collisions).sha256_text(),"mesh_count":meshes.size(),"geometry_sha256":JSON.stringify(meshes).sha256_text(),"water_owners":binder.nodes.size(),"bank_colliders":geometry.hydrography.bank_colliders,"fish_regions":regions,"fish_state_sha256":JSON.stringify(fish_school.state()).sha256_text(),"sluices":gates,"goods_sha256":JSON.stringify(shared_runtime.director.goods.state()).sha256_text(),"inventory_sha256":JSON.stringify(shared_runtime.call("tool_inventory_state")).sha256_text(),"clock":simulation_climate.clock.state(),"fixtures":lights_a55.fixture_count,"facade":home.house.facade_a55_proof()}
func shot145(tag:String)->bool:
 if not binder.non_target_exact("shot-before "+tag):return reject145("non-target source material before "+tag)
 checkpoint145("shot-"+tag+"-start")
 var count:Array[int]=[0]
 var callback:=func():count[0]+=1
 RenderingServer.frame_post_draw.connect(callback)
 var deadline:int=Time.get_ticks_msec()+45000
 while count[0]<4:
  await get_tree().process_frame
  if Time.get_ticks_msec()>deadline:
   RenderingServer.frame_post_draw.disconnect(callback);return reject145("frame timeout "+tag)
 RenderingServer.frame_post_draw.disconnect(callback)
 var im:Image=get_viewport().get_texture().get_image()
 if not im or im.is_empty() or im.get_size()!=Vector2i(1280,720) or im.save_png(out145.path_join(tag+".png"))!=OK:return reject145("capture "+tag)
 shots145.append({"tag":tag,"camera":str(camera145.global_transform),"game_ms":simulation_climate.clock.game_ms,"render_frames":count[0],"engine_elapsed_ms":Time.get_ticks_msec()-begin145,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"shader_TIME_not_frozen":true})
 if not binder.non_target_exact("shot-after "+tag):return reject145("non-target source material after "+tag)
 checkpoint145("shot-"+tag+"-done");return true
func run145()->void:
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false)
 climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED
 player.set_pov(false);player.set_control(false)
 get_window().size=Vector2i(1280,720);get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
 Engine.max_fps=0
 checkpoint145("seek-start")
 var s:Dictionary=seek145()
 if s.is_empty():reject145("historical sample mismatch");return
 checkpoint145("seek-complete")
 var at:=Vector2(424.,125.)
 var target:Vector3=geometry.v(437.,125.,-.42)
 checkpoint145("staged-view-start")
 await staged_view(at,target)
 checkpoint145("staged-view-complete")
 checkpoint145("refresh-lawn-start");lawn_a54.refresh(true);checkpoint145("refresh-lawn-done")
 stream_a54.refresh(true);checkpoint145("refresh-stream-done")
 micro60.refresh(true);checkpoint145("refresh-micro-done")
 gm66.refresh(true);checkpoint145("refresh-mask-done")
 gravel66.refresh(true);checkpoint145("refresh-gravel-done")
 trees86.refresh(true);checkpoint145("refresh-trees-done")
 camera145=get_viewport().get_camera_3d()
 if not camera145:reject145("actual camera missing");return
 player.set_physics_process(false);fish_school.process_mode=Node.PROCESS_MODE_DISABLED;living.process_mode=Node.PROCESS_MODE_DISABLED
 var receipt:Dictionary=binder.bind(geometry,climate_director)
 if receipt.is_empty():reject145("exact 8 water owners/sky/source parameters mismatch");return
 if not write145("water-source-receipt.json",receipt):return
 checkpoint145("source-receipt-complete")
 var before:Dictionary=snapshot145()
 if before.water_owners!=8 or before.fish_regions.size()!=5 or before.sluices.size()!=5 or before.fixtures!=45 or not before.facade.all_wall_surfaces_exact_material:
  reject145("source water/A55/regions mismatch");return
 if not write145("protected-source.json",before):return
 var pose:Transform3D=camera145.global_transform
 var target_index:int=5
 if not await shot145("original"):return
 # Target-owner mask only. Temporary solid marker is a diagnostic, not an
 # accepted visual or fish opacity change; restore before the candidate.
 var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.)
 binder.nodes[target_index].material_override=marker
 if not await shot145("owner-magenta"):binder.nodes[target_index].material_override=binder.source_mats[target_index];return
 binder.nodes[target_index].material_override=binder.source_mats[target_index]
 if not binder.enable(true):reject145("candidate setup");return
 if snapshot145()!=before or camera145.global_transform!=pose:
  reject145("candidate changed physical source/position/ledger");return
 if not await shot145("candidate"):return
 if not binder.enable(false):reject145("restore candidate");return
 if not await shot145("restored"):return
 if snapshot145()!=before or camera145.global_transform!=pose:
  reject145("restore parity");return
 for i in range(8):
  if binder.nodes[i].material_override!=binder.source_mats[i]:reject145("restore water material "+str(i));return
 if not binder.non_target_exact("final-restored"):reject145("final non-target parity");return
 if not write145("proof.json",{"only_river_candidate":true,"non_target_materials_exact":7,"source_integrity_checkpoints":binder.verified_checkpoints,"actual_world":true,"qa_only":true,"site":site145,"scenario":scenario145,"weather_sample":s,"camera_pose_fixed":true,"game_clock_fixed":true,"shader_TIME_not_frozen":true,"source_geometry_and_colliders_preserved":true,"fish_regions_and_gates_preserved":true,"same_canonical_ledger_and_inventory":true,"a55_facade_and_45_lamps_preserved":true,"source_materials_restored":true,"no_new_probe":true,"no_new_planar":true,"sky_only_not_scene_reflection":true,"visual_acceptance":false,"shots":shots145,"checkpoints":checkpoints145}):return
 print("W146_ACTUAL_RIVER_ONLY_AB_CAPTURED_REVIEW_REQUIRED ",site145," ",scenario145);get_tree().quit(0)
