extends "res://sim_estate_runtime_s7_candidate.gd"
class_name SimRiceRuntimeS11
## Explicit candidate v5 extends same S7D ledger; no independent goods or clock.
const RiceSource=preload("res://combine_a115_plot_registry.gd")
const Registry=preload("res://sim_crop_plot_registry_s8.gd")
const WorkProof=preload("res://rice_swath_proof_s11.gd")
var registry:Registry
# Extension hooks retain one director/goods/clock. Tool custody may subclass
# and override, but must validate its own source receipts after restore.
func additional_zones(base:Dictionary)->Dictionary:return base
func migration_v4_zones(base:Dictionary)->Array[Dictionary]:return [base]
func migrate_additional_zones(lots:Dictionary,final_zones:Dictionary)->bool:
 return lots.size()==final_zones.size() and final_zones.keys().all(func(k):return lots.has(k))
func exact_zone_keys(lots:Dictionary,zones:Dictionary)->bool:
 return lots.size()==zones.size() and zones.keys().all(func(k):return lots.has(k))
const TANK="combine-a115-rice-grain-tank"
const STRAW="field-rice-a115-50-53-straw"
func initialize(shared_climate:Climate,saved:Dictionary={})->bool:
 if shared_climate==null or not shared_climate.source_ready:return false
 if not saved.is_empty() and (int(saved.get("version",0))!=5 or int(saved.get("shared_game_ms",-1))!=shared_climate.clock.game_ms or not saved.get("preservation_s7") is Dictionary or bool(saved.get("livestock_arrived",true))):return false
 climate=shared_climate
 var zones:Dictionary=Preservation.extend_zones(LivestockSchema.extend_zones(Catalog.zones()))
 if zones.has(TANK) or zones.has(STRAW):return false
 # Prior exact combine candidate calibrated game capacities, not rated machine values.
 zones[TANK]={"label":"Actual combine grain tank (candidate)","capacity_mg":50000000,"capacity_ul":75000000,"private_station":true}
 zones[STRAW]={"label":"Rice field straw (candidate)","capacity_mg":100000000,"capacity_ul":450000000}
 zones=additional_zones(zones)
 if not zones.has(TANK) or not zones.has(STRAW):return false
 if not director.setup(climate,Preservation.extend_catalog(LivestockSchema.extend_catalog(Catalog.catalog())),zones,Catalog.INITIAL_CASH):return false
 if not kitchen.setup(director.goods,climate.clock) or not livestock.setup(director.goods,climate.clock) or not utility.setup(climate,director.goods,UTILITY_PROFILE) or not preservation.setup_source(director,utility):return false
 if saved.is_empty():
  if not Catalog.bootstrap_new_game(director.goods,climate.clock.local_unix()):return false
 else:
  if not director.restore(saved.get("director",{})) or not kitchen.restore(saved.get("kitchen",{})) or not livestock.restore(saved.get("livestock_s5",{})) or not utility.restore(saved.get("utility_s6",{})) or not preservation.restore(saved.preservation_s7):return false
  if typeof(saved.get("livestock_arrived"))!=TYPE_BOOL or not saved.get("arrival_event") is Dictionary or not saved.arrival_event.is_empty():return false
 registry=Registry.new()
 if not registry.setup(director) or not WorkProof.verify_saved(director,registry):return false
 director.physical_registry=registry
 ready=true;halted_reason="";return true
func initialize_explicit_v4(shared_climate:Climate,saved:Dictionary,legacy_work:Dictionary)->bool:
 # Explicit one-time upgrade path only. Preserve every old zone/lot/transaction
 # and add two empty approved zones. No silent v4 fallback.
 if int(saved.get("version",0))!=4:return false
 var copy:Dictionary=saved.duplicate(true)
 var old_zones:Dictionary=Preservation.extend_zones(LivestockSchema.extend_zones(Catalog.zones()))
 if not copy.get("director") is Dictionary or not copy.director.get("goods") is Dictionary or not copy.director.goods.get("lots") is Dictionary:return false
 var lots:Dictionary=copy.director.goods.lots
 var matched:=false
 for accepted in migration_v4_zones(old_zones.duplicate(true)):
  if exact_zone_keys(lots,accepted):matched=true;break
 if not matched or lots.has(TANK) or lots.has(STRAW):return false
 lots[TANK]=[];lots[STRAW]=[]
 var final_zones:Dictionary=lots.duplicate(true)
 # Only invoke extension hook for its own optional additional storage zones.
 var keys_schema:=old_zones.duplicate(true);keys_schema[TANK]={};keys_schema[STRAW]={}
 final_zones=additional_zones(keys_schema)
 if not migrate_additional_zones(lots,final_zones) or not exact_zone_keys(lots,final_zones):return false
 copy.version=5
 if not initialize(shared_climate,copy) or not registry.migrate_legacy(legacy_work):
  ready=false;return false
 return true
func state()->Dictionary:
 var d:=super.state()
 if d.is_empty() or not registry.validate_history() or not WorkProof.verify_saved(director,registry):return {}
 d.version=5;return d
