extends RefCounted
## Shared exact A113 source gate, called by shipping successor and route QA.
static func validate(w:Node)->Dictionary:
 var gg:=w.geometry as EstateGeometryA52;var m:=gg.animals
 assert(w.simulation_fault.is_empty() and w.needs_ready and is_instance_valid(w.farm_services))
 assert(m==w.living and m.agents.size()==206 and not m.visible and not m.active and not w.shared_runtime.livestock_arrived and not w.shared_runtime.arrival_readiness().ready)
 assert(m.far_pose_count==0 and m.far_batches.is_empty() and m.near_scene_cache.is_empty() and m.visual_nodes.is_empty())
 assert(not m.get("visuals_ready") and not m.rendered)
 assert(w.farm_services.herd_bindings.proof().exact_source_identities==206 and w.farm_services.herd_bindings.proof().source_bodies_reused.size()==8)
 assert(gg.greenhouse_replacement.validated_never_instantiated==8624 and gg.greenhouse_replacement.retained_triangles==68 and gg.greenhouse_bays.size()==4)
 assert(gg.roots["greenhouse"].find_children("*","MultiMeshInstance3D",true,false).is_empty())
 var bays:Array=[]
 for i in range(gg.greenhouse_bays.size()):
  var bay:GreenhouseA33Builder=gg.greenhouse_bays[i]
  assert(bay.global_position.is_equal_approx(gg.v(75.+10.*i,87.5,.04)) and is_instance_valid(bay.door_front) and is_instance_valid(bay.door_back) and is_instance_valid(bay.valve) and is_instance_valid(bay.harvest))
  var n:int=bay.find_children("*","CollisionShape3D",true,false).size();assert(n==26)
  if DisplayServer.get_name()!="headless":assert(bay.plant_instances==243 and bay.plant_batches==45)
  bays.append({"bay":i+1,"colliders":n,"plants":bay.plant_instances,"plant_batches":bay.plant_batches})
 assert(w.home.house.doors.size()==12 and w.home.house.window_count==17 and w.lights_a55.fixture_count==45 and not w.use_a56_facade())
 assert(w.shared_runtime.livestock.goods==w.shared_runtime.director.goods and w.shared_runtime.livestock.clock==w.simulation_climate.clock)
 return {"logical_roster":206,"far_pose_allocations":0,"near_scene_allocations":0,"obsolete_greenhouse_instances":0,"validated_never_instantiated":8624,"retained_shell_triangles":68,"bays":bays,"same_s7_clock":true,"same_ledger":true,"year1_arrival_blocked":true,"lamps":45,"doors":12,"windows":17,"native":DisplayServer.get_name()!="headless"}
