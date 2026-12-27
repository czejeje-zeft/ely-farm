extends Node3D
class_name ForageA20Builder
## Native candidate using exact canonical hay barn and bunker positions.
const ORIGIN:=Vector2(192.5,142.)
var stock:=ForageA20State.new()
var ports:Dictionary={}
var bunkers:Dictionary={}
var materials:Dictionary={}
var bale_slots:Array=[]
var bale_batches:Dictionary={}
var stack_colliders:Dictionary={}
var positions:Array=[]
var rendered:bool
var estate_mode:bool=false
var lod_timer:float=0.
var last_near:Array=[]
var last_far:Array=[]
var hay_label:Label3D
var structure:=Node3D.new()
func mat(c:Color,r:float=.8,m:float=0)->StandardMaterial3D:
 var a:=StandardMaterial3D.new();a.albedo_color=c;a.roughness=r;a.metallic=m;return a
func photo(c:Color,d:String,n:String,scale:float)->StandardMaterial3D:
 var a:=mat(c,.87);a.albedo_texture=load("res://assets/generated/"+d);a.normal_enabled=true;a.normal_texture=load("res://assets/generated/"+n);a.normal_scale=.45;a.uv1_triplanar=true;a.uv1_world_triplanar=true;a.uv1_scale=Vector3.ONE*scale;a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;return a
func build(r:bool)->void:
 rendered=r;structure.name="DryForageAndSilage";add_child(structure)
 materials["concrete"]=photo(Color("#b7bab0"),"crop-a16/concrete-neutral.jpg","crop-a16/concrete_floor-nor_gl.jpg",.55);materials["gravel"]=photo(Color("#b6b4a4"),"crop-a16/gravel_ground_01-diffuse.jpg","crop-a16/gravel_ground_01-nor_gl.jpg",.35)
 materials["steel"]=mat(Color("#67776b"),.60,.52);materials["dark"]=mat(Color("#39453e"),.71,.44);materials["roof"]=photo(Color("#aeb4ab"),"workshop-a17/materials/corrugated_iron-diffuse.jpg","workshop-a17/materials/corrugated_iron-nor_gl.jpg",.9)
 if not estate_mode:box(structure,Vector3(44,.12,36),Vector3(9,-.06,0),materials.gravel,true)
 box(structure,Vector3(15,.14,20),Vector3(0,.07,0),materials.concrete,true)
 ramp(Vector3(-2.1,.14,10),Vector3(2.1,.14,10),Vector3(2.1,.002,10.85),Vector3(-2.1,.002,10.85))
 ramp(Vector3(2.1,.14,-10),Vector3(-2.1,.14,-10),Vector3(-2.1,.002,-10.85),Vector3(2.1,.002,-10.85))
 # Open hay barn clear-height 5.6m, no invented enclosed storage next to grain bank.
 for x in [-7.38,7.38]:
  for z in [-10.,-5.,0.,5.,10.]:
   box(structure,Vector3(.18,5.6,.18),Vector3(x,2.94,z),materials.dark,true)
   box(structure,Vector3(.35,.06,.35),Vector3(x,.17,z),materials.steel)
   beam(Vector3(x,5.74,z),Vector3(0,7.1,z),.16,materials.steel)
   beam(Vector3(x,5.78,z),Vector3(x*.53,5.78,z),.10,materials.steel)
   beam(Vector3(x*.53,5.78,z),Vector3(0,7.1,z),.09,materials.steel)
  box(structure,Vector3(.18,.18,21.0),Vector3(x,5.64,0),materials.dark)
 for z in [-10.,-5.,0.,5.,10.]:beam(Vector3(-7.38,5.76,z),Vector3(7.38,5.76,z),.12,materials.dark)
 for x in [-5.,-2.5,0.,2.5,5.]:box(structure,Vector3(.12,.12,21.0),Vector3(x,7.0-absf(x)*.18,0),materials.dark)
 for s in [-1.,1.]:
  var roof:=box(structure,Vector3(8.16,.10,21.4),Vector3(s*3.95,6.47,0),materials.roof);roof.rotation.z=-s*atan2(1.45,8.)
  box(structure,Vector3(.14,.14,21.4),Vector3(s*8.06,5.68,0),materials.dark)
 for z in [-10.,10.]:
  label(structure,"DRY STRAW / HAY STORAGE",Vector3(0,5.15,z+.05),0 if z>0 else PI,.005)
 if estate_mode:
  box(structure,Vector3(2.20,.62,.08),Vector3(0,3.66,9.80),materials.dark)
  hay_label=label(structure,"",Vector3(0,3.66,9.85),0,.00165)
 else:hay_label=label(structure,"",Vector3(0,1.82,8.85),0,.003)
 for a in ["in","out"]:
  var pos:=Vector3(-.85 if a=="in" else .85,1.22,8.9);var p:=ForageA20Port.new();p.setup(stock,"hay-bank",a);p.position=pos;structure.add_child(p);ports["hay-"+a]=p
  box(structure,Vector3(.08,1.06,.08),Vector3(pos.x,.66,pos.z-.05),materials.steel,true)
 add_bales()
 # Exact x,z origins from farm_v5.py. Centers transformed from (192.5,142).
 var num:=0
 for x in [201.,208.,214.]:
  for z in [134.,140.,146.]:
   num+=1;var id:="silage-%d"%num;var n:=ForageA20Bunker.new();n.init(stock,id,rendered,materials.concrete);n.position=Vector3(x+2.5-ORIGIN.x,0,z+2.-ORIGIN.y);add_child(n);bunkers[id]=n
   for a in ["in","seal","out"]:ports[id+"-"+a]=n.ports[a]
   positions.append({"id":id,"canonical":[x,z,5,4],"capacity_kg":stock.ledger.capacity(id)})
 positions.append({"id":"hay-bank","canonical":[185,132,15,20],"capacity_kg":24000,"bale_slots":160})
 stock.changed.connect(refresh);refresh()
