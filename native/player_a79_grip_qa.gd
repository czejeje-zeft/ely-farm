extends Node3D
const ORIGINAL = preload("res://estate_player_a77.gd")
const CANDIDATE = preload("res://estate_player_a79.gd")
const HUMAN = "res://assets/generated/human-a28/farmer-a28-eco.glb"
var lab:Node3D
var camera:Camera3D
var output:String
var rendered:bool
var rows:Array=[]
var snapshots:Array=[]
var spec:Dictionary

func _ready()->void:
 rendered=DisplayServer.get_name()!="headless"
 output=ProjectSettings.globalize_path("res://../qa/quality/M1/grip-a79/"+("compatibility-v5" if rendered else "headless-v5"));DirAccess.make_dir_recursive_absolute(output)
 spec=JSON.parse_string(FileAccess.get_file_as_string("res://assets/grip-a79/grip-can.json"))
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#849694");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e5e7df");env.ambient_light_energy=.52;var world:=WorldEnvironment.new();world.environment=env;add_child(world)
 for s in [[Vector3(-48.,-32.,0.),Color("#fff2dc"),.95,true],[Vector3(-25.,145.,0.),Color("#e3edf5"),.24,false]]:
  var light:=DirectionalLight3D.new();light.rotation_degrees=s[0];light.light_color=s[1];light.light_energy=s[2];light.shadow_enabled=s[3];light.directional_shadow_max_distance=12.;add_child(light)
 camera=Camera3D.new();camera.fov=48.;camera.near=.018;add_child(camera)
 get_viewport().msaa_3d=Viewport.MSAA_2X
 call_deferred("run")

func block(size:Vector3,pos:Vector3,tone:Color)->void:
 var b:=StaticBody3D.new();b.position=pos;b.collision_layer=1;var sh:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;sh.shape=box;b.add_child(sh)
 var n:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=size;n.mesh=mesh;var m:=StandardMaterial3D.new();m.albedo_color=tone;m.roughness=.87;n.material_override=m;b.add_child(n);lab.add_child(b)

func key(action:String,frames:int=2)->void:
 Input.action_press(action)
 for i in range(frames):await get_tree().physics_frame
 Input.action_release(action)
 for i in range(3):await get_tree().physics_frame

func settle(n:int)->void:
 for i in range(n):await get_tree().physics_frame
 for i in range(3):await get_tree().process_frame

func actual_grip_point(p:EstatePlayer)->Vector3:
 return p.equipped_model.to_global(Vector3(spec.strap_anchor_tool_m[0],spec.strap_anchor_tool_m[1],spec.strap_anchor_tool_m[2]))

func shot(p:EstatePlayer,name:String,offset:Vector3,target:Vector3,fov:float=43.)->void:
 if not rendered:return
 camera.position=target+offset;camera.fov=fov;camera.look_at(target);camera.make_current()
 for i in range(4):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(output.path_join(name+".png"))==OK)
 snapshots.append({"file":name+".png","pov":"actual native diagnostic","motion":p.motion_state})
 p.set_pov(p.third_person)

func first_shot(p:EstatePlayer,name:String)->void:
 p.set_pov(false)
 assert(p.first_view_root.visible and not p.avatar.visible)
 if rendered:
  for i in range(4):await RenderingServer.frame_post_draw
  assert(get_viewport().get_texture().get_image().save_png(output.path_join(name+".png"))==OK)
  snapshots.append({"file":name+".png","pov":"actual first person"})
 p.set_pov(true)

func verify_grip(p:EstatePlayer,tag:String,enhanced:bool)->Dictionary:
 if not enhanced:
  return {"phase":tag,"baseline":true,"actual_tool_anchor_wrist_m":str(p.equip_attachment.to_local(actual_grip_point(p))),"third_visible":p.avatar.visible,"first_visible":p.first_view_root.visible}
 var m:Dictionary=p.call("grip_metrics")
 m["phase"]=tag
 assert(m.active and m.blend>.99,"actual live grip hasn't settled")
 assert(m.wrist_handle_attachment_error_m<.004,"actual 3D tool lost wrist anchor: "+str(m.wrist_handle_attachment_error_m))
 assert(m.first_handle_attachment_error_m<.0015,"first source tool unanchored")
 assert(m.finger_target_error_deg<1.2,"actual source finger pose lost")
 assert(m.wrist_target_error_m<.025 and m.forearm_wrist_angle_deg<62.,"arm IK or wrist flex unreasonable: "+str(m))
 return m

