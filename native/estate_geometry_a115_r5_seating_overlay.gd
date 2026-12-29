extends "res://estate_geometry_a115_combined_candidate.gd"
const HomeSeatingR61=preload("res://estate_homestead_a115_r61_seating_overlay.gd")
func load_scene_model(n:String)->Node3D:
 if n=="home":
  homestead=HomeSeatingR61.new();homestead.request_detail=quality>=2;return homestead
 return super.load_scene_model(n)
