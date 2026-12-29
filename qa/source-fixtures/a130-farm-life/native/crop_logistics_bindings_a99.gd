extends Node3D
class_name CropLogisticsBindingsA99
## Candidate-only retirement of legacy sample warehouses. Preserve canonical
## shell, built equipment, doors and original selected port geometry exactly.
const Cell=preload("res://crop_cell_registry_playable_s8.gd")
const RegistryS8=preload("res://sim_crop_plot_registry_s8.gd")
var registry_s8:RegistryS8
const Station=preload("res://crop_logistics_station_s4.gd")
const Reused=preload("res://crop_logistics_legacy_port_a99.gd")
var cell
var stations:Dictionary={}
var retired:Array=[]
var selected:Array=[]
var runtime
var player:EstatePlayer
var grain:FeedBankA19Builder
var forage:ForageA20Builder
var previous_legacy:Dictionary={}
func install(geometry:EstateGeometryA47,shared,actor:EstatePlayer,legacy_work:Dictionary={"version":1,"worked_seconds":0.})->bool:
 runtime=shared;player=actor;grain=(geometry as EstateGeometryA35).grain;forage=(geometry as EstateGeometryA37).forage
 if not is_instance_valid(grain) or not is_instance_valid(forage) or not runtime.ready:return false
 assert(grain.ledger==forage.stock.ledger)
 previous_legacy=grain.ledger.state().duplicate(true)
 registry_s8=runtime.director.physical_registry
 if registry_s8==null:
  registry_s8=RegistryS8.new()
  if not registry_s8.setup(runtime.director):return false
 if not registry_s8.migrate_legacy(legacy_work):return false
 runtime.director.physical_registry=registry_s8
 cell=Cell.new();cell.name="ExactMaizeCellS4";if not cell.setup_playable(geometry.source_crops,runtime,player):return false
 if not cell.configure_registry(registry_s8):return false
 geometry.add_child(cell)
 if not cell.binding_ok:return false
 var map:Dictionary={"maize-2-out":"seedbank","maize-2-in":"dispatch","hay-in":"feedbank"}
 for key in grain.ports:
  if not retire_port(grain.ports[key],str(key),str(map.get(key,""))):return false
 for key in forage.ports:
  if not retire_port(forage.ports[key],str(key),str(map.get(key,""))):return false
 # Only new physical storage is the field crate at the existing selected
 # row's road edge; all warehouse controls reuse original source locations.
 var crate=Station.new();crate.name="ActualMaizeFieldCrateS4"
 if not crate.setup(runtime,player,"field-crate",geometry.v(162.2,120.3,.05)):return false
 add_child(crate);stations["field-crate"]=crate
 # Existing sample-stock visuals may remain opaque architecture props;
 # remove numeric fake stock labels and level gauges; canonical selected
 # panels display actual stock. Do not alter unrelated building colliders.
 for key in grain.gauges:
  var v:Node3D=grain.gauges[key]
  if v is Label3D:v.text="STOCK / S4"
  else:v.visible=false
 if is_instance_valid(forage.hay_label):forage.hay_label.text="FORAGE / S4"
 # Stop fake stock refresh overriding canonical labels. Physics of doors,
 # shells and storage equipment remains; animal supplier needs S5 migration.
 if grain.ledger.changed.is_connected(grain.refresh):grain.ledger.changed.disconnect(grain.refresh)
 if forage.stock.changed.is_connected(forage.refresh):forage.stock.changed.disconnect(forage.refresh)
 retire_sample_stock_visuals()
 return retired.size()==41 and selected.size()==3 and stations.size()==4
func retire_sample_stock_visuals()->void:
 # Hide quantity-dependent sample bag/bale/pile representations only, not
 # source pallets, warehouse bins, concrete bunker walls, roofs or equipment.
 # A 10kg real wet stover lot must not appear as 120 fake 150kg bales.
 for arr in grain.sack_batches.values():
  for record in arr:record.mm.visible_instance_count=0
 for arr in grain.sack_colliders.values():
  for c in arr:c.set_deferred("disabled",true)
 forage.set_process(false)
 for arr in forage.bale_batches.values():
  for mm in arr:mm.visible_instance_count=0
 for c in forage.stack_colliders.values():c.set_deferred("disabled",true)
 for bunker in forage.bunkers.values():
  if bunker.system.changed.is_connected(bunker.refresh):bunker.system.changed.disconnect(bunker.refresh)
  bunker.pile.visible=false;bunker.tarp.visible=false;bunker.tires.visible=false
  bunker.mass_collision.set_deferred("disabled",true);bunker.label.text=str(bunker.id).to_upper()+" / STORAGE OFFLINE"
func retire_port(old:EstateInteractable,key:String,role:String)->bool:
 var old_body:StaticBody3D
 for child in old.get_children():
  if child is StaticBody3D and child.is_in_group("estate_interactable"):old_body=child;break
 if not is_instance_valid(old_body):return false
 var panel:Label3D
 if old is FeedBankA19Port:
  panel=old.display
  if old.ledger.changed.is_connected(old.update_display):old.ledger.changed.disconnect(old.update_display)
 elif old is ForageA20Port:
  panel=old.panel
  if old.system.changed.is_connected(old.refresh):old.system.changed.disconnect(old.refresh)
 var transform_before:Transform3D=old_body.global_transform
 var entry:Dictionary={"key":key,"old_path":str(old.get_path()),"body_id":old_body.get_instance_id(),"transform":str(transform_before),"role":role}
 if role.is_empty():
  old_body.remove_from_group("estate_interactable");old_body.collision_layer=0
  if is_instance_valid(panel):panel.text="S4\nOFFLINE"
 else:
  var new=Reused.new();new.name="CanonicalS4Port_"+role
  if not new.setup(runtime,player,role,old.global_position) or not new.bind_source(old):return false
  add_child(new)
  # Reparent preserved original body world transform; orient adapter from
  # actual panel for approach. Rotation does not alter its source body.
  new.global_transform=old.global_transform
  old_body.global_transform=transform_before
  assert(old_body.get_parent()==new and old_body.global_transform.is_equal_approx(transform_before))
  selected.append(entry);stations[role]=new
 retired.append(entry)
 return true
func consume_receipt(receipt:Dictionary,explicit_sleep:bool=false)->void:
 if is_instance_valid(cell):cell.consume_live_receipt(receipt,explicit_sleep)
func proof()->Dictionary:
 return {"retired_legacy_ports":retired.size(),"canonical_reused_ports":selected,"legacy_stock_untouched":grain.ledger.state()==previous_legacy,"physical_station_count":stations.size(),"cell":cell.proof()}
