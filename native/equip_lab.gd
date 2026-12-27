extends Node3D
## Independent native item interaction lab with actual rig, collision and inputs.
var player:EstatePlayer
var inventory:=EstateInventory.new()
var can_item:EstatePickup
var bucket_item:EstatePickup
var camera:Camera3D
var output_dir:String
var rendered:bool
var info:Label
func _ready()->void:
	rendered=DisplayServer.get_name()!="headless"
	output_dir=ProjectSettings.globalize_path("res://../qa/quality/M1/equip-candidate")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#8fa8a4")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e0e7df");env.ambient_light_energy=.55;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	var w:=WorldEnvironment.new();w.environment=env;add_child(w)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-52,-27,0);sun.light_energy=.48;sun.shadow_enabled=true;add_child(sun)
	var floor:=StandardMaterial3D.new();floor.albedo_texture=load("res://assets/generated/house-materials/wood_floor_deck/diffuse.jpg")
	floor.normal_enabled=true;floor.normal_texture=load("res://assets/generated/house-materials/wood_floor_deck/nor_gl.jpg");floor.normal_scale=.3;floor.roughness=.9;floor.uv1_triplanar=true;floor.uv1_scale=Vector3.ONE*.75;floor.albedo_color=Color("#a9a194")
	var bench:=floor.duplicate() as StandardMaterial3D;bench.albedo_color=Color("#a08970")
	block(Vector3(7,.18,7),Vector3(0,-.09,0),floor)
	block(Vector3(1.7,.08,.66),Vector3(0,.79,-1.1),bench)
	for x in [-.72,.72]:
		for z in [-1.33,-.87]:block(Vector3(.09,.75,.09),Vector3(x,.375,z),bench)
	can_item=spawn("01-can","watering_can_metal_01",Vector3(-.35,.835,-1.10))
	bucket_item=spawn("02-bucket","wooden_bucket_01",Vector3(.42,.835,-1.10))
	player=EstatePlayer.new();player.position=Vector3(-.35,.08,1.10);player.interaction_enabled=true;add_child(player)
	assert(player.human_candidate,"Run lab with --equip-smoke / --equip-qa / --equip-play")
	player.configure_inventory(inventory);player.surface_override="wood"
	player.set_orientation(0,-.32)
	camera=Camera3D.new();camera.fov=53;camera.near=.025;add_child(camera)
	var hud:=CanvasLayer.new();add_child(hud)
	var row:=HBoxContainer.new();row.position=Vector2(10,10);hud.add_child(row)
	info=Label.new();info.custom_minimum_size=Vector2(370,72);row.add_child(info)
	for action in [["Pick up","interact"],["Equip Q","equip_toggle"],["Next R","equip_next"],["Drop G","drop_equipped"]]:
		var button:=Button.new();button.text=action[0];button.custom_minimum_size=Vector2(100,54)
		var key:String=action[1]
		button.pressed.connect(func():
			if key=="interact":player.queue_interact()
			else:player.queue_inventory_action(key)
		)
		row.add_child(button)
	player.inventory_updated.connect(update_hud);update_hud()
	player.set_pov(true)
	if "--equip-play" not in OS.get_cmdline_user_args():call_deferred("run_flow")

func block(size:Vector3,pos:Vector3,material:Material)->void:
	var b:=StaticBody3D.new();b.position=pos;add_child(b)
	var mesh:=BoxMesh.new();mesh.size=size;mesh.material=material
	var mi:=MeshInstance3D.new();mi.mesh=mesh;b.add_child(mi)
	var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;c.shape=shape;b.add_child(c)

func spawn(id:String,kind:String,pos:Vector3)->EstatePickup:
	var item:=EstatePickup.new();item.setup(inventory,id,kind,pos);add_child(item);return item

func update_hud()->void:
	if not info:return
	info.text="INVENTORY "+str(inventory.slots().size())+" / 8\nHeld: "+(inventory.equipped if inventory.equipped!="" else "none")+"\nE pick up | Q equip | R next | G drop | V POV"

func picture(name:String,pos:Vector3,target:Vector3)->void:
	if not rendered:return
	camera.global_position=pos;camera.look_at(target);camera.make_current()
	for i in range(8):await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	assert(im.save_png(output_dir.path_join(name+".png"))==OK)
	player.set_pov(player.third_person)

func press(action:String,frames:int=2)->void:
	Input.action_press(action)
	for i in range(frames):await get_tree().physics_frame
	Input.action_release(action)
	for i in range(3):await get_tree().physics_frame

