extends "res://estate_simulation_director_a99.gd"
## Farm integration candidate. Real crop cell, field crate and warehouse
## source ports. Old A42 sample livestock economy is frozen and inaccessible
## until canonical S5 bridge has a valid feed/water lifecycle. NOT released.
const CropBindings=preload("res://crop_logistics_bindings_a99.gd")
const ShopR2=preload("res://sim_goods_shop_hud_s4r2.gd")
var farm_bindings:CropBindings
var field_spade:EstatePickup
var explicit_crop_sleep:bool=false
func sim_qa100()->bool:return "--a100-farm-qa" in OS.get_cmdline_user_args()
func a33_path()->String:return "user://elyfarm-a100-farm-qa-save.json" if sim_qa100() else "user://elyfarm-a100-farm-save.json"
func settings_path()->String:return "user://elyfarm-a100-farm-qa-settings.json" if sim_qa100() else "user://elyfarm-a100-farm-settings.json"
func control_path()->String:return "user://elyfarm-a100-farm-qa-controls.json" if sim_qa100() else "user://elyfarm-a100-farm-controls.json"
func legacy_livestock_tick_enabled()->bool:return false
func create_farm_shop()->SimShop:return ShopR2.new()
func configure_candidate_player()->void:
 super.configure_candidate_player()
 # Unique physical source spade exists before inventory/save validation.
 # Not duplicated as a commodity purchase or artificial equipped item.
 field_spade=EstatePickup.new();field_spade.setup(candidate_inventory,"field-spade","rusted_spade_01",geometry.v(165.,120.4,.08))
 add_child(field_spade);candidate_tools["field-spade"]=field_spade
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 farm_bindings=CropBindings.new();farm_bindings.name="RealFarmPortsA100";add_child(farm_bindings)
 if not farm_bindings.install(geometry,shared_runtime,player):
  simulation_fault="Canonical crop/source port binding failed";push_error(simulation_fault);return
 # Keep animal structures/physical collision and source visual motion;
 # retire only legacy fake feed/water transaction targeting at this stage.
 var old_ports:Array=feed_stations.values();old_ports.append(water_station)
 for port in old_ports:
  if not is_instance_valid(port):continue
  for body in port.find_children("*","StaticBody3D",true,false):
   if body.is_in_group("estate_interactable"):body.remove_from_group("estate_interactable")
  for label in port.find_children("*","Label3D",true,false):
   label.text="LIVESTOCK / S5 PENDING"
 var work:Dictionary=loaded.get("crop_work_s4",{})
 if not loaded.is_empty() and int(work.get("version",0))!=1:
  simulation_fault="Canonical crop work state missing";push_error(simulation_fault);return
 if not work.is_empty():
  var seconds:float=float(work.get("worked_seconds",-1.))
  if not is_finite(seconds) or seconds<0. or seconds>240.0001:
   simulation_fault="Invalid saved crop work";push_error(simulation_fault);return
  farm_bindings.cell.worked_seconds=seconds
  # Real work pauses on unload, no offline gain; resume with actual E.
  farm_bindings.cell.work_active=false
 farm_bindings.cell.last_work_receipt_ms=simulation_climate.clock.game_ms
 print("A100_CANONICAL_CROP_READY ",farm_bindings.proof())
func _process(dt:float)->void:
 super._process(dt)
 if not is_instance_valid(farm_bindings) or not is_instance_valid(shared_runtime) or not shared_runtime.ready or not simulation_fault.is_empty():return
 # Crop growth always follows clock; manual harvest requires actual active
 # control/reach/equipment, never passive time in another modal or sleep.
 farm_bindings.consume_receipt(simulation_climate.last_receipt,explicit_crop_sleep or not player.control_enabled)
 if bank_hud.visible:
  var g=shared_runtime.director.goods
  bank_hud.text="Stock | Seed %.2f kg | Dispatch %.2f kg | Feed %.2f kg"%[float(g.stock("seedbank","maize_grain_seed"))/1000.,float(g.stock("farm","maize_grain"))/1000.,float(g.stock("feedbank","maize_stover"))/1000.]
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if is_instance_valid(farm_bindings):d["crop_work_s4"]={"version":1,"worked_seconds":clampf(farm_bindings.cell.worked_seconds,0.,240.)}
 return d
func write_a30_save()->bool:
 if not is_instance_valid(farm_bindings) or not simulation_fault.is_empty():return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_crop_simulation_a100.tscn")
