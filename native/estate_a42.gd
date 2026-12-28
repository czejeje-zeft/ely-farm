extends "res://estate_a41.gd"
var living:AnimalA21Manager
var supplier:AnimalA42Supply
var water_station:AnimalA42Water
var feed_stations:Dictionary={}
var qa_a42:bool=false
var resume_a42:bool=false
var last_feed_hour:int=-1
func create_geometry()->EstateGeometry:return EstateGeometryA42.new()
func a33_path()->String:return "user://elyfarm-a42-qa-save.json" if qa_a42 or resume_a42 else "user://elyfarm-a42-save.json"
func bind_herd()->void:
 var g:=geometry as EstateGeometryA42
 living=g.animals;supplier=g.supply;water_station=g.water_station;feed_stations=g.feeders
func _ready()->void:
 qa_a42="--a42-herd-qa" in OS.get_cmdline_user_args();resume_a42="--a42-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 bind_herd();living.player_ref=player;save_path=a33_path()
 last_feed_hour=floori(climate.absolute_minute/60.) if loaded.is_empty() else int(loaded.get("last_feed_hour",floori(climate.absolute_minute/60.)))
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M5/herd-a42/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVESTOCK A42"
 if qa_a42:call_deferred("herd_route")
 elif resume_a42:call_deferred("verify_a42_resume")
func candidate_saved_state()->Dictionary:
 bind_herd()
 var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():
  if GameState.resume_requested:print("A42_RESTORE_FAILED_PARENT")
  return d
 var h:=AnimalA42Restore.restore(living.herd,d.get("herd",{}))
 var w:=water_station.restore(d.get("water",{}))
 var stock_ok:=supplier.valid()
 var water_ok:bool=living.herd.water_delivered_ml+water_station.tank_ml==500000
 var motion:=AnimalA42Motion.restore(living,d.get("animal_motion",{}))
 print("A42_RESTORE_CHECK ",h," ",w," ",stock_ok," ",water_ok," ",motion)
 if not (h and w and stock_ok and water_ok and motion):loaded={};return {}
 return d
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if living:
  d["herd"]=living.herd.state();d["water"]=water_station.state();d["last_feed_hour"]=last_feed_hour;d["animal_motion"]=AnimalA42Motion.snapshot(living)
 return d
func save_and_menu()->void:
 if write_a30_save():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a42.tscn")
func sync_living_pause()->void:
 if living:living.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible or map_ui.visible else Node.PROCESS_MODE_INHERIT
func toggle_pause()->void:
 super.toggle_pause();sync_living_pause()
func toggle_map()->void:
 super.toggle_map();sync_living_pause()
func legacy_livestock_tick_enabled()->bool:return true
func _process(dt:float)->void:
 super._process(dt)
 if legacy_livestock_tick_enabled() and living and last_feed_hour>=0 and not pause_ui.visible and not map_ui.visible:
  var now:=floori(climate.absolute_minute/60.)
  if now>last_feed_hour:
   living.herd.tick_hour();last_feed_hour+=1;assert(supplier.valid())
func actual_station(target:EstateInteractable,label:String)->void:
 # Explicit local setup in test only. Actual focused E on each installed
 # station; no claim of a continuously walked cross-farm route.
 player.position=target.to_global(Vector3(0,.04,1.25));player.velocity=Vector3.ZERO
 await actual_bank_interact(target,0.,-.55,22)
 route_a30.append({"local_setup":label,"actual_raycast_interaction":true})
