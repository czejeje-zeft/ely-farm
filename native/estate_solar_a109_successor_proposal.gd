extends "res://estate_integrated_a107_s7_candidate.gd"
## Source-only illustration of opt-in successor; requires root-approved virtual
## hook patch. Existing A98 build never references these new source scripts.
const Solar109=preload("res://solar_position_a109.gd")
const Director109=preload("res://climate_director_a109_solar_candidate.gd")
func create_climate_director()->ClimateDirector:
 var c:=Director109.new();c.home=home;return c
func a33_path()->String:return "user://elyfarm-a109-solar-candidate.json"
func settings_path()->String:return "user://elyfarm-a109-solar-candidate-settings.json"
func control_path()->String:return "user://elyfarm-a109-solar-candidate-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty():return
 # Same historical adapter and clock object. Decorates its visual sample only.
 simulation_climate.visual_sample_transform=func(s:Dictionary)->Dictionary:return Solar109.decorate(s)
 var s:Dictionary=simulation_climate.sample()
 climate_director.apply_sample();apply_a55_sample(s)
 assert(simulation_climate==climate and lights_a55.clock==climate and climate_director.climate==climate)
