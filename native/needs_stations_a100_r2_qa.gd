extends "res://house_a100_route_qa.gd"
# Actual new R2 house route, same proven source doors/room physics. No old
# station coordinates. One canonical S4 runtime, authored S1/S0 clock, same
# prepared meal Bridge and one explicit QA household water charge.
const NeedsStations=preload("res://needs_stations_a100_r2.gd")
const Needs=preload("res://player_needs_state.gd")
const Bridge=preload("res://sim_prepared_meal_bridge_s4.gd")
const Shared=preload("res://sim_estate_runtime_s4.gd")
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
var station:Node3D
var needs:RefCounted
var bridge:RefCounted
var runtime:SimEstateRuntimeS4
var climate:SimWorldClimateAdapterS1
var utility:Dictionary
var source_layout:Dictionary
var ready_needs:bool=false
var receipt_ms:int=0
var last_ms:int=-1
var station_events:Array=[]
func advance_shared(seconds:float)->void:
 climate.advance_minutes(seconds/60.);consume(climate.last_receipt)
func consume(r:Dictionary)->void:
 if r.is_empty() or int(r.to_ms)==last_ms:return
 assert(runtime.consume_receipt(r).ok,"same canonical crop+job clock")
 var speed:float=Vector2(actor.velocity.x,actor.velocity.z).length();var activity:String="walk" if speed>.25 else "idle"
 assert(station.consume_receipt(r,activity,false).ok,"same PlayerNeeds clock")
 last_ms=int(r.to_ms);receipt_ms+=int(r.elapsed_game_ms)
func _physics_process(dt:float)->void:
 if not ready_needs:return
 climate.advance(dt);consume(climate.last_receipt)
