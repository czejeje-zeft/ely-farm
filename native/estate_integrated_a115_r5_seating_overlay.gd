extends "res://estate_integrated_a115_combined_candidate.gd"
## Candidate only, isolated save/settings. A115 S7 source ownership retained.
const SeatingWorld115=preload("res://estate_geometry_a115_r5_seating_overlay.gd")
const SeatingNeedsR5=preload("res://needs_stations_a115_r5_recovery.gd")
func create_geometry()->EstateGeometry:return SeatingWorld115.new()
func create_needs_ui101()->StationsR2:return SeatingNeedsR5.new()
func a33_path()->String:return "user://elyfarm-a115-r5-seating-overlay-save.json"
func settings_path()->String:return "user://elyfarm-a115-r5-seating-overlay-settings.json"
func control_path()->String:return "user://elyfarm-a115-r5-seating-overlay-controls.json"
func write_a30_save()->bool:
 if is_instance_valid(needs_ui) and needs_ui.has_method("seating_blocks_save") and needs_ui.call("seating_blocks_save"):
  print("A115 R5 save blocked: restore dining chair before saving")
  return false
 return super.write_a30_save()
func save_and_menu()->void:
 if write_a30_save():
  save_quality78();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_integrated_a115_r5_seating_overlay.tscn")
