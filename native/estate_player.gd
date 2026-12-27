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
	pov_changed.emit(enabled)

func set_orientation(y:float,p:float)->void:
	yaw=y;pitch=clampf(p,-1.35,1.35)
	rotation.y=yaw;head.rotation.x=pitch

func set_control(enabled:bool)->void:
	control_enabled=enabled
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
			set_focus_interactable(focused_interactable)
