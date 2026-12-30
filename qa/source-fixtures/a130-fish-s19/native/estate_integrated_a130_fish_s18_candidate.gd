extends "res://estate_integrated_a124_farm_life_review.gd"
var fish_feed_s18:FishFeedWorldBindingS18
func a33_path()->String:return "user://elyfarm-a130-fish-s18-review-save.json"
func settings_path()->String:return "user://elyfarm-a130-fish-s18-review-settings.json"
func control_path()->String:return "user://elyfarm-a130-fish-s18-review-controls.json"
func _ready()->void:
 await super._ready()
 if not simulation_fault.is_empty() or not source_ready12:return
 var x:=FishFeedWorldBindingS18.new()
 if not x.install(shared_runtime.director.goods,simulation_climate.clock,fish_school,fish_feeders,Callable(self,"fish_input_s18")):
  simulation_fault="S18 canonical fish feed source rejection";player.set_control(false);push_error(simulation_fault);return
 fish_feed_s18=x
func fish_input_s18()->bool:
 return fish_feed_s18!=null and simulation_fault.is_empty() and is_instance_valid(player) and player.input_available() and not active_car() and not active_bike() and not tractor.has_driver()
func write_a30_save()->bool:
 return fish_feed_s18!=null and fish_feed_s18.save_safe() and super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a130_fish_s18_candidate.tscn")
