extends Node3D
# Same independently rendered A54 blade meshes; local world tile streaming.
# Existing canonical crop, courtyard, road, ditch and pond mask remains exact.
const Field=preload("res://grass_a54_field.gd")
var previous:EstateGrassA50
var model:Node3D
var batches:Dictionary={}
var mats:Array[ShaderMaterial]=[]
var timer:float=0.
var last:=Vector3.INF
var lastdir:=Vector3.ZERO
var drawn:int=0
var triangle_count:int=0
var optimized_visuals:bool=false
func setup(old:EstateGrassA50)->void:
 previous=old;model=Field.new();model.lawn=false;add_child(model);model.process_mode=Node.PROCESS_MODE_DISABLED
 for v in range(4):
  for l in range(3):
   var key:=str(v)+":"+str(l);var mesh:ArrayMesh=model.mesh_for(v,l);var mat:=ShaderMaterial.new();mat.shader=preload("res://grass_a54_leaf.gdshader");mat.set_shader_parameter("leaf_color",load("res://assets/generated/grass-a24/bermuda-leaf-%d-color.png"%(9+v%2)));mat.set_shader_parameter("leaf_normal",load("res://assets/generated/grass-a24/bermuda-leaf-%d-normal.png"%(9+v%2)));mat.set_shader_parameter("lod",float(l));mesh.surface_set_material(0,mat);mats.append(mat)
   var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=[170,330,1100][l];mm.visible_instance_count=0;var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.layers=PlanarReflectionA29.GROUND_LAYER;add_child(n);batches[key]=mm
 refresh(true)
func jitter(x:int,y:int)->float:return fposmod(sin(float(x)*17.75+float(y)*79.44)*43758.5453,1.)
func refresh(force:bool=false)->void:
 var cam:=get_viewport().get_camera_3d();if not cam:return
 var c:=cam.global_position;var dir:Vector3=-cam.global_basis.z
 if not force and c.distance_to(last)<.34 and dir.dot(lastdir)>.987:return
 last=c;lastdir=dir;drawn=0;triangle_count=0;var used:Dictionary={};for k in batches:used[k]=0
 var ix:=floori(c.x/.50);var iz:=floori(c.z/.50)
 for i in range(-32,33):
  for j in range(-32,33):
   var p:=Vector2((ix+i+.5)*.50,(iz+j+.5)*.50);var d:=p.distance_to(Vector2(c.x,c.z));if d>15.8 or (not optimized_visuals and not previous.patch_allowed(p)):continue
   var world:=Vector3(p.x,.045 if p.x+200.<400. else -.086,p.y);var rnd:=jitter(ix+i,iz+j)
   if d>1.4 and not cam.is_position_in_frustum(world+Vector3.UP*.12):
    var visible_tile:=false;for o in [Vector3(-.35,.1,-.35),Vector3(.35,.1,.35),Vector3(.35,.1,-.35),Vector3(-.35,.1,.35)]:
     if cam.is_position_in_frustum(world+o):visible_tile=true;break
    if not visible_tile:continue
   if optimized_visuals and not previous.patch_allowed(p):continue
   var lod:int=0 if d<2.0+rnd*.45 else 1 if d<5.1+rnd*.8 else 2
   if d>10.5 and rnd<smoothstep(10.5,15.8,d):continue
   var key:=str(posmod((ix+i)*3+iz+j,4))+":"+str(lod);var mm:MultiMesh=batches[key];var q:int=used[key];if q>=mm.instance_count:continue
   var wild:bool=p.x+200.>400.;var h:float=(1.3 if wild else .85)+rnd*.53;mm.set_instance_transform(q,Transform3D(Basis(Vector3.UP,rnd*TAU).scaled(Vector3(1.,h,1.)),world));used[key]+=1;drawn+=1;triangle_count+=int(model.mesh_stats[key].triangles)
 for k in batches:batches[k].visible_instance_count=used[k]
func _process(dt:float)->void:
 timer+=dt;if timer>.16:timer=0.;refresh()
