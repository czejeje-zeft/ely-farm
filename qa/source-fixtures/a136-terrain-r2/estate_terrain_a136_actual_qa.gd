extends "res://estate_integrated_a124_farm_life_review.gd"
## Diagnostic only. Same legacy relief source, physical courtyard, real camera,
## actual 2027/05/25 11:30 replay; no new model, no default route or save mutation.
const A136=preload("res://terrain_sampler_a136.gd")
var binder:=A136.new()
var out136:String
var shots136:Array=[]
func a33_path()->String:return "user://ely-a136-qa-save.json"
func settings_path()->String:return "user://ely-a136-qa-settings.json"
func control_path()->String:return "user://ely-a136-qa-controls.json"
func _ready()->void:
 GameState.resume_requested=false;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(DisplayServer.get_name()!="headless" and simulation_fault.is_empty() and lawn_pbr_proof_a125r2.applied and source_ready8 and source_ready12)
 call_deferred("run136")
func shot136(tag:String)->void:
 for i in range(4):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image();assert(im and not im.is_empty());assert(im.save_png(out136.path_join(tag+".png"))==OK)
 var row={"tag":tag,"camera":str(get_viewport().get_camera_3d().global_transform),"clock":simulation_climate.clock.game_ms,"size":str(im.get_size())}
 shots136.append(row)
 var checkpoint:=FileAccess.open(out136.path_join("checkpoint-"+tag+".json"),FileAccess.WRITE)
 checkpoint.store_string(JSON.stringify(row,"\t"));checkpoint.close()
 print("A136_ACTUAL_CAPTURE ",tag)
func exact_a74(mats:Array,old:Array,on:bool)->void:
 for i in range(mats.size()):
  var mat:ShaderMaterial=mats[i];mat.shader=load(A136.A74_PATH) as Shader if on else old[i].shader
  for u in mat.shader.get_shader_uniform_list():
   if old[i].params.has(u.name) and old[i].params[u.name]!=null:mat.set_shader_parameter(u.name,old[i].params[u.name])
