extends "res://estate_simulation_a98.gd"
## Isolated A99 candidate (not the release entry point). All interactive
## services attach to shared_runtime.director.goods and the A98 clock.
const SimRuntime=preload("res://sim_estate_runtime_s4.gd")
const SimShop=preload("res://sim_goods_shop_hud_s4.gd")
var farm_shop:SimShop
const KitchenUI=preload("res://kitchen_stations_s4.gd")
var kitchen_ui:KitchenUI
var shared_runtime:SimRuntime
var simulation_fault:String=""
func sim_qa99()->bool:return "--a99-simulation-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a99-qa-save.json" if sim_qa99() else "user://elyfarm-a99-save.json"
func settings_path()->String:return "user://elyfarm-a99-qa-settings.json" if sim_qa99() else "user://elyfarm-a99-settings.json"
func control_path()->String:return "user://elyfarm-a99-qa-controls.json" if sim_qa99() else "user://elyfarm-a99-controls.json"
func create_sim_runtime()->SimRuntime:return SimRuntime.new()
func create_farm_shop()->SimShop:return SimShop.new()
func create_kitchen_ui()->KitchenUI:return KitchenUI.new()
func _ready()->void:
 await super._ready()
 shared_runtime=create_sim_runtime()
 if not loaded.is_empty() and not loaded.has("farm_runtime_s4"):
  simulation_fault="Saved A99 world is missing canonical farm state";push_error(simulation_fault);return
 if not shared_runtime.initialize(simulation_climate,loaded.get("farm_runtime_s4",{})):
  simulation_fault="Canonical farm state rejected";push_error(simulation_fault);return
 farm_shop=create_farm_shop();farm_shop.name="CanonicalFarmShopS4";add_child(farm_shop)
 var zones:Array[String]=["kitchen-dry","kitchen-fridge","seedbank","tool-store","feedbank","farm","kitchen-output","bakery-output","house-carried","field-maize-159-118","kitchen-prep","bakery-rack","bakery-prep"]
 var categories:Dictionary={"kitchen-dry":["Kitchen"],"kitchen-fridge":["Kitchen"],"seedbank":["Propagation"],"tool-store":["Tools"],"feedbank":["Farm produce","Feed & residue"]}
 var dispatch:Array[String]=["farm","kitchen-output","bakery-output"]
 var delivery:Array[String]=["kitchen-dry","kitchen-fridge","seedbank","tool-store","feedbank"]
 if not farm_shop.install_estate(self,shared_runtime.director.goods,"shop",zones,Callable(self,"can_use_shop99"),categories,false,dispatch,delivery):
  simulation_fault="Shop modal installation failed";push_error(simulation_fault);return
 kitchen_ui=create_kitchen_ui();kitchen_ui.name="SharedKitchenStationsS4";home.house.add_child(kitchen_ui)
 var kitchen_proof:Dictionary=kitchen_ui.install(home.house,player,shared_runtime.kitchen,false)
 if not kitchen_proof.get("original_collision_shapes_and_transforms_unchanged",false) or int(kitchen_proof.get("station_count",0))!=11:
  simulation_fault="Kitchen source placement/collision rejected";push_error(simulation_fault);return
 kitchen_ui.modal_opened.connect(func(_id):shortcuts89.release_actions();shortcuts89.set_process_input(false))
 kitchen_ui.modal_closed.connect(func():shortcuts89.release_actions();shortcuts89.set_process_input(true))
 var prior_eyes:Callable=calendar_hud.eyes
 calendar_hud.eyes=func():return kitchen_ui.modal_active() or (prior_eyes.is_valid() and bool(prior_eyes.call()))
 print("A99_CANONICAL_RUNTIME_READY ",shared_runtime.director.goods.catalog.size()," items; simulation and kitchen share A98 clock")
func can_use_shop99()->bool:
 return simulation_fault.is_empty() and not active_car() and not active_bike() and not tractor.has_driver() and (not is_instance_valid(kitchen_ui) or not kitchen_ui.modal_active())
func _process(dt:float)->void:
 super._process(dt)
 if not is_instance_valid(shared_runtime) or not shared_runtime.ready or not simulation_fault.is_empty():return
 var receipt:Dictionary=simulation_climate.last_receipt
 var applied:Dictionary=shared_runtime.consume_receipt(receipt)
 if not applied.ok:
  simulation_fault=str(applied.get("reason","simulation receipt rejected"));push_error(simulation_fault);return
 if is_instance_valid(kitchen_ui):
  var completed:Array[Dictionary]=[];completed.assign(applied.get("kitchen_receipts",[]));kitchen_ui.apply_job_receipts(completed)
  if kitchen_ui.modal_active() and is_instance_valid(immersive_r2):immersive_r2.root.hide()
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if is_instance_valid(shared_runtime) and shared_runtime.ready:d["farm_runtime_s4"]=shared_runtime.state()
 return d
func write_a30_save()->bool:
 if not is_instance_valid(shared_runtime) or not shared_runtime.ready or not simulation_fault.is_empty() or shared_runtime.state().is_empty():return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_simulation_director_a99.tscn")
