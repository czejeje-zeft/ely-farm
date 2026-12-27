extends SceneTree
const Gate=preload("res://estate_gate.gd")
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var instance:=Node3D.new();root.add_child(instance)
	var gate:=Gate.new();instance.add_child(gate)
	assert(gate.leaf_a.get_child_count()>0 and gate.leaf_b.get_child_count()>0)
	assert(gate.swing==0.0 and not gate.target_open)
	assert(gate.toggle(Vector3(-3,0,0)))
	for i in range(90):await physics_frame
	assert(not gate.moving and gate.target_open)
	assert(is_equal_approx(gate.leaf_a.rotation.y,PI*.5) and is_equal_approx(gate.leaf_b.rotation.y,-PI*.5))
	assert(not gate.toggle(Vector3(2,0,0)), "unsafe closing allowed")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(gate.state()))
	assert(gate.toggle(Vector3(-3,0,0)))
	for i in range(90):await physics_frame
	assert(not gate.moving and not gate.target_open and gate.swing==0.0)
	assert(gate.restore(saved))
	assert(gate.target_open and is_equal_approx(gate.swing,PI*.5))
	print("ESTATE_GATE_COMPONENT_TEST_OK hinge collision nodes, open close, safety, saved-state restore")
	quit()
