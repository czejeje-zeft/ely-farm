extends "res://estate_livestock_s5_candidate.gd"
const Schema=preload("res://sim_livestock_schema_s5.gd")
const Utility=preload("res://sim_utility_s6.gd")
const P:Dictionary={"pv_area_m2":472.8,"pv_efficiency":.20,"system_derate":.78,"inverter_w":60000.,"battery_capacity_wh":200000,"roof_catchment_m2":207.,"rain_capture_efficiency":.80,"raw_tank_capacity_ml":20000000,"treatment_wh_per_ml":.002,"abstract_treatment_enabled":true}
var route:Array=[]
func a33_path()->String:return "user://elyfarm-s5-world-qa.json"
func _ready()->void:
 GameState.resume_requested=false
 await super._ready()
 if not simulation_fault.is_empty():push_error(simulation_fault);get_tree().quit(1);return
 call_deferred("review")
func tap_at(target:EstateInteractable,approach:Vector3,height:float=.0)->void:
 player.global_position=approach;player.velocity=Vector3.ZERO
 await wait_ticks(5)
 await aim_a30(target.global_position+Vector3.UP*height)
 assert(player.hit_interactable()==target,"actual estate ray failed "+str(target.name)+" actual "+str(player.hit_interactable()))
 await tap_a30("interact")
 route.append({"target":str(target.name),"position":str(player.global_position),"message":target.last_message})
