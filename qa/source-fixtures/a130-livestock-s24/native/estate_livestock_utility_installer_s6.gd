extends Node3D
class_name EstateLivestockUtilityInstallerS6
## Reusable isolated A101 integration seam. Caller owns S0/S1 receipt and S4
## simulation runtime; this node never initializes goods, advances time,
## consumes a receipt, or supplies phantom ration/water.
const RuntimeS6=preload("res://sim_estate_runtime_s6_candidate.gd")
const Bindings=preload("res://livestock_world_bindings_s5.gd")
const Treatment=preload("res://water_treatment_station_s6.gd")
var runtime:RuntimeS6
var herd_bindings:Bindings
var treatment:Treatment
var manager:AnimalA21Manager
var original_layers:Dictionary={}
var presence_known:bool=false
var present:bool=false
var last_welfare_hour:int=-1
func install(geometry:EstateGeometryA42,player:EstatePlayer,ration_source:EstateInteractable,existing_runtime:RuntimeS6)->bool:
 if not is_inside_tree() or is_instance_valid(herd_bindings) or existing_runtime==null or not existing_runtime.ready or existing_runtime.utility.goods!=existing_runtime.director.goods or existing_runtime.livestock.goods!=existing_runtime.director.goods or existing_runtime.utility.climate.clock!=existing_runtime.climate.clock or existing_runtime.livestock.clock!=existing_runtime.climate.clock:return false
 if not is_instance_valid(geometry) or not is_instance_valid(player) or not is_instance_valid(ration_source):return false
 var rect:Array=geometry.plan.zones.tank
 if rect!=[243.,132.,15.,14.] and rect!=[243,132,15,14]:return false
 runtime=existing_runtime;manager=geometry.animals
 herd_bindings=Bindings.new();herd_bindings.name="CanonicalLivestockPortsS5";add_child(herd_bindings)
 if not herd_bindings.install(geometry,runtime.livestock,player,ration_source,func():return runtime.ready and runtime.livestock_arrived and is_instance_valid(player) and player.control_enabled):return false
 treatment=Treatment.new();treatment.name="CleanWaterTreatmentS6";treatment.setup(runtime.utility,player);treatment.position=geometry.v(244.25,139.2,.25);add_child(treatment)
 sync_presence()
 return true
func sync_presence()->void:
 var arrived:bool=runtime.livestock_arrived
 if presence_known and arrived==present:return
 presence_known=true;present=arrived
 manager.visible=arrived;manager.active=arrived;herd_bindings.set_process(arrived)
 for rec in manager.visual_nodes.values():
  if not is_instance_valid(rec.node):continue
  for body in rec.node.find_children("*","PhysicsBody3D",true,false):
   var key:int=body.get_instance_id()
   if not arrived:
    original_layers[key]=body.collision_layer;body.collision_layer=0
   elif original_layers.has(key):body.collision_layer=int(original_layers[key])
 if arrived:
  original_layers.clear();manager.update_visuals(true)
func sync_after_shared_receipt()->void:
 # Called after A101 canonical root _process/explicit sleep; NO second tick.
 if runtime==null or not runtime.ready or not is_instance_valid(manager):return
 sync_presence()
 var hour:int=floori(float(runtime.livestock.last_game_ms)/3600000.)
 if present and hour!=last_welfare_hour:
  last_welfare_hour=hour;herd_bindings.sync_visual_inspection()
func proof()->Dictionary:
 if not is_instance_valid(treatment) or not is_instance_valid(herd_bindings):return {}
 var d:=herd_bindings.proof()
 d.merge({"same_ledger":runtime.utility.goods==runtime.director.goods and runtime.livestock.goods==runtime.director.goods,"same_clock":runtime.utility.climate.clock==runtime.climate.clock and runtime.livestock.clock==runtime.climate.clock,"year1_animals_inactive":not present and not manager.active,"treatment_position":str(treatment.global_position),"installer_never_consumes_receipt":true},true)
 return d
