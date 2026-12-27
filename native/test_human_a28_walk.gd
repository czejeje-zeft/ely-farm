extends Node3D
# Input-driven actual native player and skinned-foot world positions on physical flat floor.
var world:Node3D
func _ready()->void:
 call_deferred("run")
func sample_case(tag:String,source:String,reference:float)->Dictionary:
 var p:=EstatePlayer.new();p.position=Vector3(0,.20,12.);world.add_child(p)
 var body:=p.avatar.find_children("*","MeshInstance3D",false,false);p.setup_human_candidate(body[0],body[1],source);assert(p.human_candidate)
 p.walk_motion_reference=reference;p.max_walk_animation_rate=1.86;p.human_animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS;p.set_orientation(0.,0.);p.set_pov(true)
 var rig:=p.human_model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var bones:=[rig.find_bone("foot.L"),rig.find_bone("foot.R")];var prev:Array[Vector3]=[];var last_local:Array[float]=[];var speeds:Array[float]=[];var all_contact_samples:int=0;var slow:int=0;var started:Vector3
 for i in range(20):await get_tree().physics_frame
 Input.action_press("forward")
 for i in range(330):
  await get_tree().physics_frame
  if i==40:started=p.global_position
  var points:Array[Vector3]=[];var local_y:Array[float]=[]
  for j in bones:
   var v:=rig.to_global(rig.get_bone_global_pose(j).origin);points.append(v);local_y.append(v.y-p.global_position.y)
  if i>45 and p.motion_state=="Walk":
   for j in range(2):
    # Low, vertically stable ankle is stance proxy; heel/toe roll is not falsely a lock.
    if local_y[j]<.125 and last_local[j]<.125 and absf(local_y[j]-last_local[j])*60.<.40:
     var delta:Vector3=points[j]-prev[j];var slide:float=Vector2(delta.x,delta.z).length()*60.;speeds.append(slide);all_contact_samples+=1;if slide<.25:slow+=1
  prev=points;last_local=local_y
 Input.action_release("forward")
 var distance:float=started.distance_to(p.global_position);speeds.sort();assert(distance>6. and speeds.size()>30,tag+" insufficient real steps")
 var data:={"case":tag,"reference_m_s":reference,"actual_distance_m":distance,"actual_contact_samples":all_contact_samples,"median_ankle_world_speed_m_s":speeds[speeds.size()/2],"p95_ankle_world_speed_m_s":speeds[int(speeds.size()*.95)],"fraction_under_025":float(slow)/float(all_contact_samples),"source":p.human_source_path}
 p.queue_free();for i in range(4):await get_tree().physics_frame
 print("A28_WALK_CONTACT ",data);return data
func run()->void:
 world=Node3D.new();add_child(world);var floor:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(30,.2,50);shape.shape=box;floor.position.y=-.1;floor.add_child(shape);world.add_child(floor)
 var old:="res://assets/generated/human-candidates/farmer-adult-asian-animated.glb";var revised:="res://assets/generated/human-a28/farmer-a28-eco.glb";var rows:Array=[]
 rows.append(await sample_case("A27 original",old,1.45))
 for v in [1.45,1.18,1.05,.90,.80]:rows.append(await sample_case("A28 %.2f"%v,revised,v))
 assert(rows.size()==6 and rows.all(func(row):return row is Dictionary and row.has("actual_contact_samples")))
 assert(rows[4].median_ankle_world_speed_m_s<rows[0].median_ankle_world_speed_m_s*.75 and rows[4].fraction_under_025>rows[0].fraction_under_025+.30,"calibrated A28 contact improvement")
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M1/avatar-a28/contact-motion.json");var f:=FileAccess.open(out,FileAccess.WRITE);f.store_string(JSON.stringify({"method":"actual world ankle velocity during measured low and vertically stable contact phase proxy; not shoe contact IK", "physics_hz":60,"cases":rows},"\t"));f.close();print("A28_CONTACT_TEST_OK");get_tree().quit()
