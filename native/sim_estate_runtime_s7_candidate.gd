extends "res://sim_estate_runtime_s6_candidate.gd"
class_name SimEstateRuntimeS7Candidate
## Isolated version4 canonical storage schema; no implicit v3 migration.
const Preservation=preload("res://sim_feed_preservation_s7.gd")
var preservation:Preservation=Preservation.new()
func initialize(shared_climate:Climate,saved:Dictionary={})->bool:
 if shared_climate==null or not shared_climate.source_ready:return false
 if not saved.is_empty() and (int(saved.get("version",0))!=4 or int(saved.get("shared_game_ms",-1))!=shared_climate.clock.game_ms or not saved.get("preservation_s7") is Dictionary or bool(saved.get("livestock_arrived",true))):return false
 climate=shared_climate
 if not director.setup(climate,Preservation.extend_catalog(LivestockSchema.extend_catalog(Catalog.catalog())),Preservation.extend_zones(LivestockSchema.extend_zones(Catalog.zones())),Catalog.INITIAL_CASH):return false
 if not kitchen.setup(director.goods,climate.clock) or not livestock.setup(director.goods,climate.clock) or not utility.setup(climate,director.goods,UTILITY_PROFILE) or not preservation.setup_source(director,utility):return false
 if saved.is_empty():
  if not Catalog.bootstrap_new_game(director.goods,climate.clock.local_unix()):return false
 else:
  if not director.restore(saved.get("director",{})) or not kitchen.restore(saved.get("kitchen",{})) or not livestock.restore(saved.get("livestock_s5",{})) or not utility.restore(saved.get("utility_s6",{})) or not preservation.restore(saved.preservation_s7):return false
  if typeof(saved.get("livestock_arrived"))!=TYPE_BOOL or not saved.get("arrival_event") is Dictionary or not saved.arrival_event.is_empty():return false
 ready=true;halted_reason="";return true
func arrival_readiness()->Dictionary:
 var d:Dictionary=super.arrival_readiness();d.ready=false;d["preserved_ingredients"]=preservation.reserve_report();d["requires_complete_species_diets"]=true;return d
func request_arrival(_tx:String,_operator_confirmed:bool,_utility_verified:bool)->Dictionary:
 return {"ok":false,"reason":"Preserved ingredient is not a complete diet; Year2 readiness and processing capacity remain unverified","readiness":arrival_readiness()}
func state()->Dictionary:
 var d:=super.state()
 if d.is_empty():return d
 d.version=4;d["preservation_s7"]=preservation.state();return d
