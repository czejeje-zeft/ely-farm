extends "res://estate_livestock_s5_candidate.gd"
## Isolated physical utility composition, not release.
const RuntimeS6=preload("res://sim_estate_runtime_s6_candidate.gd")
const Treatment=preload("res://water_treatment_station_s6.gd")
var treatment:Treatment
func create_sim_runtime()->SimRuntime:return RuntimeS6.new()
func a33_path()->String:return "user://elyfarm-s6-utility-candidate.json"
func settings_path()->String:return "user://elyfarm-s6-utility-settings.json"
func control_path()->String:return "user://elyfarm-s6-utility-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 var rect:Array=geometry.plan.zones.tank
 # Actual platform x243..258/z132..146; cistern x245..256/z134..144.
 # Station on its 2m west service strip; wastewater zone remains untouched.
 assert(rect==[243.,132.,15.,14.] or rect==[243,132,15,14])
 treatment=Treatment.new();treatment.name="CleanWaterTreatmentS6";treatment.setup((shared_runtime as RuntimeS6).utility,player)
 treatment.position=geometry.v(244.25,139.2,.25);add_child(treatment)
func write_a30_save()->bool:
 if not is_instance_valid(treatment):return false
 return super.write_a30_save()
