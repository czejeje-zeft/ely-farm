extends EstateInteractable
class_name GreenhouseA16Valve
## Real input-operated irrigation control, persisted local state and moisture.
var wheel:Node3D
var active:bool=false
var moisture:float=.26
var water_rate:float=.006 # conceptual gameplay conversion, not an agricultural prescription
func _ready()->void:
 var brass:=StandardMaterial3D.new();brass.albedo_color=Color("#b09556");brass.metallic=.68;brass.roughness=.45
 var red:=StandardMaterial3D.new();red.albedo_color=Color("#ac3227");red.roughness=.57
 var pvc:=StandardMaterial3D.new();pvc.albedo_color=Color("#323935");pvc.roughness=.83
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body)
 var c:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=Vector3(.35,.35,.25);c.shape=s;c.position.y=.98;body.add_child(c)
 cylinder(self,Vector3(0,.48,0),.028,.96,pvc)
 cylinder(self,Vector3(0,.97,0),.072,.15,brass)
 cylinder(self,Vector3(0,1.06,0),.022,.12,brass)
 wheel=Node3D.new();wheel.position=Vector3(0,1.12,0);add_child(wheel)
 var torus:=TorusMesh.new();torus.inner_radius=.092;torus.outer_radius=.112;torus.rings=24;torus.ring_segments=12;torus.material=red
 var ring:=MeshInstance3D.new();ring.mesh=torus;wheel.add_child(ring)
 for i in range(3):
  var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=Vector3(.19,.014,.014);b.material=red;n.mesh=b;n.rotation.y=TAU*i/3.;wheel.add_child(n)
func cylinder(parent:Node3D,p:Vector3,r:float,h:float,m:Material)->void:
 var n:=MeshInstance3D.new();var c:=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r;c.height=h;c.radial_segments=16;c.material=m;n.mesh=c;n.position=p;parent.add_child(n)
func toggle(_actor_world:Vector3)->bool:
 active=not active;return true
func prompt()->String:return "Stop irrigation" if active else "Start irrigation"
func interaction_audio()->String:return "metal"
func _physics_process(delta:float)->void:
 wheel.rotation.y=move_toward(wheel.rotation.y,PI*.5 if active else 0.0,delta*2.0)
 moisture=clampf(moisture+(water_rate if active else -.00012)*delta,0.0,1.0)
func state()->Dictionary:return {"version":1,"active":active,"moisture":moisture}
func restore(data:Dictionary)->bool:
 if data.get("version")!=1 or typeof(data.get("active"))!=TYPE_BOOL:return false
 if not data.has("moisture") or typeof(data["moisture"]) not in [TYPE_FLOAT,TYPE_INT]:return false
 var m:float=float(data["moisture"])
 if not is_finite(m) or m<0 or m>1:return false
 active=data["active"];moisture=m;return true
