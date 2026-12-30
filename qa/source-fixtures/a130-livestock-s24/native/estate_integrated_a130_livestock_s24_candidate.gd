extends "res://estate_integrated_a124_farm_life_review.gd"
func a33_path()->String:return "user://elyfarm-a130-livestock-s24-review-save.json"
func settings_path()->String:return "user://elyfarm-a130-livestock-s24-review-settings.json"
func control_path()->String:return "user://elyfarm-a130-livestock-s24-review-controls.json"
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a130_livestock_s24_candidate.tscn")