func run136()->void:
 lookdev_mode=true;simulation_climate.running=false;set_process(false);set_physics_process(false);climate_director.process_mode=Node.PROCESS_MODE_DISABLED;lights_a55.process_mode=Node.PROCESS_MODE_DISABLED;player.set_pov(false);player.set_control(false);Engine.max_fps=0
 get_viewport().scaling_3d_scale=1.;get_viewport().msaa_3d=Viewport.MSAA_2X
 var t:=float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":5,"day":25,"hour":11,"minute":30,"second":0}));var st:Dictionary=simulation_climate.clock.state();st.elapsed_game_ms=int((t-float(st.start_local_unix))*1000.);st.fractional_game_ms=0.;st.paused=true;assert(simulation_climate.clock.restore(st));simulation_climate._sync();simulation_climate.running=false;climate_director.apply_sample();var sample:Dictionary=simulation_climate.sample();geometry.update_weather_appearance(sample);apply_a55_sample(sample)
 var focal:TreeA26=null
 for tree:TreeA26 in home.dynamic_trees:
  if tree.global_position.distance_to(Vector3(-81.3,-.07,-72.))<.1:focal=tree;break
 assert(focal!=null)
 await staged_view(Vector2(125.3,47.4),focal.global_position+Vector3.UP*focal.height*.46)
 lawn_a54.refresh(true);stream_a54.refresh(true);micro60.refresh(true);gm66.refresh(true);gravel66.refresh(true);trees86.refresh(true)
 var cam:=get_viewport().get_camera_3d();focal.update_state(cam.global_position.distance_to(focal.global_position+Vector3.UP*focal.height*.28),true)
 assert(not gm66.active and focal.state==0)
 var tile:=geometry.get_node_or_null("Rev07_M1_CourtyardRelief") as MeshInstance3D;assert(tile and tile.mesh is PlaneMesh and tile.is_visible_in_tree() and (tile.mesh as PlaneMesh).size==Vector2(38.,50.))
 var mat:=tile.material_override as ShaderMaterial;assert(mat and mat.shader.code.sha256_text()==A136.SOURCE_SHA)
 var geom_before:=tile.mesh;var pose:=tile.global_transform;var original_material:=tile.material_override
 var mats:Array=[];var old:Array=[];var owner_proof:Array=[]
 for m:ShaderMaterial in gm66.base+[gm66.near_mat,gm66.mid_mat]:
  assert(not mats.has(m));mats.append(m);old.append({"shader":m.shader,"params":binder.params(m)});owner_proof.append(binder.inspect(m))
 assert(mats.size()==4 and mats.has(mat))
 var probe:ReflectionProbe=null
 for p in find_children("*","ReflectionProbe",true,false):
  if (p as ReflectionProbe).size.distance_to(Vector3(8.2,3.5,4.1))<.01:assert(probe==null);probe=p as ReflectionProbe
 assert(probe!=null)
 var mask:=probe.reflection_mask;var probe_pose:=probe.global_transform
 var ray_proof:Array=[]
 for norm:Vector2 in [Vector2(.39,.83),Vector2(.55,.79),Vector2(.78,.83),Vector2(.01,.857)]:
  var screen:Vector2=norm*Vector2(get_viewport().size);var origin:Vector3=cam.project_ray_origin(screen);var d:Vector3=cam.project_ray_normal(screen);var at:Vector3=origin+d*((.04-origin.y)/d.y);ray_proof.append({"normalized_screen":str(norm),"world_on_relief_plane":str(at),"plan":str(Vector2(at.x+200.,at.z+125.)),"inside_source_tile":Rect2(108.,16.,38.,50.).has_point(Vector2(at.x+200.,at.z+125.))})
 out136=OS.get_environment("ELY_A136_OUT");if out136.is_empty():out136=ProjectSettings.globalize_path("res://../qa/quality/M6/terrain-a136")
 DirAccess.make_dir_recursive_absolute(out136)
 await shot136("01-original-a125")
 # Identification only. A real unique temporary material on the exact node;
 # diagnostic image must never be presented as improved game graphics.
 var marker:=StandardMaterial3D.new();marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;marker.albedo_color=Color(1.,0.,1.);tile.material_override=marker;await shot136("02-owner-magenta-diagnostic");tile.material_override=original_material
 probe.reflection_mask=0;await shot136("03-a125-probe-mask-zero");probe.reflection_mask=mask
 exact_a74(mats,old,true);await shot136("04-a74-original-probe-on");exact_a74(mats,old,false)
 var probe_only:bool="--probe-only" in OS.get_cmdline_user_args()
 var packed:Dictionary={"ok":false,"skipped":true,"reason":"R4 packed probe-on remained invisible; original diagnostic only"}
 if not probe_only:
  packed=binder.prepare(mats)
  var pack_receipt:=FileAccess.open(out136.path_join("packing-source-receipt.json"),FileAccess.WRITE)
  pack_receipt.store_string(JSON.stringify(packed,"\t"));pack_receipt.close()
  if packed.ok:
   var gpu:=await binder.prove_gpu(self);packed["gpu_texel_proof"]=gpu;packed.ok=gpu.ok
   if gpu.ok:
    binder.set_mode("packed");await shot136("05-packed-a125-probe-on")
    probe.reflection_mask=0;await shot136("05b-packed-a125-probe-mask-zero");probe.reflection_mask=mask
    binder.set_mode("original");assert(binder.restored())
 await shot136("06-original-restored")
 assert(tile.mesh==geom_before and tile.global_transform.is_equal_approx(pose) and tile.material_override==original_material and probe.reflection_mask==mask and probe.global_transform.is_equal_approx(probe_pose) and home.house.facade_a55_proof().all_wall_surfaces_exact_material and lights_a55.fixture_count==45)
 var f:=FileAccess.open(out136.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"source_tile":str(tile.get_path()),"source_tile_bounds":str(tile.global_transform*tile.get_aabb()),"source_materials":owner_proof,"ray_attribution":ray_proof,"actual_probe":str(probe.get_path()),"probe_mask_restored":true,"exact_geometry_restored":true,"facade_preserved":true,"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"packing":packed,"shots":shots136},"\t"));f.close()
 if probe_only:
  print("A136_ACTUAL_PROBE_DIAGNOSTIC_CAPTURED ",shots136.size()," packed_visual_not_accepted");get_tree().quit(0);return
 print("A136_ACTUAL_DIAGNOSTIC_CAPTURED ",shots136.size()," packing=",packed.ok);get_tree().quit(0 if packed.ok else 7)
