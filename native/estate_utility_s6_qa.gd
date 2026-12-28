extends "res://estate_utility_s6_candidate.gd"
var route:Array=[]
func a33_path()->String:return "user://elyfarm-s6-utility-world-qa.json"
func _ready()->void:
 GameState.resume_requested=false
 await super._ready()
 if not simulation_fault.is_empty():push_error(simulation_fault);get_tree().quit(1);return
 call_deferred("review")
func tap_at(target:EstateInteractable,approach:Vector3,height:float)->void:
 player.global_position=approach;player.velocity=Vector3.ZERO
 await wait_ticks(5)
 await aim_a30(target.global_position+Vector3.UP*height)
 assert(player.hit_interactable()==target,"actual ray failed "+str(target.name)+" actual "+str(player.hit_interactable()))
 await tap_a30("interact")
 route.append({"target":str(target.name),"position":str(player.global_position),"message":target.last_message})
func review()->void:
 var runtime:RuntimeS6=shared_runtime as RuntimeS6
 var u=runtime.utility;var g=runtime.director.goods
 assert(not runtime.livestock_arrived and not runtime.arrival_readiness().ready and u.goods==g)
 var pa:=geometry.v(242.6,139.2,.12)
 var initial:Dictionary=u.state()
 await tap_at(treatment,pa,.75)
 assert(not treatment.last_result.ok and u.treated_ml==0 and g.stock("livestock-water-utility","water-potable")==0)
 assert(not treatment.toggle(treatment.global_position+Vector3(10,0,0)))
 simulation_climate.advance_minutes(1440.*3.)
 assert(runtime.consume_receipt(simulation_climate.last_receipt).ok and u.raw_ml>8000 and u.battery_wh>0)
 var pre_raw:int=u.raw_ml;var pre_used:int=u.energy_used_wh
 await tap_at(treatment,pa,.75)
 assert(treatment.last_result.ok and u.treated_ml==8000 and g.stock("livestock-water-utility","water-potable")==8000)
 assert(u.raw_ml<=pre_raw and u.energy_used_wh-pre_used==16 and u.mass_balanced())
 await tap_at(home.tool_bucket,home_target(1.72,11.05),home.tool_bucket.bounds.size.y*.53)
 await tap_a30("equip_toggle");assert(player.inventory.equipped=="wooden-bucket")
 await tap_at(herd_bindings.ports.water,geometry.v(173.5,188.,.12),.59)
 assert(g.stock("house-carried","water-potable")==8000 and g.stock("livestock-water-utility","water-potable")==0)
 await tap_at(herd_bindings.ports.cow,geometry.v(173.5,185.5,.12),.70)
 assert(g.stock("house-carried","water-potable")==0 and g.stock("livestock-trough-cow","water-potable")==8000 and not runtime.livestock_arrived)
 var saved:Dictionary=runtime.state();assert(int(saved.version)==3 and saved.utility_s6.treated_ml==8000)
 var checked:=RuntimeS6.new();assert(checked.initialize(simulation_climate,JSON.parse_string(JSON.stringify(saved))) and checked.utility.mass_balanced() and checked.utility.treated_ml==8000 and checked.director.goods.stock("livestock-trough-cow","water-potable")==8000)
 assert(water_station.tank_ml==500000 and not runtime.request_arrival("premature",true,true).ok)
 print("S6_ACTUAL_PHYSICAL_UTILITY_PASS ",JSON.stringify({"actual_full_world":true,"physical_station_source_zone":geometry.plan.zones.tank,"physical_station_center":[244.25,139.2,.25],"actual_input_events":route.size(),"route":route,"prepared_roster_inactive":true,"raw_rain_not_potable":true,"treated_ml":u.treated_ml,"energy_used_wh":u.energy_used_wh,"legacy_stock_unchanged":true,"same_ledger":true,"restore":true,"mass_balance":u.mass_balanced(),"actual_water_to_cow_ml":8000,"calibration_only":true}))
 get_tree().quit()
