extends Node3D
class_name ForageA20Bunker
var system:ForageA20State
var id:String
var tarp:Node3D
var pile:Node3D
var tires:Node3D
var mass_collision:CollisionShape3D
var label:Label3D
var seal_visual:bool
var busy:bool=false
var tween:Tween
var ready_state:bool=false
var ports:Dictionary={}
var rendered:bool
var concrete:Material
func init(s:ForageA20State,key:String,r:bool,mat:Material)->void:
 system=s;id=key;rendered=r;concrete=mat;name=id
func _ready()->void:
 block(Vector3(5,.16,4),Vector3(0,.08,0),concrete,true)
 for x in [-2.415,2.415]:block(Vector3(.17,.86,4),Vector3(x,.59,0),concrete,true)
 block(Vector3(5,.86,.17),Vector3(0,.59,-1.915),concrete,true)
 # Distinct steel control stand faces the service lane. Buttons remain readable.
 var frame:=StandardMaterial3D.new();frame.albedo_color=Color("#4c5c52");frame.metallic=.48;frame.roughness=.62
 block(Vector3(1.46,.07,.18),Vector3(0,.16,2.11),frame)
 for x in [-.64,.64]:block(Vector3(.075,1.11,.075),Vector3(x,.70,2.08),frame,true)
 for i in range(3):
  var a:String=["in","seal","out"][i];var p:=ForageA20Port.new();p.setup(system,id,a,self);p.position=Vector3((i-1)*.46,1.22,2.10);add_child(p);ports[a]=p
 label=Label3D.new();label.font_size=58;label.pixel_size=.0028;label.outline_size=3;label.double_sided=false;label.position=Vector3(0,1.65,2.10);label.modulate=Color("#e6e9d7");add_child(label)
 var body:=StaticBody3D.new();body.collision_layer=1;add_child(body);mass_collision=CollisionShape3D.new();mass_collision.shape=BoxShape3D.new();body.add_child(mass_collision)
 pile=Node3D.new();pile.position.y=.16;add_child(pile);tarp=Node3D.new();tarp.position.y=.16;add_child(tarp);tires=Node3D.new();tires.position.y=.16;add_child(tires)
 if rendered:
  model(pile,"chopped-forage",1)
  model(tarp,"silage-cover",1)
  for x in [-1.62,-.54,.54,1.62]:
   for z in [-1.18,0.,1.18]:
    var t:=Node3D.new();t.position=Vector3(x,0,z);tires.add_child(t);model(t,"tire-weight",2)
 seal_visual=system.sealed[id];system.changed.connect(refresh);refresh();ready_state=true
func model(parent:Node3D,key:String,lod:int)->void:
 var a:=load("res://assets/generated/forage-a20/"+key+"-lod"+str(lod)+".glb") as PackedScene
 var n:=a.instantiate() as Node3D;parent.add_child(n)
 for obj in n.find_children("*","MeshInstance3D",true,false):
  for i in range(obj.mesh.get_surface_count()):
   var mat:=obj.mesh.surface_get_material(i) as StandardMaterial3D
   if mat:mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
func block(s:Vector3,p:Vector3,mat:Material,collision:bool=false)->void:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=s;n.mesh=b;n.position=p;n.material_override=mat;add_child(n)
 if collision:
  var body:=StaticBody3D.new();body.position=p;add_child(body);var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=s;c.shape=sh;body.add_child(c)
func hgt(x:float,z:float)->float:
 var q:=maxf(absf(x)/2.35,absf(z)/1.78);return .72*pow(maxf(0.,1.-pow(q,9.)),.51)+.014*sin(x*4.3+z*2.7)+.009*sin(x*11.-z*9.)
func refresh()->void:
 var kg:=system.ledger.mass(id);var closed:bool=system.sealed[id];var f:=float(kg)/11000.0
 label.text=id.to_upper()+" / "+str(kg)+" kg  "+("SEALED" if closed else "OPEN")
 var height:=maxf(.005,f*.79);pile.visible=kg>0;pile.scale.y=maxf(.01,f);var sh:=mass_collision.shape as BoxShape3D;sh.size=Vector3(4.65,height,3.53);mass_collision.position=Vector3(0,.16+height*.5,0);mass_collision.set_deferred("disabled",kg==0)
 for t in tires.get_children():t.position.y=maxf(.03,hgt(t.position.x,t.position.z)+.035)*f
 if closed!=seal_visual and ready_state:
  seal_visual=closed;busy=true
  if tween and tween.is_running():tween.kill()
  tires.visible=false;tarp.visible=true;tween=create_tween();tween.set_parallel(true);tween.tween_property(tarp,"scale:z",1. if closed else .03,1.05);tween.tween_property(tarp,"position:z",0. if closed else -1.70,1.05);tarp.scale.y=maxf(.01,f)
  tween.chain().tween_callback(func():busy=false;tarp.visible=closed;tires.visible=closed)
 elif not busy:
  tarp.visible=closed;tires.visible=closed;tarp.scale=Vector3(1.,maxf(.01,f),1. if closed else .03);tarp.position.z=0. if closed else -1.7
