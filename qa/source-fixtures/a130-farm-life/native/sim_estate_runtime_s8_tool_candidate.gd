extends "res://sim_rice_runtime_s11.gd"
class_name SimEstateRuntimeS8ToolCandidate
## Composes ONLY S11 extension hooks: one S11/S8 director, goods and clock.
## No copied runtime initialization, no second registry, runtime schema v5.
const ToolCustody=preload("res://tool_custody_s8.gd")
var tool_custody:ToolCustody
var v4_migration_requested:=false
var legacy_crop_work:Dictionary={}
func additional_zones(base:Dictionary)->Dictionary:
 return ToolCustody.extend_zones(base)
func migration_v4_zones(base:Dictionary)->Array[Dictionary]:
 # Legacy A124 runtime v4 without tools OR exact historical S8 tool v4.
 return [base.duplicate(true),ToolCustody.extend_zones(base)]
func migrate_additional_zones(lots:Dictionary,final_zones:Dictionary)->bool:
 if not final_zones.has(ToolCustody.ISSUED):return false
 if not lots.has(ToolCustody.ISSUED):
  if lots.size()!=final_zones.size()-1:return false
  for key in final_zones:
   if key!=ToolCustody.ISSUED and not lots.has(key):return false
  lots[ToolCustody.ISSUED]=[]
 # Existing issued lots are untouched, full receipts validated after restore.
 return lots[ToolCustody.ISSUED] is Array and exact_zone_keys(lots,final_zones)
func prepare_explicit_v4_migration(work:Dictionary)->bool:
 if ready or int(work.get("version",0))!=1:return false
 var sec:float=float(work.get("worked_seconds",-1.))
 if not is_finite(sec) or sec<0. or sec>240.0001:return false
 legacy_crop_work=work.duplicate(true);v4_migration_requested=true;return true
func initialize(shared_climate:Climate,saved:Dictionary={})->bool:
 if int(saved.get("version",0))==4:
  if not v4_migration_requested:return false
  v4_migration_requested=false
  # Parent migrator invokes initialize(v5 copy) through virtual dispatch;
  # this branch only runs once for the explicitly authorized old v4 input.
  return initialize_explicit_v4(shared_climate,saved,legacy_crop_work)
 return super.initialize(shared_climate,saved)
func bind_tool_inventory(i:EstateInventory,saved_inventory:Dictionary={})->bool:
 if not ready or is_instance_valid(tool_custody):return false
 var c:=ToolCustody.new()
 if not c.configure(director.goods,i,climate.clock):return false
 if saved_inventory.is_empty():
  if not c.valid():return false
 elif not c.restore(saved_inventory):return false
 tool_custody=c;return true
func tool_inventory_state()->Dictionary:
 if not is_instance_valid(tool_custody) or not tool_custody.valid():return {}
 return tool_custody.state()
