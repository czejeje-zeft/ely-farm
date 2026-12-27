extends EstateInteractable
class_name WorkshopA17Drill
## Operate the actual CC0 machine's named lid and bit. A closed guard is
## required before the virtual motor can start. No fabrication instructions.
var model:Node3D
var lid:Node3D
var bit:Node3D
var guard_angle:Quaternion
var guard_closed:bool=false
var guard_moving:bool=false
var motor_active:bool=false
var motor:AudioStreamPlayer3D
var bit_rotation:float=0.0
var actual_revolutions:float=0.0
var width:float=.37
func _ready()->void:
 var res:=load("res://assets/generated/workshop-a17/models/drill_press_01.glb") as PackedScene
 assert(res!=null);model=res.instantiate() as Node3D;add_child(model)
 lid=model.find_child("drill_press_01_lid",true,false) as Node3D;bit=model.find_child("drill_press_01_bit",true,false) as Node3D;assert(lid!=null and bit!=null,"actual named parts missing")
 guard_angle=lid.quaternion;var c:=StaticBody3D.new();c.collision_layer=1;c.collision_mask=0;c.add_to_group("estate_interactable");add_child(c);var cs:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(.43,.91,.62);cs.shape=b;cs.position=Vector3(0,.455,-.055);c.add_child(cs)
 motor=AudioStreamPlayer3D.new();motor.position=Vector3(0,.62,-.08);motor.max_distance=18;motor.unit_size=1.3;motor.volume_db=-14;motor.bus="WorkshopQA" if AudioServer.get_bus_index("WorkshopQA")>=0 else "Master";add_child(motor)
 var source:=load("res://assets/generated/workshop-a17/audio/drillpress-idle.wav") as AudioStreamWAV
 if source:source=source.duplicate() as AudioStreamWAV;source.loop_mode=AudioStreamWAV.LOOP_FORWARD;source.loop_begin=0;source.loop_end=roundi(source.get_length()*source.mix_rate);motor.stream=source
func prompt()->String:
 if guard_moving:return "Closing belt guard"
 if not guard_closed:return "Close drill belt guard"
 return "Switch drill off" if motor_active else "Switch drill on"
func interaction_audio()->String:return ""
func toggle(_actor_world:Vector3)->bool:
 if guard_moving:last_message="Wait for guard";return false
 if not guard_closed:guard_moving=true;return true
 motor_active=not motor_active
 if motor_active and motor.stream!=null:motor.play()
 elif not motor_active:motor.stop()
 return true
func _physics_process(delta:float)->void:
 if guard_moving:
  lid.quaternion=lid.quaternion.slerp(Quaternion.IDENTITY,minf(1.0,delta*7.0))
  if lid.quaternion.angle_to(Quaternion.IDENTITY)<.02:lid.quaternion=Quaternion.IDENTITY;guard_closed=true;guard_moving=false
 if motor_active:
  var change:=TAU*12.0*delta;bit.rotate_y(change);bit_rotation=fposmod(bit_rotation+change,TAU);actual_revolutions+=change/TAU
func state()->Dictionary:return {"version":1,"guard_closed":guard_closed,"motor_active":motor_active}
func restore(data:Dictionary)->bool:
 if data.get("version")!=1 or typeof(data.get("guard_closed"))!=TYPE_BOOL or typeof(data.get("motor_active"))!=TYPE_BOOL:return false
 if data.motor_active and not data.guard_closed:return false
 guard_closed=data.guard_closed;motor_active=data.motor_active;guard_moving=false;lid.quaternion=Quaternion.IDENTITY if guard_closed else guard_angle
 if motor_active and motor.stream!=null:motor.play()
 else:motor.stop()
 return true
