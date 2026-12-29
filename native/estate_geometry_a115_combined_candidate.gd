extends "res://estate_geometry_a114_verified_apiary_candidate.gd"
## A114 exact APIARY replacement retained; only R61 home factory overridden.
const HomeR61=preload("res://estate_homestead_a113r2_r61_candidate.gd")
func load_scene_model(n:String)->Node3D:
 if n=="home":
  homestead=HomeR61.new();homestead.request_detail=quality>=2;return homestead
 return super.load_scene_model(n)