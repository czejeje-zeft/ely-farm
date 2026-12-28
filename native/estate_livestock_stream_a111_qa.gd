extends "res://estate_integrated_a111_candidate.gd"
const LazyGeometry=preload("res://estate_geometry_a111_lazy_animals_candidate.gd")
const ProxySkip=preload("res://estate_geometry_a111_greenhouse_proxy_skip_candidate.gd")
var start_ms:int=0
var stage_marks:Array[Dictionary]=[]
var frozen:bool=true
func create_geometry()->EstateGeometry:
 if "--skip-greenhouse-proxy" in OS.get_cmdline_user_args():return ProxySkip.new()
 return LazyGeometry.new() if "--lazy-animals" in OS.get_cmdline_user_args() else super.create_geometry()
func a33_path()->String:return "user://elyfarm-a111-livestock-stream-qa-save.json"
func settings_path()->String:return "user://elyfarm-a111-livestock-stream-qa-settings.json"
func control_path()->String:return "user://elyfarm-a111-livestock-stream-qa-controls.json"
func update_loading(msg:String,value:float)->void:
 super.update_loading(msg,value)
 var r:Dictionary={"stage":msg,"fraction":value,"elapsed_ms":Time.get_ticks_msec()-start_ms}
 stage_marks.append(r);print("A111_ACTUAL_STARTUP_STAGE ",JSON.stringify(r))
func apply_new_candidate()->void:
 var t:=Time.get_ticks_msec();super.apply_new_candidate();print("A111_ACTUAL_VISUAL_INSTALL_MS ",Time.get_ticks_msec()-t)
func _process(dt:float)->void:
 if not frozen:super._process(dt)
func _ready()->void:
 assert("--a111-lazy-livestock-qa" in OS.get_cmdline_user_args())
 start_ms=Time.get_ticks_msec()
 GameState.resume_requested=false;GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(simulation_fault.is_empty() and needs_ready and is_instance_valid(farm_services))
 var m=geometry.animals;var r=shared_runtime
 assert(m==living and m.agents.size()==206 and not m.visible and not m.active and not r.livestock_arrived and not r.arrival_readiness().ready)
 assert(not r.request_arrival("qa-no-early-arrival",true,true).ok and not r.livestock_arrived)
 assert(farm_services.herd_bindings.proof().exact_source_identities==206 and farm_services.herd_bindings.proof().source_bodies_reused.size()==8)
 var n:=0
 for v in m.visual_nodes.values():
  for b in v.node.find_children("*","PhysicsBody3D",true,false):assert(b.collision_layer==0);n+=1
 if "--lazy-animals" in OS.get_cmdline_user_args():
  assert(m.far_pose_count==0 and m.far_batches.is_empty() and m.near_scene_cache.is_empty() and m.visual_nodes.is_empty())
  assert(not m.visuals_ready and not m.rendered)
 if "--skip-greenhouse-proxy" in OS.get_cmdline_user_args():
  var gg:=geometry as EstateGeometryA52
  assert(gg.greenhouse_replacement.validated_never_instantiated==8624 and gg.greenhouse_replacement.retained_triangles==68 and gg.greenhouse_bays.size()==4)
  assert(gg.roots["greenhouse"].find_children("*","MultiMeshInstance3D",true,false).is_empty())
  var stats:Array=[]
  for i in range(gg.greenhouse_bays.size()):
   var bay:GreenhouseA33Builder=gg.greenhouse_bays[i]
   assert(bay.global_position.is_equal_approx(gg.v(75.+10.*i,87.5,.04)) and is_instance_valid(bay.door_front) and is_instance_valid(bay.door_back) and is_instance_valid(bay.valve) and is_instance_valid(bay.harvest))
   var colliders:int=bay.find_children("*","CollisionShape3D",true,false).size();assert(colliders>0)
   if DisplayServer.get_name()!="headless":assert(bay.plant_instances==243 and bay.plant_batches==45)
   stats.append({"bay":i+1,"colliders":colliders,"plants":bay.plant_instances,"plant_batches":bay.plant_batches,"real_doors":2,"real_valve":true,"real_harvest":true})
  print("A111_ACTUAL_GREENHOUSE_PROXY_SKIP_FULL_PASS ",JSON.stringify({"never_instantiated":8624,"retained_shell_triangles":68,"bays":stats,"proxy_load_ms":gg.greenhouse_replacement.proxy_load_ms,"proxy_filter_ms":gg.greenhouse_replacement.proxy_filter_ms}))
 print("A111_ACTUAL_YEAR1_STREAM_PASS",JSON.stringify({"elapsed_ms":Time.get_ticks_msec()-start_ms,"lazy":"--lazy-animals" in OS.get_cmdline_user_args(),"roster":m.agents.size(),"far_pose_count":m.far_pose_count,"near_cached_scenes":m.near_scene_cache.size(),"near_collision_bodies":n,"actual_s7_gate_rejected":true,"same_goods":r.livestock.goods==r.director.goods,"same_clock":r.livestock.clock==simulation_climate.clock,"stages":stage_marks}))
 get_tree().quit()


