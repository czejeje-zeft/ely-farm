extends "res://estate_livestock_utility_installer_s6.gd"
## Exact source physical port binding, with A104-specific treatment guard.
const GuardedTreatment=preload("res://water_treatment_station_s6_a104.gd")
var world_guard:Callable
func install_guarded(geometry:EstateGeometryA42,player:EstatePlayer,ration_source:EstateInteractable,existing_runtime:RuntimeS6,guard:Callable)->bool:
 if not guard.is_valid() or not is_inside_tree() or is_instance_valid(herd_bindings) or existing_runtime==null or not existing_runtime.ready:return false
 if existing_runtime.utility.goods!=existing_runtime.director.goods or existing_runtime.livestock.goods!=existing_runtime.director.goods or existing_runtime.utility.climate.clock!=existing_runtime.climate.clock or existing_runtime.livestock.clock!=existing_runtime.climate.clock:return false
 if not is_instance_valid(geometry) or not is_instance_valid(player) or not is_instance_valid(ration_source):return false
 var rect:Array=geometry.plan.zones.tank
 if rect!=[243.,132.,15.,14.] and rect!=[243,132,15,14]:return false
 runtime=existing_runtime;manager=geometry.animals;world_guard=guard
 herd_bindings=Bindings.new();herd_bindings.name="CanonicalLivestockPortsS5";add_child(herd_bindings)
 if not herd_bindings.install(geometry,runtime.livestock,player,ration_source,func():return runtime.ready and runtime.livestock_arrived and is_instance_valid(player) and player.control_enabled and world_guard.is_valid() and bool(world_guard.call())):return false
 treatment=GuardedTreatment.new();treatment.name="CleanWaterTreatmentS6";treatment.setup(runtime.utility,player);treatment.set("world_guard",guard)
 treatment.position=geometry.v(244.25,139.2,.25);add_child(treatment);sync_presence()
 return true
