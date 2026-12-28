extends "res://estate_crop_simulation_a100.gd"
## Combined functional candidate: R2 plan, exact source motion, one economy,
## one historical clock, real crop/logistics/kitchen/needs. R2 art gate FAIL,
## livestock arrival and physical utility are still separate; NO RELEASE.
const WorldR2=preload("res://estate_geometry_a100_interior_candidate.gd")
const LightR2=preload("res://estate_lighting_a100_interior_candidate.gd")
const AvatarBlink=preload("res://estate_player_a94_stable_blink.gd")
const KitchenR2=preload("res://kitchen_stations_a100r2_ui.gd")
const StationsR2=preload("res://needs_stations_a101_water.gd")
const Needs=preload("res://player_needs_state.gd")
const Meal=preload("res://sim_prepared_meal_bridge_s4.gd")
const LifeHUD=preload("res://sim_life_status_hud_s5.gd")
var needs_model:Needs
var meal_bridge:Meal
var needs_ui:StationsR2
var needs_utility:Dictionary={}
var life_hud:LifeHUD
var needs_ready:bool=false
var last_needs_ms:int=-1
var proof_lights:Dictionary={}
func create_geometry()->EstateGeometry:return WorldR2.new()
func create_player()->EstatePlayer:return AvatarBlink.new()
func create_kitchen_ui()->KitchenUI:return KitchenR2.new()
func create_needs_ui101()->StationsR2:return StationsR2.new()
func create_light_adapter101()->LightR2:return LightR2.new()
func house_layout_valid61()->bool:return home.house.doors.size()==12 and home.house.window_count==17 and home.house.privacy_glazing_count==1
func apply_palette_and_lighting()->void:
 super.apply_palette_and_lighting()
 var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead
 proof_lights=create_light_adapter101().apply(lights_a55,h)
func sim_qa101()->bool:return "--a101-combined-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a101-combined-qa-save.json" if sim_qa101() else "user://elyfarm-a101-combined-save.json"
func settings_path()->String:return "user://elyfarm-a101-combined-qa-settings.json" if sim_qa101() else "user://elyfarm-a101-combined-settings.json"
func control_path()->String:return "user://elyfarm-a101-combined-qa-controls.json" if sim_qa101() else "user://elyfarm-a101-combined-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 needs_model=Needs.new();meal_bridge=Meal.new();needs_ui=create_needs_ui101()
 needs_utility=needs_ui.utility_schema(0)
 if not loaded.is_empty():
  var s:Dictionary=loaded.get("player_needs_shared",{})
  if int(s.get("version",0))!=1 or not s.get("utility") is Dictionary:
   simulation_fault="missing saved shared needs";push_error(simulation_fault);return
  needs_utility=s.utility.duplicate(true)
  if not needs_model.restore(s.get("player_needs",{}),needs_utility,simulation_climate.absolute_minute):
   simulation_fault="saved needs rejected";push_error(simulation_fault);return
  if not meal_bridge.setup(shared_runtime.director.goods,simulation_climate.clock,needs_model,needs_utility,"meal-reserve") or not meal_bridge.restore(s.get("meal",{})):
   simulation_fault="saved prepared meal rejected";push_error(simulation_fault);return
 else:
  if not needs_model.reset_at(simulation_climate.absolute_minute) or not meal_bridge.setup(shared_runtime.director.goods,simulation_climate.clock,needs_model,needs_utility,"meal-reserve"):
   simulation_fault="shared player needs init rejected";push_error(simulation_fault);return
 home.house.add_child(needs_ui);needs_ui.name="ActualR2CanonicalNeeds"
 var r:Dictionary=needs_ui.install(home.house,player,meal_bridge)
 if not r.get("original_collision_unchanged",false) or int(r.get("added_thin_ray_targets",0))!=3:
  simulation_fault="R2 needs anchor/collision rejected";push_error(simulation_fault);return
 needs_ui.sleep_skip_requested.connect(advance_shared_sleep101)
 needs_ui.modal_opened.connect(func():shortcuts89.release_actions();shortcuts89.set_process_input(false))
 needs_ui.modal_closed.connect(func():shortcuts89.release_actions();shortcuts89.set_process_input(true))
 var prior:Callable=calendar_hud.eyes
 calendar_hud.eyes=func():return not needs_ui.active_station.is_empty() or (prior.is_valid() and bool(prior.call()))
 life_hud=LifeHUD.new();life_hud.name="ActualNeedsHUD";add_child(life_hud)
 if not life_hud.install_estate(self,needs_model,Callable(self,"other_actual_modal101")):
  simulation_fault="life HUD install failed";push_error(simulation_fault);return
 last_needs_ms=simulation_climate.clock.game_ms;needs_ready=true
 if not meal_bridge.meal.is_empty() or not needs_model.action.is_empty():call_deferred("restore_active_station101")
 print("A101_COMBINED_FUNCTIONAL_READY ",{"same_goods":meal_bridge.goods==shared_runtime.director.goods,"same_clock":meal_bridge.clock==simulation_climate.clock,"actual_r2":true,"fixture_water_ml":0})