func click(b:Button)->void:
 assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled,"actual visible station button")
 for i in range(4):await get_tree().process_frame
 var p:=b.get_global_rect().get_center();var vp:=get_viewport();var move:=InputEventMouseMotion.new();move.position=p;move.global_position=p;vp.push_input(move,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;vp.push_input(e,true);await get_tree().process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;vp.push_input(e,true);await get_tree().process_frame;await get_tree().process_frame
func route(name:String,points:Array)->void:
 for point in points:
  var p:=Vector2(float(point[0]),float(point[1]));assert(await go(p),"actual R2 physical needs route "+name)
 station_events.append({"continuous_walk":name,"actual_plan":str(xy()),"distance_total_m":travel})
func approach(id:String)->void:
 var p:Vector2=station.definitions[id].approach_plan;assert(await go(p),"measured source station approach");await frames(3);assert(actor.is_on_floor() and station.actual_reach(id),"actual valid source reach "+id+" "+str(xy()))
 await aim(station.targets[id].global_position);assert(actor.focused_interactable==station.targets[id],"actual player ray focus "+id);await tap()
 assert(station.active_station==id and not actor.control_enabled,"actual physical E opens modal")
 station_events.append({"actual_E_station":id,"actual_plan":str(xy()),"source_furniture":station.definitions[id].source_id,"source_point":str(station.definitions[id].point),"source_transform":str(station.definitions[id].actual_source_transform)})
func run()->void:
 await frames(8);assert(validate_walls())
 # Explicit actual setup of two doors using the prevalidated source approach
 # plan and real E; subsequent needs route continuous with no teleport.
 for row in data.doors:
  if row.id in ["master-entry","bath-entry"]:
   assert(await open_actual(row),"actual required room door")
 var start:Vector2=Vector2(float(data.routes[0].target[0]),float(data.routes[0].target[1]));actor.global_position=at(start);actor.velocity=Vector3.ZERO;await frames(5)
 climate=Climate.new();assert(climate.initialize({"version":1,"absolute_minute":600.,"seed":149217}));runtime=Shared.new();assert(runtime.initialize(climate));needs=Needs.new();assert(needs.reset_at(climate.absolute_minute));bridge=Bridge.new()
 station=NeedsStations.new();h.add_child(station);utility=station.utility_schema(100000)
 assert(bridge.setup(runtime.director.goods,climate.clock,needs,utility,"meal-reserve"));source_layout=station.install(h,actor,bridge);station.sleep_skip_requested.connect(advance_shared)
 assert(bridge.goods==runtime.director.goods and runtime.kitchen.ledger==bridge.goods and runtime.kitchen.clock==climate.clock and bridge.clock==climate.clock)
 ready_needs=true;last_ms=climate.clock.game_ms
 var goods:SimGoodsLedgerS4=runtime.director.goods
 var purchases:Dictionary={"rice-raw":150,"water-potable":225,"egg":2,"oil":10,"salt":1}
 for item in purchases:assert(goods.buy("r2-needs-qa:"+item,"shop","kitchen-prep",item,purchases[item]).ok)
 assert(runtime.kitchen.start("kitchen-stove","rice-pot").ok);advance_shared(1200.);assert(goods.stock("kitchen-output","cooked-rice")==350)
 assert(runtime.kitchen.start("kitchen-stove","omelette-pan").ok);advance_shared(360.);assert(goods.stock("kitchen-output","omelette")==100)
 assert(runtime.kitchen.transfer("kitchen-output","house-carried","cooked-rice",180).ok and runtime.kitchen.transfer("kitchen-output","house-carried","omelette",100).ok)
 station_events.append({"actual_shared_recipe_and_purchase":true,"actual_clock_ms":climate.clock.game_ms,"cart":goods.snapshot().zones["house-carried"].quantities})
 assert(not station.actual_reach("main_bed") and not station.actual_reach("house_shower") and not station.offer_station("main_bed"),"through-room target denied")
 await route("entry toward dining",[[4.15,7.72],[4.25,7.12]])
 await approach("main_table");station.quantities["cooked-rice"].value=180;station.quantities["omelette"].value=100;await click(station.start_button)
 assert(station.last_result.ok and goods.stock("meal-reserve","cooked-rice")==180 and needs.consumed_total.kcal==0.)
 advance_shared(240.);assert(needs.consumed_total.kcal==0.)
 advance_shared(240.);assert(not station.action_active() and goods.lots["meal-reserve"].is_empty() and absf(needs.consumed_total.kcal-505.8994285714)<.0001)
 station_events.append({"actual_prepared_meal_complete":true,"nutrition":needs.consumed_total.duplicate(true)})
 await click(station.close_button);assert(actor.control_enabled)
 await route("table to private lobby and master",[[4.9625,5.6625],[6.6125,4.8125],[6.9125,3.9125],[3.8125,3.7625],[3.5625,3.5125],[3.5625,3.2125],[3.7125,3.0625]])
 await approach("main_bed");await click(station.start_button);assert(station.last_result.ok and needs.action.kind=="sleep")
 var before:int=climate.clock.game_ms;var elapsed:int=receipt_ms;var fatigue:float=needs.fatigue
 await click(station.sleep_now_button);assert(not station.action_active() and needs.fatigue<=fatigue and climate.clock.game_ms-before>28700000 and climate.clock.game_ms-before<28805000 and receipt_ms-elapsed==climate.clock.game_ms-before and runtime.director.last_game_ms==climate.clock.game_ms)
 station_events.append({"actual_shared_sleep":true,"elapsed_ms":climate.clock.game_ms-before,"calendar":climate.clock.calendar()})
 await click(station.close_button)
 await route("master to guest bath",[[3.7125,3.0625],[3.5625,3.2125],[3.5625,3.5125],[3.8125,3.7625],[6.9125,3.9125],[7.5125,4.3625],[7.5125,4.7125],[7.7625,4.9125],[11.5625,4.9125],[12.9125,4.3625],[13.2625,4.2125],[13.5625,6.0125],[13.5625,7.3625]])
 await approach("house_shower");var water:int=utility.water_ml.house_tank;await click(station.start_button);assert(station.last_result.ok and utility.water_ml.house_tank==water-42000)
 advance_shared(180.);await click(station.cancel_button);assert(not station.action_active() and utility.water_ml.house_tank<=water-21000 and utility.water_ml.house_tank>water-22000)
 station_events.append({"actual_rotated_shower_partial_cancel":true,"water_before_ml":water,"actual_water_remaining_ml":utility.water_ml.house_tank})
 await click(station.close_button);assert(actor.control_enabled and runtime.director.last_game_ms==climate.clock.game_ms and bridge.is_synced())
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/needs-r2-stations/headless");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("actual-r2-needs-route.json"),FileAccess.WRITE);assert(f);f.store_string(JSON.stringify({"actual_r2_house":true,"actual_station_source_layout":source_layout,"actual_continuous_walk_m":travel,"actual_door_events":events,"actual_station_events":station_events,"shared_clock_ms":climate.clock.game_ms,"shared_receipt_ms":receipt_ms,"same_goods_and_clock":true,"qa_water_fixture_only":true,"actual_needs":needs.stats(),"production_integrated":false},"\t"));f.close();print("A100_R2_NEEDS_ACTUAL_ROUTE_PASS ",station_events.size()," travel ",travel);get_tree().quit(0)
