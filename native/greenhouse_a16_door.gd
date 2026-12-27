extends EstateInteractable
class_name GreenhouseA16Door
## Sliding two-panel greenhouse door: clear opening 1.80 x 2.20 m.
const HALF:=.90
var leaves:Array[AnimatableBody3D]=[]
var fraction:float=0.0
var opened:bool=false
var moving:bool=false
var obstructed:bool=false
var frame_mat:StandardMaterial3D
var insert_mat:Material
func mat(c:Color,metal:float,rough:float)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.metallic=metal;m.roughness=rough;return m
func _ready()->void:
 frame_mat=mat(Color("#9caaa9"),.72,.42)
 if insert_mat==null:
  var m:=mat(Color(.67,.75,.68,.25),.0,.8);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.cull_mode=BaseMaterial3D.CULL_DISABLED;insert_mat=m
 for i in [-1.0,1.0]:
  var body:=AnimatableBody3D.new();body.sync_to_physics=false;body.collision_layer=1;body.collision_mask=0;body.add_to_group("estate_interactable");add_child(body);leaves.append(body)
  var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(HALF-.018,2.18,.065);c.shape=sh;c.position.y=1.10;body.add_child(c)
  for x in [-.43,.43]:box(body,Vector3(.045,2.20,.055),Vector3(x,1.10,0),frame_mat)
  for y in [.025,1.12,2.175]:box(body,Vector3(.86,.045,.055),Vector3(0,y,0),frame_mat)
  box(body,Vector3(.81,1.08,.012),Vector3(0,.57,0),insert_mat)
  box(body,Vector3(.81,1.0,.012),Vector3(0,1.65,0),insert_mat)
  for z in [-.065,.065]:box(body,Vector3(.025,.26,.035),Vector3(-i*.32,1.13,z),frame_mat)
  for x in [-.32,.32]:box(body,Vector3(.075,.075,.09),Vector3(x,2.21,0),frame_mat)
 box(self,Vector3(3.70,.07,.13),Vector3(0,2.25,0),frame_mat)
 for x in [-.94,.94]:box(self,Vector3(.075,2.25,.12),Vector3(x,1.125,0),frame_mat)
 apply_pose()
func box(parent:Node3D,size:Vector3,p:Vector3,m:Material)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;n.mesh=b;n.material_override=m;n.position=p;parent.add_child(n)
 if m==insert_mat:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func apply_pose()->void:
 leaves[0].position.x=-HALF*.5-fraction*HALF
 leaves[1].position.x=HALF*.5+fraction*HALF
func clear(actor:Vector3)->bool:
 var p:=to_local(actor);return absf(p.z)>.43 or absf(p.x)>1.92
func toggle(actor_world:Vector3)->bool:
 if moving:last_message="Door moving";return false
 if opened and not clear(actor_world):last_message="Clear doorway";return false
 opened=not opened;moving=true;obstructed=false;last_message="";return true
func prompt()->String:
 if obstructed:return "Clear doorway"
 if moving:return "Door sliding"
 return "Close greenhouse door" if opened else "Open greenhouse door"
func _physics_process(delta:float)->void:
 if not moving:return
 if not opened:
  for p in get_tree().get_nodes_in_group("estate_player"):
   if p is Node3D and not clear(p.global_position):obstructed=true;return
 obstructed=false;fraction=move_toward(fraction,1.0 if opened else 0.0,1.3*delta);apply_pose()
 if is_equal_approx(fraction,1.0 if opened else 0.0):moving=false
func state()->Dictionary:return {"version":1,"open":opened}
func restore(data:Dictionary)->bool:
 if data.get("version")!=1 or typeof(data.get("open"))!=TYPE_BOOL:return false
 opened=data["open"];fraction=1.0 if opened else 0.0;moving=false;obstructed=false;apply_pose();return true
