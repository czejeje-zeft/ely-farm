extends EstateGeometryA52
const Home=preload("res://estate_homestead_a100_r51_candidate.gd")
func load_scene_model(n:String)->Node3D:
 if n=="home":
  homestead=Home.new();homestead.request_detail=quality>=2;return homestead
 return super.load_scene_model(n)
