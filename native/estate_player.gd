extends CharacterBody3D
class_name EstatePlayer
signal pause_requested
signal map_requested
signal pov_changed(third:bool)
signal interaction_focus_changed(text:String)
signal interaction_result(text:String)
var head:Node3D
var first_camera:Camera3D
var third_camera:Camera3D
var avatar:Node3D
var yaw:float=0.0
var pitch:float=-0.08
var third_person:bool=false
var control_enabled:bool=true
var mobile_run:bool=false
var touch_move_id:int=-1
var touch_look_id:int=-1
var touch_origin:=Vector2.ZERO
var touch_move:=Vector2.ZERO
var interaction_enabled:bool=false
var focused_interactable:EstateInteractable
var last_prompt:String=""
var pending_interact:bool=false
var human_candidate:bool=false
var human_model:Node3D
var human_animator:AnimationPlayer
var motion_state:String="Idle"
var action_remaining:float=0.0
var motion_transitions:Array[String]=[]
var inventory:EstateInventory
var equip_attachment:BoneAttachment3D
var equipped_model:Node3D
var first_equipped_model:Node3D
var pending_inventory_action:String=""
var last_equipped_id:String=""
signal inventory_updated



func _ready()->void:
	name="Player"
	add_to_group("estate_player")
	collision_layer=2;collision_mask=1
	var col:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.30;capsule.height=1.80
	col.shape=capsule;col.position.y=.90
	add_child(col)
	head=Node3D.new();head.position.y=1.68
	add_child(head)
	first_camera=Camera3D.new()
	first_camera.fov=72;first_camera.near=.05;first_camera.far=1000
	head.add_child(first_camera)
	var spring:=SpringArm3D.new()
	spring.spring_length=3.8;spring.margin=.15;spring.collision_mask=1
	spring.add_excluded_object(get_rid())
	head.add_child(spring)
	third_camera=Camera3D.new()
	third_camera.fov=70;third_camera.near=.05;third_camera.far=1000
	spring.add_child(third_camera)
	avatar=Node3D.new()
	var body:=MeshInstance3D.new()
	var mesh:=CapsuleMesh.new();mesh.height=1.1;mesh.radius=.24
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#536a58")
	body.mesh=mesh;body.material_override=mat;body.position.y=.78
	avatar.add_child(body)
	var face:=MeshInstance3D.new()
	var face_mesh:=SphereMesh.new();face_mesh.radius=.17;face_mesh.height=.34
	var face_mat:=StandardMaterial3D.new();face_mat.albedo_color=Color("#b18d6b")
	face.mesh=face_mesh;face.material_override=face_mat;face.position.y=1.52
	avatar.add_child(face);add_child(avatar)
	if "--avatar-qa" in OS.get_cmdline_user_args() or "--avatar-play" in OS.get_cmdline_user_args() or "--avatar-smoke" in OS.get_cmdline_user_args() or "--equip-smoke" in OS.get_cmdline_user_args() or "--equip-qa" in OS.get_cmdline_user_args() or "--equip-play" in OS.get_cmdline_user_args() or "--inventory-qa" in OS.get_cmdline_user_args() or "--inventory-smoke" in OS.get_cmdline_user_args() or "--inventory-play" in OS.get_cmdline_user_args():
		setup_human_candidate(body,face)
	_setup_input()
	set_pov(false)

func _setup_input()->void:
	for a in [["forward",KEY_W],["back",KEY_S],["left",KEY_A],["right",KEY_D],["run",KEY_SHIFT],["jump",KEY_SPACE],["interact",KEY_E]]:
		var action:StringName=a[0]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event:=InputEventKey.new()
			event.physical_keycode=a[1]
			InputMap.action_add_event(action,event)

func set_pov(enabled:bool)->void:
	third_person=enabled
	avatar.visible=enabled
	if enabled:third_camera.make_current()
	else:first_camera.make_current()
	if is_instance_valid(first_equipped_model):first_equipped_model.visible=not enabled
	pov_changed.emit(enabled)

func set_orientation(y:float,p:float)->void:
	yaw=y;pitch=clampf(p,-1.35,1.35)
	rotation.y=yaw;head.rotation.x=pitch

func set_control(enabled:bool)->void:
	control_enabled=enabled
	if is_instance_valid(human_animator):human_animator.active=enabled
	touch_move_id=-1;touch_look_id=-1;touch_move=Vector2.ZERO
	if not enabled:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		set_focus_interactable(null);pending_interact=false

func look(delta:Vector2)->void:
	set_orientation(yaw-delta.x*.003*GameState.sensitivity,pitch-delta.y*.003*GameState.sensitivity)

