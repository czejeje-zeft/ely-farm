extends Node3D
## Independent room-scale functional specimen (not the unapproved house interior).
var player:EstatePlayer
var door:EstateDoor
var camera:Camera3D
var output_dir:String
var rendered:bool
func _ready()->void:
	rendered=DisplayServer.get_name()!="headless"
	output_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/door-candidate")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#bfc3ba")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e1e2d5");env.ambient_light_energy=.34
	var wn:=WorldEnvironment.new();wn.environment=env;add_child(wn)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-42,-28,0);sun.light_energy=.12;sun.shadow_enabled=true;add_child(sun)
	var wall:=StandardMaterial3D.new();wall.albedo_color=Color("#d7d8ca");wall.roughness=.91
	var floor:=StandardMaterial3D.new();floor.albedo_color=Color("#8c775c");floor.roughness=.82
	if ResourceLoader.exists("res://assets/generated/door-lab/oak_diff.jpg"):
		floor.albedo_texture=load("res://assets/generated/door-lab/oak_diff.jpg");floor.uv1_triplanar=true;floor.uv1_scale=Vector3(.58,.58,.58);floor.albedo_color=Color(.66,.61,.52);floor.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	block(Vector3(6,.16,8),Vector3(0,-.08,0),floor)
	for x in [-1.75,1.75]:block(Vector3(2.55,2.65,.16),Vector3(x,1.325,0),wall)
	block(Vector3(.93,.55,.16),Vector3(0,2.375,0),wall)
	for x in [-3,3]:block(Vector3(.16,2.65,6),Vector3(x,1.325,-1),wall)
	block(Vector3(6,2.65,.16),Vector3(0,1.325,-4),wall)
	block(Vector3(6,.12,8),Vector3(0,2.71,0),wall)
	for x in [-1.75,1.75]:block(Vector3(2.38,.10,.035),Vector3(x,.05,.095),floor)
	# Actual pendant light lends interior depth; no furniture/room design claim.
	for z in [-1.9,1.75]:
		var light:=OmniLight3D.new();light.position=Vector3(0,2.3,z);light.omni_range=4.7;light.light_color=Color("#fff0d9");light.light_energy=.58;light.shadow_enabled=true;add_child(light)
	door=EstateDoor.new();add_child(door)
	player=EstatePlayer.new();player.position=Vector3(0,.10,2.6);player.interaction_enabled=true;add_child(player)
	player.set_orientation(0,-.11)
	camera=Camera3D.new();camera.fov=55;camera.near=.035;add_child(camera)
	call_deferred("run_flow")

func block(size:Vector3,pos:Vector3,mat:Material)->void:
	var body:=StaticBody3D.new();body.position=pos;add_child(body)
	var box:=BoxMesh.new();box.size=size;box.material=mat
	var visual:=MeshInstance3D.new();visual.mesh=box;body.add_child(visual)
	var col:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;col.shape=sh;body.add_child(col)

func picture(name:String,pos:Vector3,target:Vector3)->void:
	if not rendered:return
	camera.global_position=pos;camera.look_at(target);camera.make_current()
	for n in range(10):await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image();assert(im.save_png(output_dir.path_join(name+".png"))==OK)
	player.first_camera.make_current()

func run_flow()->void:
	await picture("closed",Vector3(1.7,1.6,2.8),Vector3(0,1.04,0))
	for tick in range(12):await get_tree().physics_frame
	Input.action_press("forward")
	for tick in range(100):await get_tree().physics_frame
	Input.action_release("forward")
	var blocked_z:=player.position.z
	assert(blocked_z>.29 and blocked_z<.75)
	player.position=Vector3(0,.10,1.6);player.velocity=Vector3.ZERO;player.set_orientation(0,-.10)
	for tick in range(6):await get_tree().physics_frame
	assert(player.focused_interactable==door,"closed door ray")
	Input.action_press("interact")
	for tick in range(2):await get_tree().physics_frame
	Input.action_release("interact")
	for tick in range(65):await get_tree().physics_frame
	assert(door.opened and not door.moving)
	await picture("open",Vector3(1.7,1.6,2.8),Vector3(0,1.02,0))
	await picture("handle",Vector3(.55,1.12,-.93),Vector3(-.45,1.03,-.70))
	Input.action_press("forward")
	for tick in range(90):await get_tree().physics_frame
	Input.action_release("forward")
	var through_z:=player.position.z
	assert(through_z<-.8)
	var saved:Dictionary=JSON.parse_string(JSON.stringify(door.state()))
	player.position=Vector3(0,.10,-.55);player.velocity=Vector3.ZERO
	assert(not door.toggle(player.global_position),"door may not sweep through actor")
	player.position=Vector3(-.49,.10,1.55);player.velocity=Vector3.ZERO;player.set_orientation(0,-.05)
	for tick in range(6):await get_tree().physics_frame
	assert(player.focused_interactable==door,"jamb remains interactive")
	player.queue_interact()
	for tick in range(85):await get_tree().physics_frame
	assert(not door.opened and not door.moving and door.angle==0.0)
	assert(door.restore(saved) and door.opened)
	var result={"closed_blocked_z":blocked_z,"open_passed_z":through_z,"key_E_raycast":true,"button_queue":true,"unsafe_sweep_rejected":true,"state_round_trip":true,"width_m":.9,"height_m":2.1,"rendered":rendered,"note":"Independent native room-scale door specimen, not installed in existing house; avatar remains placeholder."}
	var f:=FileAccess.open(output_dir.path_join("render-flow.json" if rendered else "headless-flow.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close()
	print("ESTATE_DOOR_FLOW_OK ",JSON.stringify(result));get_tree().quit()