func review()->void:
 var g=livestock_runtime.director.goods;var sim=livestock_runtime.livestock;var p=herd_bindings.ports
 assert(herd_bindings.proof().exact_source_identities==206 and herd_bindings.proof().source_bodies_reused.size()==8)
 assert(not livestock_runtime.livestock_arrived and not living.visible and not living.active and not livestock_runtime.request_arrival("early",true,true).ok)
 var before:Dictionary=grain.ledger.state()
 var p_cow:=geometry.v(173.5,185.5,.12);var p_water:=geometry.v(173.5,188.,.12)
 var cow:EstateInteractable=p.cow;var water:EstateInteractable=p.water;var ration:EstateInteractable=p.ration
 await tap_at(cow,p_cow,.70);assert(not cow.last_result.ok)
 await tap_at(water,p_water,.59);assert(not water.last_result.ok)
 await tap_at(home.tool_bucket,home_target(1.72,11.05),home.tool_bucket.bounds.size.y*.53)
 assert(player.inventory.items["wooden-bucket"].location=="inventory")
 await tap_a30("equip_toggle");assert(player.inventory.equipped=="wooden-bucket")
 await tap_at(water,p_water,.59);assert(not water.last_result.ok and g.stock("house-carried","water-potable")==0)
 # Actual S6 historical utility, trusted abstract treatment event only; no
 # physical treatment machine or full energy/storage design is claimed.
 var util=Utility.new();assert(util.setup(simulation_climate,g,P))
 simulation_climate.advance_minutes(1440.*3.)
 assert(livestock_runtime.consume_receipt(simulation_climate.last_receipt).ok)
 assert(util.process_receipt(simulation_climate.last_receipt).ok)
 assert(util.treat_water("qa-treated",8000,Schema.WATER_ZONE).ok and util.mass_balanced())
 await tap_at(water,p_water,.59);assert(g.stock("house-carried","water-potable")==8000)
 await tap_at(cow,p_cow,.70);assert(g.stock(Schema.trough("cow"),"water-potable")==8000 and g.stock("house-carried","water-potable")==0)
 assert(g.produce_bundle("qa-ration-cow","feedbank",[{"item_id":"ration-dairy","qty_base":8000,"dry_g":3600,"tradable":false}],simulation_climate.clock.local_unix(),"QA qualified ration").ok)
 await tap_at(cow,p_cow,.70);assert(not cow.last_result.ok)
 await tap_at(ration,forage.to_global(Vector3(.85,.04,10.15)),0.)
 var carried:int=g.stock("house-carried","ration-dairy");assert(carried>0)
 await tap_at(cow,p_cow,.70);assert(g.stock(Schema.trough("cow"),"ration-dairy")==carried)
 # QA-only active roster fixture after proving genuine Year1 gate. This
 # bypasses one-year reserve only for exercising production and collection.
 assert(not livestock_runtime.arrival_readiness().ready)
 # First partial calendar day cannot make eggs; align QA activation at
 # next local midnight while Year1 still inactive, then test two FULL days.
 var next_midnight:int=(floori(float(simulation_climate.clock.local_unix())/86400.)+1)*86400
 simulation_climate.advance_minutes(float(next_midnight-simulation_climate.clock.local_unix())/60.)
 assert(livestock_runtime.consume_receipt(simulation_climate.last_receipt).ok)
 livestock_runtime.livestock_arrived=true;livestock_runtime.arrival_event={"event_id":"QA-only-active-roster","game_ms":simulation_climate.clock.game_ms,"fixture":true}
 sync_herd_presence()
 for i in range(1,7):assert(sim.configure_lifecycle("cow-%03d"%i,"female",1200,true,30))
 for i in range(1,101):assert(sim.configure_lifecycle("hen-%03d"%i,"female",400,true))
 var total_water:int=0
 for species in Schema.PROFILES:
  var prof:Dictionary=Schema.PROFILES[species];var dry:int=int(prof.count)*int(prof.dm_day_g)*2+10
  var wet:int=ceili(float(dry)/(.45 if species=="cow" else .88))
  assert(g.produce_bundle("qa-ration:"+species,"feedbank",[{"item_id":prof.ration,"qty_base":wet,"dry_g":dry,"tradable":false}],simulation_climate.clock.local_unix(),"QA complete diet fixture").ok)
  assert(sim.deliver_feed("qa-fill:"+species,species,wet).ok)
  total_water+=roundi(float(prof.count)*float(prof.water_day_ml)*3.)
 assert(g.produce("qa-full-water",Schema.WATER_ZONE,Schema.WATER_ITEM,total_water,simulation_climate.clock.local_unix(),"QA potable fixture").ok)
 for species in Schema.PROFILES:
  var prof:Dictionary=Schema.PROFILES[species]
  assert(sim.deliver_water("qa-water:"+species,species,roundi(float(prof.count)*float(prof.water_day_ml)*3.)).ok)
 simulation_climate.advance_minutes(2880.);assert(livestock_runtime.consume_receipt(simulation_climate.last_receipt).ok)
 assert(sim.animals["cow-001"].milk_pending_ml>0 and sim.animals["hen-001"].egg_pending==1)
 # Actual identity + source inspector for headless only. Native uses actual
 # living near LOD; no duplicate animal or phantom production.
 var agent:Dictionary={}
 for a in living.agents:
  if a.id=="cow-001":agent=a;break
 assert(not agent.is_empty())
 if DisplayServer.get_name()=="headless":
  living.active=false
  var near_node:=Node3D.new();near_node.name="HeadlessActualCowInspectorFixture";living.add_child(near_node)
  near_node.position=Vector3(agent.position.x,0.,agent.position.y)
  var inspect_node:=AnimalA21Inspect.new();inspect_node.setup(living.herd,"cow-001",AnimalA21Manager.RADIUS.cow,AnimalA21Manager.BODY_H.cow);near_node.add_child(inspect_node)
  living.visual_nodes["cow-001"]={"node":near_node};herd_bindings.bind_near_cow_collectors()
 else:
  player.global_position=living.to_global(Vector3(agent.position.x,0.,agent.position.y))+Vector3(0.,.12,2.0)
  await wait_ticks(60)
 var milk:EstateInteractable=herd_bindings.milk_ports.get("cow-001");assert(is_instance_valid(milk))
 var pending:int=sim.animals["cow-001"].milk_pending_ml
 await tap_at(milk,milk.global_position+Vector3(0,.12,2.),.70)
 assert(milk.last_result.ok and g.stock("house-carried","milk-raw")==8000 and sim.animals["cow-001"].milk_pending_ml==pending-8000)
 var holding=p.holding
 await tap_at(holding,geometry.v(175.6,188.6,.12),holding.crate_bounds.size.y*.5)
 assert(g.stock(Schema.OUTPUT_ZONE,"milk-raw")==8000 and g.stock("house-carried","milk-raw")==0)
 await tap_at(p.nest,geometry.v(271.88,139.2,.16),0.)
 assert(g.stock("house-carried","egg")==12)
 await tap_at(holding,geometry.v(175.6,188.6,.12),holding.crate_bounds.size.y*.5)
 assert(g.stock(Schema.OUTPUT_ZONE,"egg")==12 and g.stock("house-carried","egg")==0)
 assert(grain.ledger.state()==before and water_station.tank_ml==500000 and living.agents.size()==206)
 # Remove QA inspector before normal legacy motion/save paths.
 if DisplayServer.get_name()=="headless":
  var tmp:Node3D=living.visual_nodes["cow-001"].node;living.visual_nodes.erase("cow-001");tmp.queue_free()
 print("S5_ACTUAL_ESTATE_LIVESTOCK_PASS ",JSON.stringify({"actual_full_world":true,"source_ids":206,"actual_input_count":route.size(),"route":route,"reused_source_bodies":herd_bindings.proof().source_bodies_reused.size(),"year1_blocked":true,"active_roster_QA_fixture":true,"actual_S6_treated_ml":util.treated_ml,"actual_carried_feed_g":carried,"raw_milk_ml":8000,"eggs":12,"legacy_stock_untouched":true,"physical_treatment_machine":false,"continuous_cross_estate_walk":false}))
 get_tree().quit()
