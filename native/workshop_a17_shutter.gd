extends EstateInteractable
class_name WorkshopA17Shutter
## Actual sectional shutter: 4.4 m clear width and 3.4 m clear height.
const WIDTH:=4.4
const HEIGHT:=3.4
const SLATS:=24
var opened:bool=false
var moving:bool=false
var blocked:bool=false
var fraction:float=0.0
var panel:AnimatableBody3D
var shape:CollisionShape3D
var slats:Array[MeshInstance3D]=[]
var ribs:Array[MeshInstance3D]=[]
var motor:AudioStreamPlayer3D
var metal:StandardMaterial3D
var frame:StandardMaterial3D
var panel_button:MeshInstance3D
func _ready()->void:
 metal=mat(Color("#83918c"),.62,.52);frame=mat(Color("#434b48"),.65,.61)
 panel=AnimatableBody3D.new();panel.sync_to_physics=false;panel.collision_layer=1;panel.collision_mask=0;panel.add_to_group("estate_interactable");add_child(panel)
 shape=CollisionShape3D.new();shape.shape=BoxShape3D.new();panel.add_child(shape)
 for i in range(SLATS):
  var s:=make_box(panel,Vector3(WIDTH-.045,HEIGHT/SLATS-.003,.05),Vector3.ZERO,metal);slats.append(s)
  ribs.append(make_box(panel,Vector3(WIDTH-.045,.014,.018),Vector3.ZERO,frame))
 for x in [-WIDTH*.5-.055,WIDTH*.5+.055]:make_box(self,Vector3(.12,HEIGHT,.18),Vector3(x,HEIGHT*.5,0),frame)
 make_box(self,Vector3(WIDTH+.30,.38,.48),Vector3(0,HEIGHT+.19,.01),frame)
 # Fixed control pedestal on each side of the wall, physically targetable when open.
 for z in [-.15,.15]:
  var control:=StaticBody3D.new();control.collision_layer=1;control.collision_mask=0;control.add_to_group("estate_interactable");add_child(control)
  var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(.18,.28,.10);c.shape=b;c.position=Vector3(WIDTH*.5+.22,1.20,z);control.add_child(c)
  make_box(control,b.size,c.position,frame);make_box(control,Vector3(.09,.075,.026),c.position+Vector3(0,.045,signf(z)*.055),mat(Color("#b34632"),0,.6))
  make_box(control,Vector3(.09,.075,.026),c.position+Vector3(0,-.052,signf(z)*.055),mat(Color("#62a15d"),0,.6))
 motor=AudioStreamPlayer3D.new();motor.position=Vector3(0,HEIGHT+.18,0);motor.max_distance=24;motor.unit_size=2.1;motor.volume_db=-12;motor.bus="WorkshopQA" if AudioServer.get_bus_index("WorkshopQA")>=0 else "Master";add_child(motor)
 apply_pose()
func mat(c:Color,metallic:float,rough:float)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metallic;m.roughness=rough;return m
func make_box(parent:Node3D,size:Vector3,pos:Vector3,m:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;n.mesh=b;n.material_override=m;n.position=pos;parent.add_child(n);return n
func clear(actor_world:Vector3)->bool:
 var p:=to_local(actor_world);return absf(p.x)>WIDTH*.5+.35 or absf(p.z)>.56 or p.y>HEIGHT
func prompt()->String:
 if blocked:return "Clear shutter opening"
 if moving:return "Shutter moving"
 return "Close shutter" if opened else "Open shutter"
func interaction_audio()->String:return ""
func toggle(actor_world:Vector3)->bool:
 if moving:last_message="Shutter moving";return false
 if opened and not clear(actor_world):last_message="Clear shutter opening";return false
 opened=not opened;moving=true;blocked=false;last_message="";var path:="res://assets/generated/workshop-a17/audio/rollup-"+("open" if opened else "close")+".wav"
 if ResourceLoader.exists(path):
  motor.stream=load(path);motor.pitch_scale=1.0;motor.play()
 return true
func apply_pose()->void:
 var y0:=HEIGHT*fraction;var exposed:=HEIGHT-y0
 for i in range(SLATS):
  var center:=y0+(float(i)+.5)*HEIGHT/SLATS;slats[i].position=Vector3(0,center,0);ribs[i].position=Vector3(0,center-.055,.031);slats[i].visible=center<HEIGHT;ribs[i].visible=center<HEIGHT
 var b:=shape.shape as BoxShape3D;b.size=Vector3(WIDTH-.045,maxf(.015,exposed),.065);shape.position=Vector3(0,y0+exposed*.5,0);shape.set_deferred("disabled",exposed<.02)
func _physics_process(delta:float)->void:
 if not moving:return
 blocked=false
 if not opened:
  for actor in get_tree().get_nodes_in_group("estate_player")+get_tree().get_nodes_in_group("estate_vehicle"):
   if actor is Node3D and not clear(actor.global_position):blocked=true;motor.stream_paused=true;return
 motor.stream_paused=false;fraction=move_toward(fraction,1.0 if opened else 0.0,delta/(5.15 if opened else 4.05));apply_pose()
 if is_equal_approx(fraction,1.0 if opened else 0.0):moving=false;motor.stop()
func state()->Dictionary:return {"version":1,"open":opened}
func restore(data:Dictionary)->bool:
 if data.get("version")!=1 or typeof(data.get("open"))!=TYPE_BOOL:return false
 opened=data.open;fraction=1.0 if opened else 0.0;moving=false;blocked=false;motor.stop();apply_pose();return true