func sample(tag:String,enhanced:bool)->void:
 lab=Node3D.new();add_child(lab)
 block(Vector3(10.,.2,10.),Vector3(0.,-.1,0.),Color("#918e80"))
 block(Vector3(1.70,.08,.66),Vector3(0.,.79,-1.10),Color("#9b8266"))
 for x in [-.72,.72]:
  for z in [-1.33,-.87]:block(Vector3(.09,.75,.09),Vector3(x,.375,z),Color("#9b8266"))
 var inventory:=EstateInventory.new()
 var can_item:=EstatePickup.new();can_item.setup(inventory,"01-can","watering_can_metal_01",Vector3(-.35,.835,-1.10));lab.add_child(can_item)
 var p:EstatePlayer=CANDIDATE.new() if enhanced else ORIGINAL.new()
 p.position=Vector3(-.35,.08,1.10);p.interaction_enabled=true;lab.add_child(p)
 var body:=p.avatar.find_children("*","MeshInstance3D",false,false)
 p.setup_human_candidate(body[0],body[1],HUMAN);assert(p.human_candidate)
 p.walk_motion_reference=.9;p.max_walk_animation_rate=1.72
 p.human_animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
 p.configure_inventory(inventory);p.set_orientation(0.,-.32);p.set_pov(true)
 await settle(25)
 assert(p.focused_interactable==can_item,"actual ray-targeted can")
 await key("interact")
 assert(inventory.slots()==["01-can"] and not can_item.mesh_model.visible,"actual E pickup failed")
 assert(not inventory.pickup("01-can",p.global_position),"duplicate ownership blocked")
 await settle(72)
 await key("equip_toggle")
 assert(inventory.equipped=="01-can" and p.equipped_model.get_parent()==p.equip_attachment)
 await settle(25)
 var checks:Array=[verify_grip(p,"equipped_idle",enhanced)]
 # Same actual source handle and right arm, diagnostic close views. Use two
 # independent directions to reveal any obvious mesh or wrist intersection.
 var hp:=actual_grip_point(p)
 await shot(p,tag+"-grip-outer",Vector3(.60,.11,-.26),hp,38.)
 await shot(p,tag+"-grip-front",Vector3(.28,.16,-.62),hp,40.)
 await shot(p,tag+"-grip-rear",Vector3(.50,.23,.42),hp,40.)
 await shot(p,tag+"-body",Vector3(2.8,1.0,-2.1),p.global_position+Vector3.UP*.92,43.)
 await first_shot(p,tag+"-first-person")
 checks.append(verify_grip(p,"pov_roundtrip",enhanced))
 p.set_orientation(-PI*.5,-.06);var before:=p.global_position
 await key("forward",40);await settle(10)
 assert(p.global_position.distance_to(before)>.70)
 checks.append(verify_grip(p,"walk_stop",enhanced))
 Input.action_press("forward");Input.action_press("run")
 await settle(22)
 checks.append(verify_grip(p,"actual_run",enhanced))
 await shot(p,tag+"-moving-carry",Vector3(2.7,.7,-1.3),p.global_position+Vector3.UP*.90,44.)
 Input.action_release("run");Input.action_release("forward")
 await settle(12)
 Input.action_press("jump")
 await settle(2)
 Input.action_release("jump")
 await settle(23)
 assert(not p.is_on_floor(),"actual equipped airborne movement")
 checks.append(verify_grip(p,"actual_jump",enhanced))
 await shot(p,tag+"-jump-carry",Vector3(2.5,.75,-1.5),p.global_position+Vector3.UP*.85,44.)
 await settle(65)
 assert(p.is_on_floor())
 checks.append(verify_grip(p,"landed",enhanced))
 # Existing physical drop ray must restore the same item to the world.
 await key("drop_equipped")
 await settle(9)
 assert(inventory.slots().is_empty() and inventory.equipped=="" and can_item.mesh_model.visible,"actual drop/ownership")
 if enhanced:assert(not bool(p.get("grip_active")))
 rows.append({"tag":tag,"actual_input_pickup_equip_drop":true,"unique_ownership":true,"walk_distance_m":p.global_position.distance_to(before),"checks":checks})
 print("A79_ACTUAL_GRIP_FLOW ",tag," ",rows[-1])
 lab.queue_free()
 await settle(5)

func run()->void:
 await sample("baseline",false)
 await sample("A79",true)
 assert(rows.size()==2)
 var f:=FileAccess.open(output.path_join("grip-flow.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":rendered,"same_source_avatar":"A28 ECO", "actual_player_inputs":true,"rows":rows,"screenshots":snapshots,"source_sampled_contact":spec.mesh_contact_vertex_metrics,"source_approx_strap_intrusion":spec.candidate_approx_strap_intrusion,"limits":"Single watering can only, source-fit contact; not exact continuous skin/tool collision proof. No Android hardware claim."},"\t"));f.close()
 print("A79_NATIVE_GRIP_QA_PASS ",rows.size());get_tree().quit()
