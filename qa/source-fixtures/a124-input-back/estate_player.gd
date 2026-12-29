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
var application_focused:bool=true
var application_paused:bool=false
var input_epoch:int=0
var raw_edge_block_until_physics:int=-1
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
var human_source_path:String=""
var walk_motion_reference:float=1.45
var jog_motion_reference:float=3.4
var max_walk_animation_rate:float=1.45
var human_model:Node3D
var human_animator:AnimationPlayer
var motion_state:String="Idle"
var action_remaining:float=0.0
var motion_transitions:Array[String]=[]
var inventory:EstateInventory
var equip_attachment:BoneAttachment3D
var equipped_model:Node3D
var first_equipped_model:Node3D
var first_arm_model:Node3D
var first_view_root:Node3D
var arm_motion_phase:float=0.0
var pending_inventory_action:String=""
var last_equipped_id:String=""
signal inventory_updated
var sfx:EstateSFX
var surface_resolver:Callable
var surface_override:String="dirt"
var step_distance:float=0.0
var small_step_count:int=0
var left_step:bool=false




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
	for flag in OS.get_cmdline_user_args():
		if flag in ["--inventory-play","--inventory-qa","--inventory-smoke","--equip-qa","--equip-smoke","--equip-play","--audio-qa","--audio-smoke"]:
			sfx=EstateSFX.new();add_child(sfx);break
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
	if is_instance_valid(first_view_root):first_view_root.visible=not enabled
	elif is_instance_valid(first_equipped_model):first_equipped_model.visible=not enabled
	pov_changed.emit(enabled)

func set_orientation(y:float,p:float)->void:
	yaw=y;pitch=clampf(p,-1.35,1.35)
	rotation.y=yaw;head.rotation.x=pitch

func application_input_available()->bool:
	return application_focused and not application_paused

func input_available()->bool:
	return control_enabled and application_input_available()

func raw_input_edge_available()->bool:
	return Engine.get_physics_frames()>raw_edge_block_until_physics

func clear_transient_input(release_actions:bool=false)->void:
	input_epoch+=1
	touch_move_id=-1;touch_look_id=-1;touch_origin=Vector2.ZERO;touch_move=Vector2.ZERO
	pending_interact=false;pending_inventory_action=""
	if release_actions:
		# Godot can retain is_action_just_pressed for a released action until
		# the next physics tick. Suppress only raw edges, not fresh queued UI actions.
		raw_edge_block_until_physics=Engine.get_physics_frames()+1
		for action in ["forward","back","left","right","run","jump","interact","equip_toggle","equip_next","drop_equipped","vehicle_view","vehicle_engine","estate_map_a89"]:
			if InputMap.has_action(action):Input.action_release(action)

func _notification(what:int)->void:
	var prior:=application_input_available()
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:application_focused=false
		NOTIFICATION_APPLICATION_FOCUS_IN:application_focused=true
		NOTIFICATION_APPLICATION_PAUSED:application_paused=true
		NOTIFICATION_APPLICATION_RESUMED:application_paused=false
		_:return
	# Neither notification alone can enable input while the other blocks it.
	# Do not alter control_enabled, vehicles, simulation clock or open modals.
	if not application_input_available() or prior!=application_input_available():
		clear_transient_input(true)
		velocity.x=0.;velocity.z=0.
		set_focus_interactable(null)

func set_control(enabled:bool)->void:
	var changed:=control_enabled!=enabled
	control_enabled=enabled
	if is_instance_valid(human_animator):human_animator.active=enabled
	clear_transient_input(changed)
	if not enabled:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		set_focus_interactable(null)

func look(delta:Vector2)->void:
	set_orientation(yaw-delta.x*.003*GameState.sensitivity,pitch-delta.y*.003*GameState.sensitivity)