func label(p:Node3D,txt:String,pos:Vector3,rot:float,px:float)->Label3D:
 var l:=Label3D.new();l.text=txt;l.font_size=62;l.pixel_size=px;l.double_sided=false;l.outline_size=3;l.modulate=Color("#eef0db");l.position=pos;l.rotation.y=rot;p.add_child(l);return l
func box(p:Node3D,s:Vector3,pos:Vector3,material:Material,collision:bool=false)->MeshInstance3D:
 var n:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=s;n.mesh=mesh;n.material_override=material;n.position=pos;p.add_child(n)
 if collision:
  var body:=StaticBody3D.new();body.position=pos;var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=s;c.shape=sh;body.add_child(c);p.add_child(body)
 return n
func ramp(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(materials.concrete)
 for pt in [a,b,c,a,c,d]:st.add_vertex(pt)
 st.generate_normals();var n:=MeshInstance3D.new();n.mesh=st.commit();structure.add_child(n);n.create_trimesh_collision()
func beam(a:Vector3,b:Vector3,w:float,material:Material)->void:
 var n:=box(structure,Vector3(w,w,a.distance_to(b)),(a+b)*.5,material);n.look_at(structure.to_global(b),Vector3.UP)
func add_bales()->void:
 var cols:Array=[-6.45,-4.65,-2.85,4.25,6.05]
 # Slots fill bottom-first. Each stack has collision height derived from actual count.
 for layer in range(4):
  for x in cols:
   for j in range(8):
    var z:float=-8.4+j*2.10;var key:="%s/%d"%[str(x),j];var slot:=Vector3(x,.14+layer*.69,z);var lod:int=1 if x==-2.85 or x==4.25 else 2
    bale_slots.append({"position":slot,"lod":lod,"stack":key})
    if layer==0:
     var body:=StaticBody3D.new();body.position=Vector3(x,.14,z);structure.add_child(body);var sh:=BoxShape3D.new();sh.size=Vector3(1.62,.01,1.20);var c:=CollisionShape3D.new();c.shape=sh;body.add_child(c);stack_colliders[key]=c
 if not rendered:return
 for lod in [1,2]:
  var a:=load("res://assets/generated/forage-a20/straw-bale-a20-lod"+str(lod)+".glb") as PackedScene;var n:=a.instantiate()
  for obj in n.find_children("*","MeshInstance3D",true,false):
   if not obj.mesh:continue
   var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=obj.mesh;mm.instance_count=160;mm.visible_instance_count=0;var ni:=MultiMeshInstance3D.new();ni.multimesh=mm;structure.add_child(ni)
   if not bale_batches.has(lod):bale_batches[lod]=[]
   bale_batches[lod].append(mm)
  n.free()
func update_lod(force:bool=false)->void:
 if not rendered:return
 var camera:=get_viewport().get_camera_3d();var pos:=Vector3(0,1.6,8.0) if camera==null else to_local(camera.global_position)
 var count:int=stock.ledger.mass("hay-bank")/150;var near:Array=[];var far:Array=[]
 for i in range(count):
  var s:Dictionary=bale_slots[i]
  if estate_mode and camera:
   var world_pos:=to_global(s.position+Vector3(0,.34,0))
   var visible_slot:bool=camera.is_position_in_frustum(world_pos)
   if not visible_slot:
    for corner in [Vector3(-.9,-.38,-.68),Vector3(.9,-.38,.68),Vector3(-.9,.38,.68),Vector3(.9,.38,-.68)]:
     if camera.is_position_in_frustum(world_pos+corner):visible_slot=true;break
   if not visible_slot:continue
  if pos.distance_to(s.position)<(3.15 if estate_mode else 4.5):near.append(i)
  else:far.append(i)
 if not force and near==last_near and far==last_far:return
 last_near=near;last_far=far
 for lod in [1,2]:
  var slots:=near if lod==1 else far
  for mm:MultiMesh in bale_batches[lod]:
   for i in range(slots.size()):
    var index:int=slots[i];var s:Dictionary=bale_slots[index];var shade:float=.78+.20*(sin(float(index)*17.3)*.5+.5)
    mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,.025*sin(float(index)*3)),s.position));mm.set_instance_color(i,Color(shade,shade*.98,shade*.92))
   mm.visible_instance_count=slots.size()
func _process(dt:float)->void:
 lod_timer+=dt
 if lod_timer>(.16 if estate_mode else .35):lod_timer=0.;update_lod()
func refresh()->void:
 var count:int=stock.ledger.mass("hay-bank")/150
 hay_label.text="DRY STRAW  %d / 160 BALES\n%d kg"%[count,stock.ledger.mass("hay-bank")]
 var counts:Dictionary={}
 for i in range(count):
  var k:String=bale_slots[i].stack;counts[k]=int(counts.get(k,0))+1
 for k in stack_colliders:
  var c:CollisionShape3D=stack_colliders[k];var sh:=c.shape as BoxShape3D;var h:=float(counts.get(k,0))*.69;sh.size.y=maxf(.01,h);c.position.y=h*.5;c.set_deferred("disabled",h==0.)
 update_lod(true)