func other_actual_modal101()->bool:
 return (is_instance_valid(farm_shop) and farm_shop.modal.visible) or (is_instance_valid(kitchen_ui) and kitchen_ui.modal_active()) or (is_instance_valid(needs_ui) and not needs_ui.active_station.is_empty())
func can_use_shop99()->bool:return super.can_use_shop99() and (not is_instance_valid(needs_ui) or needs_ui.active_station.is_empty())
func restore_active_station101()->void:
 await get_tree().physics_frame;await get_tree().physics_frame
 var id:String=meal_bridge.meal.get("station_id",needs_model.action.get("station_id",""))
 if not id.is_empty() and needs_ui.actual_reach(id):needs_ui.offer_station(id)
 elif not id.is_empty():needs_ui.cancel_action()
func actual_activity101()->String:
 if not player.is_on_floor():return "walk"
 var speed:float=Vector2(player.velocity.x,player.velocity.z).length()
 return "run" if speed>3.1 else ("walk" if speed>.2 else "idle")
func feed_needs_receipt101(r:Dictionary)->bool:
 if int(r.get("to_ms",-1))==last_needs_ms:return true
 if int(r.get("from_ms",-1))!=last_needs_ms or int(r.get("to_ms",-1))!=simulation_climate.clock.game_ms:return false
 var done:Dictionary=needs_ui.consume_receipt(r,actual_activity101(),simulation_climate.clock.paused and int(r.elapsed_game_ms)==0)
 if not done.ok:return false
 last_needs_ms=int(r.to_ms);return true
func _process(dt:float)->void:
 super._process(dt)
 if not needs_ready or not simulation_fault.is_empty():return
 if not feed_needs_receipt101(simulation_climate.last_receipt):
  simulation_fault="needs receipt rejected";push_error(simulation_fault);return
 if not needs_ui.active_station.is_empty() and is_instance_valid(immersive_r2):immersive_r2.root.hide()
func advance_shared_sleep101(seconds:float)->void:
 if not needs_ready or needs_model.action.is_empty() or needs_model.action.kind!="sleep" or not needs_ui.actual_reach("main_bed") or pause_ui.visible or simulation_climate.clock.paused:return
 var remaining:float=(float(needs_model.action.end)-float(needs_model.minute))*60.
 if absf(seconds-remaining)>.01:return
 explicit_crop_sleep=true;simulation_climate.advance_minutes(seconds/60.)
 var r:Dictionary=simulation_climate.last_receipt
 var growth:Dictionary=shared_runtime.consume_receipt(r)
 if not growth.ok:
  simulation_fault=str(growth.get("reason","sleep world receipt refused"));push_error(simulation_fault);explicit_crop_sleep=false;return
 var cooked:Array[Dictionary]=[];cooked.assign(growth.get("kitchen_receipts",[]));kitchen_ui.apply_job_receipts(cooked)
 farm_bindings.consume_receipt(r,true);moisture.advance(float(r.elapsed_game_ms)/60000.,float(simulation_climate.sample().rain))
 if not feed_needs_receipt101(r):simulation_fault="sleep needs receipt refused";push_error(simulation_fault)
 explicit_crop_sleep=false;climate_director.apply_sample();apply_a55_sample(simulation_climate.sample())
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if needs_ready:d["player_needs_shared"]={"version":1,"utility":needs_utility.duplicate(true),"player_needs":needs_model.snapshot(),"meal":meal_bridge.state()}
 return d
func write_a30_save()->bool:
 if not needs_ready or last_needs_ms!=simulation_climate.clock.game_ms or not meal_bridge.is_synced():return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_r2_a101.tscn")
