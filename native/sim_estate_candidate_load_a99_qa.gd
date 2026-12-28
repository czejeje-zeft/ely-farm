extends Node
func _ready()->void:
 var scene=load("res://estate_simulation_director_a99.tscn")
 var menu=load("res://menu_simulation_director_a99.tscn")
 assert(scene is PackedScene and menu is PackedScene)
 for p in [scene,menu]:
  var n:Node=p.instantiate();assert(n.get_script()!=null and n.get_script().can_instantiate());n.free()
 print("A99_CANDIDATE_SCENE_LOAD_PASS")
 get_tree().quit()