func run_flow()->void:
	for i in range(12):await get_tree().physics_frame
	# Real world pickup item target through the same E raycast as gates.
	assert(player.focused_interactable==can_item,"watering can not ray-targeted")
	await picture("table-before",Vector3(1.9,1.55,1.9),Vector3(0,1.0,-.6))
	await press("interact")
	assert(inventory.slots()==["01-can"] and not can_item.mesh_model.visible and player.motion_state=="Pickup")
	assert(not inventory.pickup("01-can",player.global_position),"duplicate ownership blocked")
	for i in range(65):await get_tree().physics_frame
	await press("equip_toggle")
	assert(inventory.equipped=="01-can" and player.equipped_model.get_parent()==player.equip_attachment)
	assert(player.equip_attachment.bone_name=="wrist.R")
	await picture("equipped-third",Vector3(1.35,1.18,-1.5),Vector3(player.global_position.x,1.0,player.global_position.z))
	await picture("grip-detail",Vector3(1.1,.95,.30),player.equipped_model.global_position+Vector3.UP*.08)
	player.set_pov(false);assert(player.first_view_root.visible and not player.avatar.visible and is_instance_valid(player.first_arm_model))
	if rendered:
		for i in range(8):await RenderingServer.frame_post_draw
		assert(get_viewport().get_texture().get_image().save_png(output_dir.path_join("equipped-first.png"))==OK)
	player.set_pov(true)
	var before:=player.equipped_model.global_position
	# Move player using ordinary input; the mesh must follow actual wrist.
	player.set_orientation(PI*.5,-.15)
	await press("forward",32)
	var after:=player.equipped_model.global_position
	assert(after.distance_to(before)>.35 and player.equipped_model.get_parent()==player.equip_attachment)
	# Unequip using exact button queue path, then pick up second item.
	player.queue_inventory_action("equip_toggle")
	for i in range(4):await get_tree().physics_frame
	assert(inventory.equipped=="" and inventory.slots()==["01-can"])
	player.position=Vector3(.42,.08,1.1);player.velocity=Vector3.ZERO;player.set_orientation(0,-.28)
	for i in range(8):await get_tree().physics_frame
	assert(player.focused_interactable==bucket_item,"bucket ray")
	player.queue_interact()
	for i in range(4):await get_tree().physics_frame
	assert(inventory.slots()==["01-can","02-bucket"])
	for i in range(52):await get_tree().physics_frame
	player.queue_inventory_action("equip_toggle")
	for i in range(3):await get_tree().physics_frame
	assert(inventory.equipped=="01-can")
	await press("equip_next")
	assert(inventory.equipped=="02-bucket")
	await picture("bucket-equipped",Vector3(1.8,1.05,-1.3),Vector3(player.position.x,.92,player.position.z))
	var saved:Dictionary=JSON.parse_string(JSON.stringify(inventory.state()))
	var invalid:Dictionary=saved.duplicate(true);invalid["equipped"]="foreign"
	assert(not inventory.restore(invalid),"corrupt selection accepted")
	# Drop uses real ground ray, exact single physical model is restored.
	player.position=Vector3(1.5,.08,1.0);player.velocity=Vector3.ZERO;player.set_orientation(0,0)
	for i in range(5):await get_tree().physics_frame
	await press("drop_equipped")
	assert(inventory.equipped=="" and inventory.slots()==["01-can"] and bucket_item.mesh_model.visible)
	assert(inventory.world_position("02-bucket").y<.10)
	await picture("dropped-bucket",Vector3(2.5,1.36,2.45),inventory.world_position("02-bucket")+Vector3.UP*.18)
	assert(inventory.restore(saved) and inventory.equipped=="02-bucket" and not bucket_item.mesh_model.visible)
	assert(is_instance_valid(player.sfx) and player.sfx.available)
	assert(int(player.sfx.event_counts.get("wood",0))>=1,"actual movement footsteps absent")
	assert(int(player.sfx.event_counts.get("metal",0))>=3,"actual tool event audio absent")
	var route_audio:=player.sfx.evidence()
	var spatial_audio:Dictionary={}
	if rendered:
		# Let route sound finish, compare the same positioned sound class near
		# listener vs beyond the actual emitter max distance.
		await get_tree().create_timer(.5).timeout
		player.sfx.reset_capture()
		var listener:=get_viewport().get_camera_3d()
		player.sfx.play_at("gate",listener.global_position-listener.global_transform.basis.z*1.25,-8)
		await get_tree().create_timer(.55).timeout
		var near:=player.sfx.evidence()
		player.sfx.reset_capture()
		player.sfx.play_at("gate",listener.global_position+Vector3.RIGHT*40,-8)
		await get_tree().create_timer(.55).timeout
		var far:=player.sfx.evidence()
		assert(near["captured_frames"]>0 and near["peak_dbfs"]>-55,"native audio bus silent")
		assert(near["rms_dbfs"]>far["rms_dbfs"]+12,"positional attenuation not proven")
		spatial_audio={"near":near,"far":far}
	var result:Dictionary={"E_raycast_pickup":true,"duplicate_rejected":true,"Q_equip":true,"bone":"wrist.R","held_motion_delta_m":after.distance_to(before),"POV_visibility":true,"real_source_viewmodel_arm":true,"touch_button_queue":true,"next_item":true,"G_drop_ground_ray":true,"invalid_save_rejected":true,"roundtrip":true,"known_items":inventory.items.size(),"owned_items":inventory.slots(),"rendered":rendered,"route_audio":route_audio,"spatial_audio":spatial_audio,"limitations":"Isolated candidate; wrist attachment and actual source posed first-person right arm, no live finger IK or full first-person hand animation, pickup animation not grip synchronized, no farm water use yet."}
	var f:=FileAccess.open(output_dir.path_join("native-flow.json" if rendered else "headless-flow.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"\t"));f.close()
	print("EQUIP_FLOW_OK ",JSON.stringify(result));get_tree().quit()