func _unhandled_input(event:InputEvent)->void:
	if not input_available():return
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
	if not input_available():return
	var inputs:=Input.get_vector("left","right","forward","back")
	if touch_move.length()>.08:inputs=touch_move
	var move:=transform.basis*Vector3(inputs.x,0,inputs.y)
	var run:=Input.is_action_pressed("run") or mobile_run
	var speed:=5.1 if run else 2.4
	if human_candidate:speed=3.4 if run else 1.45
	var target:=move*speed
	velocity.x=move_toward(velocity.x,target.x,delta*22.0)
	velocity.z=move_toward(velocity.z,target.z,delta*22.0)
	var grounded_before:=is_on_floor()
	var jumping:=raw_input_edge_available() and Input.is_action_just_pressed("jump")
	if grounded_before:
		velocity.y=4.1 if jumping else -.15
	else:velocity.y-=9.81*delta
	var start_position:=global_position
	var wanted:=Vector3(velocity.x,0.,velocity.z)*delta
	move_and_slide()
	if not jumping and (grounded_before or is_on_floor()) and wanted.length()>.003:
		var actual:=global_position-start_position;actual.y=0.
		if actual.dot(wanted.normalized())<wanted.length()*.45:
			try_small_step(wanted-actual)
	# The estate boundary, approach road, and river bank are walkable; water is not.
	position.x=clampf(position.x,-205,224.5)
	position.z=clampf(position.z,-130,130)
	if interaction_enabled:update_interaction()
	if human_candidate:update_human_motion(delta)
	if inventory!=null:update_inventory_actions()
	if is_instance_valid(first_view_root):update_first_person_view(delta)
	if is_instance_valid(sfx):update_step_audio(delta)
	if position.y < -5:
		position=Vector3(202,0.35,-2);velocity=Vector3.ZERO


# Real swept collision step-up: only traverse <=10 cm obstacles with a clear
# upward sweep, clear forward sweep, and a walkable floor under the new capsule.
# No teleport through walls, no step during jump or airborne falling.
func try_small_step(horizontal:Vector3)->void:
	horizontal.y=0.
	if horizontal.length()<.002:return
	var origin:=global_transform
	var lift:=Vector3.UP*.115
	if test_move(origin,lift):return
	var raised:=origin;raised.origin+=lift
	if test_move(raised,horizontal):return
	raised.origin+=horizontal
	var floor_hit:=KinematicCollision3D.new()
	if not test_move(raised,Vector3.DOWN*.167,floor_hit,.001,false):return
	if floor_hit.get_normal().y<cos(floor_max_angle):return
	var target_y:float=raised.origin.y+floor_hit.get_travel().y
	var rise:float=target_y-origin.origin.y
	if rise<-.025 or rise>.105:return
	raised.origin.y=target_y;global_transform=raised;velocity.y=-.15;small_step_count+=1


func queue_interact()->void:
	if input_available():pending_interact=true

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
	if not input_available():return
	set_focus_interactable(hit_interactable())
	if pending_interact or (raw_input_edge_available() and Input.is_action_just_pressed("interact")):
		pending_interact=false
		var target:=focused_interactable
		if is_instance_valid(target):
			if not target.toggle(global_position):
				interaction_result.emit(target.last_message)
			else:
				# Mounting can disable control and clear focus inside toggle().
				if control_enabled and human_candidate:play_human_action(target.interaction_animation())
				if is_instance_valid(sfx):sfx.play_at(target.interaction_audio(),target.global_position+Vector3.UP*.30,-12)
			if control_enabled:set_focus_interactable(target)


func setup_human_candidate(body:MeshInstance3D,face:MeshInstance3D,path:String="res://assets/generated/human-candidates/farmer-adult-asian-animated.glb")->void:
	# Optional source candidate only; never silently replace the accepted build.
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
	human_candidate=true;human_source_path=path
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
	if desired=="Walk":ratio=clampf(speed/walk_motion_reference,.6,max_walk_animation_rate)
	elif desired=="Jog":ratio=clampf(speed/jog_motion_reference,.62,1.3)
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
	if input_available() and action in ["equip_toggle","drop_equipped","equip_next"]:pending_inventory_action=action

