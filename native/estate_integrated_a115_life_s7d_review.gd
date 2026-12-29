extends "res://estate_integrated_a115_r5_seating_overlay.gd"
## Combined review only: A115 R61 house, cache, R5 chair recovery, source bed and shower, S7D canonical ports.
const AndroidBackS10=preload("res://android_back_router_s10.gd")
var android_back_s10:AndroidBackS10
const LifeNeeds=preload("res://needs_stations_a115_shower_occupancy.gd")
const TreeLightA122=preload("res://tree_light_a122_candidate.gd")
const Director121=preload("res://climate_director_a121r2_photo_candidate.gd")
const LawnPbrA125R2=preload("res://lawn_pbr_a125r2_binding.gd")
var lawn_pbr_a125r2:LawnPbrA125R2
var lawn_pbr_proof_a125r2:Dictionary={}
func use_lawn_pbr_a125r2()->bool:return true
func use_prebuilt_road_a128()->bool:return true
# Current native estate only; older QA and default headless retain their original path.
func defer_legacy_canopy_near()->bool:return DisplayServer.get_name()!="headless"
const EstateGrassMaskA124=preload("res://estate_grass_mask_only_a124.gd")
func use_mask_only_a124()->bool:return true
func create_grass()->EstateGrass:
 if use_mask_only_a124():return EstateGrassMaskA124.new()
 return super.create_grass()
var tree_light_a122:Node
var tree_light_proof_a122:Dictionary={}
func use_tree_light_a122()->bool:return true
func create_climate_director()->ClimateDirector:
 if DisplayServer.get_name()=="headless":return super.create_climate_director()
 var d:=Director121.new();d.home=home;return d
func create_needs_ui101()->StationsR2:return LifeNeeds.new()
func a33_path()->String:return "user://elyfarm-a115-life-s7d-review-save.json"
func settings_path()->String:return "user://elyfarm-a115-life-s7d-review-settings.json"
func control_path()->String:return "user://elyfarm-a115-life-s7d-review-controls.json"
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a115_life_s7d_review.tscn")
func _ready()->void:
 android_back_s10=AndroidBackS10.new();android_back_s10.name="AndroidBackRouterS10";add_child(android_back_s10)
 if not android_back_s10.install(self):android_back_s10.queue_free();push_error("Android Back router duplicate or invalid");return
 await super._ready()
 if simulation_fault.is_empty():
  assert(not is_instance_valid(finish57) and lights_a55.fixture_count==45)
  print("A55_EXACT_FACADE_SOURCE_GATE ",JSON.stringify(home.house.facade_a55_proof()))
  if not use_tree_light_a122():
   tree_light_proof_a122={"qa_manual_binding":true,"applied":false}
  elif DisplayServer.get_name()=="headless":
   tree_light_proof_a122={"headless_visual_skip":true,"applied":false,"actual_material_slots":0}
  else:
   tree_light_a122=TreeLightA122.new();tree_light_a122.name="FarTreePhysicalLightA122";add_child(tree_light_a122)
   tree_light_proof_a122=tree_light_a122.install(self)
   tree_light_proof_a122["applied"]=true
   assert(tree_light_proof_a122.actual_material_slots==44,"A122 exact runtime material source count")
  print("A122_TREE_LIGHT_RUNTIME_GATE ",JSON.stringify(tree_light_proof_a122))
  if DisplayServer.get_name()!="headless" and use_tree_light_a122():assert(climate_director.get("celestial_binding110").get("photo_enabled"),"A121R2 actual sky binding not enabled")
  if use_mask_only_a124():
   assert(grass.get_script()==EstateGrassMaskA124 and grass.obsolete_visual_receipt().legacy_multimeshes==0 and grass.obsolete_visual_receipt().legacy_materials==0)
   print("A124_MASK_ONLY_RUNTIME_GATE ",JSON.stringify(grass.obsolete_visual_receipt()))
  if DisplayServer.get_name()=="headless" or not use_lawn_pbr_a125r2():
   lawn_pbr_proof_a125r2={"applied":false,"headless_visual_skip":DisplayServer.get_name()=="headless"}
  else:
   lawn_pbr_a125r2=LawnPbrA125R2.new()
   lawn_pbr_proof_a125r2=lawn_pbr_a125r2.setup(self)
   if lawn_pbr_proof_a125r2.ok:
    lawn_pbr_a125r2.set_enabled(true)
    lawn_pbr_proof_a125r2["applied"]=true
   else:
    lawn_pbr_proof_a125r2["applied"]=false
    print("A125R2_LAWN_FALLBACK ",lawn_pbr_proof_a125r2.get("reason","unknown"))
  print("A125R2_LAWN_RUNTIME_GATE ",JSON.stringify(lawn_pbr_proof_a125r2))
  if defer_legacy_canopy_near():
   var tree_receipt:Dictionary=trees86.proof()
   assert(geometry.foliage.lazy_legacy_near_enabled and geometry.foliage.near_tree==null and geometry.foliage.active.is_empty())
   assert(tree_receipt.all_exact_tree_sites==1130 and tree_receipt.retained_legacy_background_sites==1087 and trees86.source_count==43)
   print("A129_LEGACY_NEAR_ACTUAL_DEFAULT_RETIRED ",JSON.stringify({"legacy_near_pack":false,"legacy_near_actors":0,"all_sites":1130,"background_sites":1087,"canonical_sites":43}))
  if not android_back_s10.activate():push_error("Android Back activation rejected");return
func apply_a55_sample(s:Dictionary)->void:
 super.apply_a55_sample(s)
 if is_instance_valid(tree_light_a122):
  tree_light_a122.apply(s,geometry.sun,geometry.world_environment)