func _unhandled_input(event:InputEvent)->void:
	if not control_enabled:return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:pause_requested.emit()
			KEY_V:set_pov(not third_person)
			KEY_M:map_requested.emit()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not OS.has_feature("mobile"):
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		look(event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x<get_viewport().get_visible_rect().size.x*.48 and touch_move_id==-1:
				touch_move_id=event.index;touch_origin=event.position;touch_move=Vector2.ZERO
			elif touch_look_id==-1:touch_look_id=event.index
		else:
			if event.index==touch_move_id:touch_move_id=-1;touch_move=Vector2.ZERO
			if event.index==touch_look_id:touch_look_id=-1
	elif event is InputEventScreenDrag:
		if event.index==touch_move_id:touch_move=((event.position-touch_origin)/82.0).limit_length(1.0)
		elif event.index==touch_look_id:look(event.relative*.85)

func _physics_process(delta:float)->void:
	if not control_enabled:return
	var inputs:=Input.get_vector("left","right","forward","back")
	if touch_move.length()>.08:inputs=touch_move
	var move:=transform.basis*Vector3(inputs.x,0,inputs.y)
	var run:=Input.is_action_pressed("run") or mobile_run
	var speed:=5.1 if run else 2.4
	if human_candidate:speed=3.4 if run else 1.45
	var target:=move*speed
	velocity.x=move_toward(velocity.x,target.x,delta*22.0)
	velocity.z=move_toward(velocity.z,target.z,delta*22.0)
	if is_on_floor():
		velocity.y=4.1 if Input.is_action_just_pressed("jump") else -.15
	else:velocity.y-=9.81*delta
	move_and_slide()
	# The estate boundary, approach road, and river bank are walkable; water is not.
	position.x=clampf(position.x,-205,224.5)
	position.z=clampf(position.z,-130,130)
	if interaction_enabled:update_interaction()
	if human_candidate:update_human_motion(delta)
	if inventory!=null:update_inventory_actions()
	if position.y < -5:
		position=Vector3(202,0.35,-2);velocity=Vector3.ZERO


func queue_interact()->void:
	if control_enabled:pending_interact=true

func hit_interactable()->EstateInteractable:
	if not interaction_enabled:return null
	var origin:=head.global_position
	var dir:Vector3=-head.global_transform.basis.z.normalized()
	var query:=PhysicsRayQueryParameters3D.create(origin,origin+dir*3.8,1,[get_rid()])
	query.collide_with_areas=false
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():return null
	var obj:Node=hit.get("collider")
	if not is_instance_valid(obj) or not obj.is_in_group("estate_interactable"):return null
	return obj.get_parent() as EstateInteractable

func set_focus_interactable(target:EstateInteractable)->void:
	focused_interactable=target
	var prompt:String=target.prompt() if is_instance_valid(target) else ""
	if prompt!=last_prompt:
		last_prompt=prompt;interaction_focus_changed.emit(prompt)

func update_interaction()->void:
	set_focus_interactable(hit_interactable())
	if pending_interact or Input.is_action_just_pressed("interact"):
		pending_interact=false
		if is_instance_valid(focused_interactable):
			if not focused_interactable.toggle(global_position):
				interaction_result.emit(focused_interactable.last_message)
			elif human_candidate:play_human_action(focused_interactable.interaction_animation())
			set_focus_interactable(focused_interactable)


func setup_human_candidate(body:MeshInstance3D,face:MeshInstance3D)->void:
	# Optional source candidate only; never silently replace the accepted build.
	var path:String="res://assets/generated/human-candidates/farmer-adult-asian-animated.glb"
	if not ResourceLoader.exists(path):return
	var scene:=load(path) as PackedScene
	if not scene:return
	human_model=scene.instantiate() as Node3D
	avatar.add_child(human_model)
	var players:=human_model.find_children("*","AnimationPlayer",true,false)
	if players.size()!=1:
		human_model.queue_free();return
	human_animator=players[0] as AnimationPlayer
	for label in ["Idle","Walk","Jog","Interact","Pickup"]:
		assert(human_animator.has_animation(label))
		human_animator.get_animation(label).loop_mode=Animation.LOOP_LINEAR if label in ["Idle","Walk","Jog"] else Animation.LOOP_NONE
	body.hide();face.hide()
	human_candidate=true
	human_animator.play("Idle")
	motion_transitions.append("Idle")
	print("HUMAN_CONTROLLER_READY")

func play_human_action(label:String)->void:
	if not is_instance_valid(human_animator) or not human_animator.has_animation(label):return
	human_animator.speed_scale=1
	motion_state=label;motion_transitions.append(label)
	action_remaining=human_animator.get_animation(label).length
	human_animator.play(label,.14)

func update_human_motion(delta:float)->void:
	var actual:=get_real_velocity()
	var planar:=Vector3(actual.x,0,actual.z)
	var speed:=planar.length()
	var desired:String="Idle"
	if action_remaining>0.0:
		action_remaining=maxf(action_remaining-delta,0.0)
		if speed<.22 and action_remaining>0.0:
			human_model.rotation.y=lerp_angle(human_model.rotation.y,0.0,minf(delta*12,1.0))
			return
		action_remaining=0.0
	if speed>.12 and is_on_floor():
		desired="Jog" if speed>1.93 else "Walk"
		var local:=global_transform.basis.inverse()*planar
		var angle:=atan2(-local.x,-local.z)
		human_model.rotation.y=lerp_angle(human_model.rotation.y,angle,minf(delta*14,1.0))
	elif not is_on_floor():
		# No jump clip accepted yet; no false claim of full airborne animation.
		desired="Idle"
	# Real displacement drives playback, not wish velocity: blocked player idles.
	var ratio:float=1.0
	if desired=="Walk":ratio=clampf(speed/1.45,.6,1.45)
	elif desired=="Jog":ratio=clampf(speed/3.4,.65,1.3)
	human_animator.speed_scale=ratio
	if motion_state!=desired:
		motion_state=desired
		motion_transitions.append(desired)
		if motion_transitions.size()>100:motion_transitions.pop_front()
		human_animator.play(desired,.17)


func configure_inventory(inv:EstateInventory)->void:
	assert(human_candidate,"inventory candidate requires verified rig")
	inventory=inv
	inventory.changed.connect(sync_equipped_visual)
	for a in [["equip_toggle",KEY_Q],["drop_equipped",KEY_G],["equip_next",KEY_R]]:
		var action:StringName=a[0]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event:=InputEventKey.new();event.physical_keycode=a[1];InputMap.action_add_event(action,event)
	var rigs:=human_model.find_children("*","Skeleton3D",true,false)
	assert(rigs.size()==1)
	var rig:=rigs[0] as Skeleton3D
	assert(rig.find_bone("wrist.R")>=0)
	equip_attachment=BoneAttachment3D.new();equip_attachment.bone_name="wrist.R";rig.add_child(equip_attachment)
	sync_equipped_visual()

func queue_inventory_action(action:String)->void:
	if control_enabled and action in ["equip_toggle","drop_equipped","equip_next"]:pending_inventory_action=action

func update_inventory_actions()->void:
	var action:=pending_inventory_action;pending_inventory_action=""
	for a in ["equip_toggle","drop_equipped","equip_next"]:
		if Input.is_action_just_pressed(a):action=a
	match action:
		"equip_toggle":
			if not inventory.equipped.is_empty():inventory.unequip()
			elif not inventory.slots().is_empty():inventory.equip(inventory.slots()[0])
		"equip_next":
			var slots:=inventory.slots()
			if not slots.is_empty():
				var next:=posmod(slots.find(inventory.equipped)+1,slots.size())
				inventory.equip(slots[next])
		"drop_equipped":
			if not inventory.equipped.is_empty():
				var ahead:=global_position-global_transform.basis.z*.90
				var query:=PhysicsRayQueryParameters3D.create(ahead+Vector3.UP*.8,ahead+Vector3.DOWN*1.6,1,[get_rid()])
				var hit:=get_world_3d().direct_space_state.intersect_ray(query)
				if not hit.is_empty() and (hit["normal"] as Vector3).dot(Vector3.UP)>.6:
					inventory.drop(inventory.equipped,hit["position"]+Vector3.UP*.015)

func sync_equipped_visual()->void:
	if inventory==null:return
	var id:=inventory.equipped
	if id==last_equipped_id:
		inventory_updated.emit();return
	last_equipped_id=id
	if is_instance_valid(equipped_model):equipped_model.queue_free();equipped_model=null
	if is_instance_valid(first_equipped_model):first_equipped_model.queue_free();first_equipped_model=null
	if id!="":
		var kind:String=inventory.items[id]["kind"]
		var scene:=load("res://assets/generated/tools-a13/"+kind+"-mid.glb") as PackedScene
		assert(scene!=null)
		# Tool source handle anchor. This follows the actual wrist pose; finger
		# grip and hand IK are still not accepted and are not simulated here.
		var grip:Vector3=Vector3.ZERO
		if kind=="watering_can_metal_01":grip=Vector3(0,.087,-.164)
		elif kind=="wooden_bucket_01":grip=Vector3(0,.53,0)
		elif kind=="rusted_spade_01":grip=Vector3(0,.50,0)
		equipped_model=scene.instantiate() as Node3D;equip_attachment.add_child(equipped_model)
		# Calibrate the grip upright in the current idle pose. Subsequent
		# motion follows the wrist via the real attachment, not a floating prop.
		var desired_basis:=global_transform.basis.orthonormalized()*Basis(Vector3.UP,PI if kind=="watering_can_metal_01" else 0)
		var rot:=equip_attachment.global_transform.basis.orthonormalized().inverse()*desired_basis
		equipped_model.transform=Transform3D(rot,Vector3(0,.065,0)-rot*grip)
		first_equipped_model=scene.instantiate() as Node3D;first_camera.add_child(first_equipped_model)
		var first_rot:=Basis(Vector3.UP,PI*.85 if kind=="watering_can_metal_01" else 0.0)
		first_equipped_model.transform=Transform3D(first_rot,Vector3(.32,-.23,-.88)-first_rot*grip)
		first_equipped_model.visible=not third_person
	inventory_updated.emit()