func update_inventory_actions()->void:
	if not input_available():return
	var action:=pending_inventory_action;pending_inventory_action=""
	for a in ["equip_toggle","drop_equipped","equip_next"]:
		if raw_input_edge_available() and Input.is_action_just_pressed(a):action=a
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
					if inventory.drop(inventory.equipped,hit["position"]+Vector3.UP*.015):
						if is_instance_valid(sfx):sfx.play_at("metal",hit["position"]+Vector3.UP*.12,-12)

func sync_equipped_visual()->void:
	if inventory==null:return
	var id:=inventory.equipped
	if id==last_equipped_id:
		inventory_updated.emit();return
	last_equipped_id=id
	if is_instance_valid(equipped_model):equipped_model.queue_free();equipped_model=null
	if is_instance_valid(first_view_root):
		first_view_root.queue_free();first_view_root=null;first_equipped_model=null;first_arm_model=null
	elif is_instance_valid(first_equipped_model):first_equipped_model.queue_free();first_equipped_model=null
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
		first_view_root=Node3D.new();first_camera.add_child(first_view_root)
		first_view_root.position=Vector3(.32,-.23,-.88)
		var arm_path:String="res://assets/generated/human-candidates/farmer-first-person-right-arm.glb"
		if ResourceLoader.exists(arm_path):
			var arm_scene:=load(arm_path) as PackedScene
			first_arm_model=arm_scene.instantiate() as Node3D;first_view_root.add_child(first_arm_model)
			for n in first_arm_model.find_children("*","MeshInstance3D",true,false):
				var mi:=n as MeshInstance3D;mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for i in range(mi.mesh.get_surface_count()):
					var mat:=mi.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
					if mat and "Human skin" in mat.resource_name:
						mat.albedo_color=Color(.72,.63,.53);mat.roughness=.59;mat.metallic_specular=.18
						mi.set_surface_override_material(i,mat)
		first_equipped_model=scene.instantiate() as Node3D;first_view_root.add_child(first_equipped_model)
		for n in first_equipped_model.find_children("*","MeshInstance3D",true,false):
			(n as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var first_rot:=Basis(Vector3.UP,PI*.85 if kind=="watering_can_metal_01" else 0.0)
		first_equipped_model.transform=Transform3D(first_rot,-(first_rot*grip))
		first_view_root.visible=not third_person
		if is_instance_valid(sfx):sfx.play_at("metal",equip_attachment.global_position,-17)
	inventory_updated.emit()


func update_first_person_view(delta:float)->void:
	# Camera-local real source hand and tool move together; amplitude is driven
	# by actual horizontal locomotion. No separate duplicate ownership.
	var v:=get_real_velocity()
	var speed:=Vector2(v.x,v.z).length()
	arm_motion_phase+=delta*(4.0+speed*2.4)
	var amount:=clampf(speed/3.4,0.0,1.0)
	first_view_root.position=Vector3(.32,-.23,-.88)+Vector3(sin(arm_motion_phase)*.016,cos(arm_motion_phase*2.0)*.013,sin(arm_motion_phase)*.009)*amount
	first_view_root.rotation.z=sin(arm_motion_phase)*.035*amount


func update_step_audio(delta:float)->void:
	var real:=get_real_velocity()
	var speed:=Vector2(real.x,real.z).length()
	if not is_on_floor() or speed<.12:
		step_distance=0.0;return
	step_distance+=speed*delta
	# Distance-based cadence follows actual collision-resolved translation.
	# Exact animation contact IK is still unqualified.
	var stride:float=.67 if speed<1.93 else 1.04
	if step_distance>=stride:
		step_distance=fmod(step_distance,stride);left_step=not left_step
		var group:String=str(surface_resolver.call(global_position)) if surface_resolver.is_valid() else surface_override
		var pos:=global_position+global_transform.basis.x*(.13 if left_step else -.13)+Vector3.UP*.07
		sfx.play_at(group,pos,-13 if speed<1.93 else -10)
