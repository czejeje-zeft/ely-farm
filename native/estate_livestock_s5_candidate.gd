extends "res://estate_crop_simulation_a100.gd"
## Isolated actual-world S5 composition; not a shipping scene.
const RuntimeS5=preload("res://sim_estate_runtime_s5.gd")
const BindingsS5=preload("res://livestock_world_bindings_s5.gd")
var herd_bindings:BindingsS5
var herd_visible:bool=true
var livestock_runtime:RuntimeS5
var last_welfare_sync_ms:int=-1
func create_sim_runtime()->SimRuntime:return RuntimeS5.new()
func a33_path()->String:return "user://elyfarm-s5-world-candidate.json"
func settings_path()->String:return "user://elyfarm-s5-world-settings.json"
func control_path()->String:return "user://elyfarm-s5-world-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 livestock_runtime=shared_runtime as RuntimeS5
 herd_bindings=BindingsS5.new();herd_bindings.name="CanonicalLivestockPortsS5";add_child(herd_bindings)
 if not herd_bindings.install(geometry as EstateGeometryA42,livestock_runtime.livestock,player,forage.ports["hay-out"]):
  simulation_fault="S5 physical source binding failed";push_error(simulation_fault);return
 sync_herd_presence()
 print("S5_ACTUAL_WORLD_PORTS_READY ",herd_bindings.proof())
func sync_herd_presence()->void:
 var arrived:bool=livestock_runtime.livestock_arrived
 if arrived==herd_visible:return
 herd_visible=arrived;living.visible=arrived;living.active=arrived;herd_bindings.set_process(arrived)
 # No hidden animals with active inspect targets during Year1.
 for rec in living.visual_nodes.values():
  for body in rec.node.find_children("*","PhysicsBody3D",true,false):
   body.collision_layer=1 if arrived else 0
 if arrived:living.update_visuals(true)
func _process(dt:float)->void:
 super._process(dt)
 if not is_instance_valid(herd_bindings) or not simulation_fault.is_empty():return
 sync_herd_presence()
 # Runtime S5 already processed exact shared clock receipt. Welfare display
 # mirrors only; no second livestock consumption call.
 var hour:int=floori(float(livestock_runtime.livestock.last_game_ms)/3600000.)
 if herd_visible and last_welfare_sync_ms!=hour:
  last_welfare_sync_ms=hour;herd_bindings.sync_visual_inspection()
func write_a30_save()->bool:
 if not is_instance_valid(herd_bindings):return false
 return super.write_a30_save()
func save_and_menu()->void:
 # Candidate has no release menu; avoid leaving to incompatible A100 save.
 if write_a30_save():print("S5 candidate saved")
