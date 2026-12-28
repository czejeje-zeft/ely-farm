extends Node3D
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const Schema=preload("res://sim_livestock_schema_s5.gd")
const Herd=preload("res://sim_livestock_s5.gd")
const Bindings=preload("res://livestock_world_bindings_s5.gd")
var player:EstatePlayer
var binding
var climate
var g
var sim
var route:Array=[]
func point(x:float,z:float,h:float=.04)->Vector3:return Vector3(x-200.,h,z-125.)
func weather(receipt:Dictionary)->Dictionary:
 var out:Dictionary={}
 for h in range(floori(float(receipt.from_local_unix)/3600.)+1,floori(float(receipt.to_local_unix)/3600.)+1):
  out[h]={"temp_c":climate.history.sample(float(h)*3600.-1800.,climate.seed_value).temperature_c}
 return out
func tap_at(target:EstateInteractable,position:Vector3,height:float)->void:
 player.global_position=position;player.velocity=Vector3.ZERO
 await get_tree().physics_frame;await get_tree().physics_frame
 var d:Vector3=target.global_position+Vector3.UP*height-player.head.global_position
 player.set_orientation(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()))
 await get_tree().physics_frame;await get_tree().physics_frame
 assert(player.hit_interactable()==target,"actual ray missed "+str(target.name))
 player.queue_interact();await get_tree().physics_frame;await get_tree().physics_frame
 route.append({"target":str(target.name),"message":target.last_message})
