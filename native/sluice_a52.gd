extends EstateInteractable
class_name SluiceA52
# Physical water shutter and permanent fish screen: opening the water path
# does not merge distinct simulated species stocks. No real civil design.
var cell_id:String
var end_id:String
var inside_sign:float=1.
var opened:bool=false
var moving:bool=false
var fraction:float=0.
var leaf:AnimatableBody3D
var handle:StaticBody3D
var control:Vector3
var metal:StandardMaterial3D
var screen:StandardMaterial3D
func box(parent:Node3D,pos:Vector3,size:Vector3,mat:Material,collide:bool=false)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;b.material=mat;n.mesh=b;n.position=pos;parent.add_child(n)
 if collide:
  var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;c.shape=sh;c.position=pos;parent.add_child(c)
func _ready()->void:
 metal=StandardMaterial3D.new();metal.albedo_color=Color("#5d6864");metal.roughness=.55;metal.metallic=.66
 screen=StandardMaterial3D.new();screen.albedo_color=Color("#43504b");screen.roughness=.62;screen.metallic=.45
 for x in [-1.065,1.065]:
  var post:=StaticBody3D.new();post.collision_layer=1;post.collision_mask=0;add_child(post);box(post,Vector3(x,.20,0),Vector3(.13,1.52,.16),metal,true)
 box(self,Vector3(0,.92,0),Vector3(2.23,.10,.17),metal)
 # Permanent screen slats remain when the gate rises to prevent fish mixing.
 for i in range(30):box(self,Vector3(-.69+i*.048,-.40,-.12),Vector3(.012,.83,.025),screen)
 for y in [-.79,-.55,-.28,.02]:box(self,Vector3(0,y,-.12),Vector3(1.45,.024,.032),screen)
 var screen_body:=StaticBody3D.new();screen_body.collision_layer=1;screen_body.collision_mask=0;add_child(screen_body);var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(1.45,.83,.032);c.shape=sh;c.position=Vector3(0,-.405,-.12);screen_body.add_child(c)
 leaf=AnimatableBody3D.new();leaf.sync_to_physics=false;leaf.collision_layer=1;leaf.collision_mask=0;leaf.add_to_group("estate_interactable");add_child(leaf);box(leaf,Vector3(0,-.42,.04),Vector3(1.55,.90,.07),metal,true)
 for y in [-.78,-.52,-.25,-.02]:box(leaf,Vector3(0,y,.09),Vector3(1.53,.035,.04),screen)
 handle=StaticBody3D.new();handle.collision_layer=1;handle.collision_mask=0;handle.add_to_group("estate_interactable");add_child(handle);control=Vector3(inside_sign*1.12,.55,.20);box(handle,control,Vector3(.18,.20,.13),metal,true)
 var wheel:=MeshInstance3D.new();var tor:=TorusMesh.new();tor.inner_radius=.085;tor.outer_radius=.125;tor.material=metal;wheel.mesh=tor;wheel.position=control+Vector3(0,.01,.085);wheel.rotation.x=PI*.5;add_child(wheel)
 for y in [-.07,.07]:box(self,wheel.position+Vector3(0,y,0),Vector3(.12,.018,.025),metal)
 apply_pose()
func focus_world()->Vector3:return to_global(control)
func prompt()->String:return "Sluice moving" if moving else ("Close " if opened else "Open ")+cell_id.capitalize()+" water gate"
func interaction_audio()->String:return "metal"
func toggle(_actor:Vector3)->bool:
 if moving:return false
 opened=not opened;moving=true;return true
func apply_pose()->void:leaf.position.y=fraction*.91
func _physics_process(dt:float)->void:
 if moving:
  fraction=move_toward(fraction,1. if opened else 0.,dt/2.2);apply_pose()
  if is_equal_approx(fraction,1. if opened else 0.):moving=false
func state()->Dictionary:return {"version":1,"open":opened}
func restore(d:Dictionary)->bool:
 if d.get("version")!=1 or typeof(d.get("open"))!=TYPE_BOOL:return false
 opened=d.open;fraction=1. if opened else 0.;moving=false;apply_pose();return true