func herd_route()->void:
 # Exercise real in-world dispatch ports; every ration draws from those bins.
 var baseline:=grain.ledger.totals()
 player.position=grain.to_global(Vector3(-.9,.17,2.03));player.velocity=Vector3.ZERO;await actual_bank_interact(grain.ports["rice-3-out"],PI*.5,-.23,30)
 player.position=grain.to_global(Vector3(.9,.17,-2.03));player.velocity=Vector3.ZERO;await actual_bank_interact(grain.ports["maize-2-out"],-PI*.5,-.23,30)
 player.position=forage.to_global(Vector3(.85,.04,10.15));player.velocity=Vector3.ZERO;await actual_bank_interact(forage.ports["hay-out"],0.,-.33,26)
 player.position=forage.to_global(Vector3(10.999,.04,9.2));player.velocity=Vector3.ZERO;await actual_bank_interact(forage.ports["silage-3-seal"],0.,-.38,80)
 player.position=forage.to_global(Vector3(11.46,.04,9.2));player.velocity=Vector3.ZERO;await actual_bank_interact(forage.ports["silage-3-out"],0.,-.38,25)
 assert(grain.ledger.mass("out-rice")==25 and grain.ledger.mass("out-maize")==25 and grain.ledger.mass("out-straw")==150 and grain.ledger.mass("out-silage")==250)
 await actual_station(feed_stations.cow,"cow feeding");await actual_station(feed_stations.dorper,"sheep feeding");await actual_station(feed_stations.hen,"grain blend feeding");await actual_station(water_station,"water supply")
 assert(living.herd.delivered_g.wet_silage==25000 and living.herd.delivered_g.dry_straw==15000 and living.herd.delivered_g.poultry_mix==5000 and living.herd.water_delivered_ml==20000 and supplier.valid())
 var before_hour:int=living.herd.hour
 # Move the actual world clock to the next hour boundary, then let normal
 # gameplay simulation observe that boundary. No direct herd tick from QA.
 last_feed_hour=floori(climate.absolute_minute/60.);climate.advance_minutes(60.)
 await wait_ticks(12);assert(living.herd.hour==before_hour+1 and living.herd.consumed_g.wet_silage>=10000 and living.herd.consumed_g.dry_straw>=3000 and supplier.valid())
 assert(grain.ledger.totals()==baseline)
 for kind in ["cow","dorper","hen","duck","goose","turkey"]:
  var a:Dictionary={}
  for agent in living.agents:
   if agent.species==kind:a=agent;break
  var target:=living.to_global(Vector3(a.position.x,AnimalA21Manager.BODY_H[kind]*.55,a.position.y))
  player.position=target+Vector3(0.,.04,3.6 if kind=="cow" else 2.0);player.position.y=.08;player.velocity=Vector3.ZERO
  await aim_a30(target);await wait_ticks(30);await shot_a30("animal-"+kind)
 assert(living.agents.size()==206 and living.moved_distance>1. and supplier.valid())
 if living.rendered:assert(living.near_current+living.far_current+living.culled_current==206 and living.culled_current>0)
 assert(write_a30_save())
 var proof={"rendered":DisplayServer.get_name()!="headless","all_agents":living.summary(),"actual_station_interactions":route_a30,"actual_world_clock_hour":living.herd.hour,"stock_conserved":supplier.valid(),"feed_totals":grain.ledger.totals(),"herd":living.herd.state(),"water":water_station.state(),"renders":evidence_a30,"physical_android":false,"scope":"sample game rations; separate local QA setups, no veterinary nutrition or continuous logistics route"}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"	"));f.close();print("ESTATE_A42_HERD_OK ",living.summary()," ",living.herd.consumed_g);get_tree().quit()
func verify_a42_resume()->void:
 assert(loaded.has("herd") and supplier.valid() and living.herd.water_delivered_ml==20000 and living.herd.delivered_g.poultry_mix==5000)
 assert(living.herd.hour==int(loaded.herd.hour) and living.moved_distance>=0. and loaded.animal_motion.agents.size()==206)
 await shot_a30("07-resumed-herd")
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":DisplayServer.get_name()!="headless","herd_restored":true,"animal_motion_restored":true,"stock_conserved":supplier.valid(),"herd_hour":living.herd.hour,"water":water_station.state()},"	"));f.close();print("ESTATE_A42_RESUME_OK");get_tree().quit()