func _ready()->void:
 climate=Climate.new();assert(climate.initialize({"version":1,"absolute_minute":0.,"seed":149217}))
 g=Ledger.new();assert(g.setup(Schema.extend_catalog(Catalog.catalog()),Schema.extend_zones(Catalog.zones()),Catalog.INITIAL_CASH));assert(Catalog.bootstrap_new_game(g,climate.clock.local_unix()))
 sim=Herd.new();assert(sim.setup(g,climate.clock))
 # Exact source classes and source coordinates; broad test floor fixture.
 # No loaded native pen collision/continuous cross-estate travel claim.
 var geo:=EstateGeometryA42.new();add_child(geo)
 geo.animals=AnimalA21Manager.new();geo.animals.position=point(245.,185.);geo.add_child(geo.animals);geo.animals.build(false)
 var old_stock:=ForageA20State.new();geo.supply=AnimalA42Supply.new();assert(geo.supply.bind(geo.animals.herd,old_stock))
 for s in [["cow",171.5,185.5],["dorper",182.8,190.],["hen",262.8,145.],["duck",282.8,200.],["goose",322.8,200.],["turkey",237.8,192.]]:
  var f:=AnimalA21Feeder.new();f.setup(geo.supply,s[0]);f.position=point(s[1],s[2]);geo.add_child(f);geo.feeders[s[0]]=f
 geo.water_station=AnimalA42Water.new();geo.water_station.herd=geo.animals.herd;geo.water_station.position=point(171.5,188.);geo.add_child(geo.water_station)
 var ration_source:=ForageA20Port.new();ration_source.setup(old_stock,"hay-bank","out");ration_source.position=point(193.35,150.9,1.26);geo.add_child(ration_source)
 var old_snapshot:Dictionary=old_stock.ledger.state()
 player=EstatePlayer.new();player.interaction_enabled=true;add_child(player);geo.animals.player_ref=player
 for action in ["equip_toggle","equip_next","drop_equipped"]:
  if not InputMap.has_action(action):InputMap.add_action(action)
 var inv:=EstateInventory.new();player.inventory=inv
 var bucket:=EstatePickup.new();bucket.setup(inv,"physical-bucket","wooden_bucket_01",point(175.,190.));add_child(bucket)
 var floor_body:=StaticBody3D.new();floor_body.position=point(245.,185.)-Vector3.UP*.15;add_child(floor_body)
 var floor_shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(245.,.30,130.);floor_shape.shape=box;floor_body.add_child(floor_shape)
 binding=Bindings.new();add_child(binding);assert(binding.install(geo,sim,player,ration_source))
 assert(binding.proof().exact_source_identities==206 and binding.proof().source_bodies_reused.size()==8)
 var p:Dictionary=binding.ports;var cow:EstateInteractable=p.cow;var water:EstateInteractable=p.water;var ration:EstateInteractable=p.ration
 await tap_at(cow,cow.global_position+Vector3(0,.02,2.),.70)
 assert(not cow.last_result.ok)
 await tap_at(water,water.global_position+Vector3(0,.02,2.),.59);assert(not water.last_result.ok)
 await tap_at(bucket,bucket.global_position+Vector3(0,.02,2.),bucket.bounds.size.y*.5)
 player.queue_inventory_action("equip_toggle");await get_tree().physics_frame;await get_tree().physics_frame;assert(inv.equipped=="physical-bucket")
 await tap_at(water,water.global_position+Vector3(0,.02,2.),.59);assert(not water.last_result.ok and g.stock("house-carried","water-potable")==0)
 # Only explicit fixture utility charge, not the old 500L tank.
 assert(g.produce("qa-potable-charge",Schema.WATER_ZONE,Schema.WATER_ITEM,8000,climate.clock.local_unix(),"QA measured potable utility fixture").ok)
 await tap_at(water,water.global_position+Vector3(0,.02,2.),.59);assert(g.stock("house-carried","water-potable")==8000)
 await tap_at(cow,cow.global_position+Vector3(0,.02,2.),.70);assert(g.stock(Schema.trough("cow"),"water-potable")==8000 and g.stock("house-carried","water-potable")==0)
 assert(g.produce_bundle("qa-ration-cow","feedbank",[{"item_id":"ration-dairy","qty_base":8000,"dry_g":3600,"tradable":false}],climate.clock.local_unix(),"QA qualified ration").ok)
 # Merely stock in feedbank is NOT delivery.
 await tap_at(cow,cow.global_position+Vector3(0,.02,2.),.70);assert(not cow.last_result.ok and g.stock(Schema.trough("cow"),"ration-dairy")==0)
 await tap_at(ration,ration.global_position+Vector3(0,-1.20,1.35),0.)
 assert(g.stock("house-carried","ration-dairy")>0)
 var carried:int=g.stock("house-carried","ration-dairy")
 await tap_at(cow,cow.global_position+Vector3(0,.02,2.),.70);assert(g.stock(Schema.trough("cow"),"ration-dairy")==carried and g.stock("house-carried","ration-dairy")==0)
 # Full welfare fixture top-up explicit; this small physical route proves
 # transport correctness but does not claim hundreds of actual carry trips.
 for i in range(1,7):assert(sim.configure_lifecycle("cow-%03d"%i,"female",1200,true,30))
 for i in range(1,101):assert(sim.configure_lifecycle("hen-%03d"%i,"female",400,true))
 var total_water:int=0
 for species in Schema.PROFILES:
  var prof:Dictionary=Schema.PROFILES[species]
  var dry:int=int(prof.count)*int(prof.dm_day_g)*2+10
  var wet:int=ceili(float(dry)/(.45 if species=="cow" else .88))
  assert(g.produce_bundle("qa-full-ration:"+species,"feedbank",[{"item_id":prof.ration,"qty_base":wet,"dry_g":dry,"tradable":false}],climate.clock.local_unix(),"QA complete diet fixture").ok)
  assert(sim.deliver_feed("qa-fill-trough:"+species,species,wet).ok)
  total_water+=roundi(float(prof.count)*float(prof.water_day_ml)*3.)
 assert(g.produce("qa-full-water",Schema.WATER_ZONE,Schema.WATER_ITEM,total_water,climate.clock.local_unix(),"QA explicit potable fixture").ok)
 for species in Schema.PROFILES:
  var prof:Dictionary=Schema.PROFILES[species]
  assert(sim.deliver_water("qa-fill-water:"+species,species,roundi(float(prof.count)*float(prof.water_day_ml)*3.)).ok)
 climate.advance_minutes(2880.);assert(binding.consume_receipt(climate.last_receipt,weather(climate.last_receipt)).ok)
 assert(sim.animals["cow-001"].milk_pending_ml>0 and sim.animals["hen-001"].egg_pending==1)
 # Actual manager identity and original source A21 inspector body. Headless
 # manager doesn't create render LODs, instantiate its actual inspector class
 # for this one source agent only (no fake animal ID or model).
 var agent:Dictionary={}
 for a in geo.animals.agents:
  if a.id=="cow-001":agent=a;break
 assert(not agent.is_empty())
 var near_node:=Node3D.new();near_node.name="HeadlessActualCowInspectorFixture";geo.animals.add_child(near_node)
 near_node.position=Vector3(agent.position.x,0.,agent.position.y)
 var inspect_node:=AnimalA21Inspect.new();inspect_node.setup(geo.animals.herd,"cow-001",AnimalA21Manager.RADIUS.cow,AnimalA21Manager.BODY_H.cow);near_node.add_child(inspect_node)
 geo.animals.visual_nodes["cow-001"]={"node":near_node}
 binding.bind_near_cow_collectors()
 var milk:EstateInteractable=binding.milk_ports["cow-001"];assert(is_instance_valid(milk))
 var pending:int=sim.animals["cow-001"].milk_pending_ml
 await tap_at(milk,milk.global_position+Vector3(0,.02,2.),.7)
 assert(milk.last_result.ok and g.stock("house-carried","milk-raw")==8000 and sim.animals["cow-001"].milk_pending_ml==pending-8000 and g.stock(Schema.OUTPUT_ZONE,"milk-raw")==0)
 var holding=p.holding
 await tap_at(holding,holding.global_position+Vector3(0,.02,2.),holding.crate_bounds.size.y*.5)
 assert(g.stock(Schema.OUTPUT_ZONE,"milk-raw")==8000 and g.stock("house-carried","milk-raw")==0)
 await tap_at(p.nest,p.nest.global_position+Vector3(0,-.72,2.),0.)
 assert(g.stock("house-carried","egg")==12 and g.stock(Schema.OUTPUT_ZONE,"egg")==0)
 await tap_at(holding,holding.global_position+Vector3(0,.02,2.),holding.crate_bounds.size.y*.5)
 assert(g.stock(Schema.OUTPUT_ZONE,"egg")==12 and g.stock("house-carried","egg")==0)
 assert(old_stock.ledger.state()==old_snapshot and geo.water_station.tank_ml==500000)
 assert(geo.animals.agents.size()==206 and geo.animals.herd.animals["cow-001"].health==sim.animals["cow-001"].healthy)
 print("S5_LIVESTOCK_ACTUAL_PHYSICAL_PORTS_PASS ",JSON.stringify({"source_reused":binding.proof(),"actual_input_count":route.size(),"water_carried_ml":8000,"ration_carried_g":carried,"milk_carried_stored_ml":8000,"eggs_carried_stored":12,"legacy_stock_untouched":true,"physical_fixture_qualified_rations":true,"source_visual_agent_ids":206,"full_native_pen_route":false}))
 get_tree().quit()
