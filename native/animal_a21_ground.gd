extends Node3D
class_name AnimalA21Ground
## A controlled test field, actual previously acquired CC0 grass/soil PBR and bounded native geometry.
var patches:Array[MultiMeshInstance3D]=[]
var last:=Vector2(INF,INF)
var enabled:bool=true
func build(rendered:bool)->void:
 var ground:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(1200,1000);ground.mesh=plane;ground.position.y=-.003;add_child(ground)
 var body:=StaticBody3D.new();body.position.y=-.063;var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(1200,.12,1000);c.shape=b;body.add_child(c);add_child(body)
 if not rendered:return
 var mat:=ShaderMaterial.new();mat.shader=load("res://animal_a21_field.gdshader")
 for key in ["leafy","sparse","mud"]:
  var dir:String="leafy_grass" if key=="leafy" else "sparse_grass" if key=="sparse" else "mud_forest"
  mat.set_shader_parameter(key,load("res://assets/generated/terrain-scans/"+dir+"/diffuse.jpg"));mat.set_shader_parameter(key+"_norm",load("res://assets/generated/terrain-scans/"+dir+"/nor_gl.jpg"))
 ground.material_override=mat
 for tier in ["near","mid"]:
  var pack:=load("res://assets/generated/foliage/grass-"+tier+".glb") as PackedScene;var n:=pack.instantiate()
  var source:MeshInstance3D=n.find_children("*","MeshInstance3D",true,false)[0]
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=source.mesh;mm.instance_count=160 if tier=="near" else 440
  for i in range(mm.mesh.get_surface_count()):
   var m:=mm.mesh.surface_get_material(i) as StandardMaterial3D
   if m:m.albedo_color=Color("#a6ad96");m.roughness=.86;m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;m.alpha_scissor_threshold=.45;m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.22
  var obj:=MultiMeshInstance3D.new();obj.multimesh=mm;obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(obj);patches.append(obj);n.free()
func update_patch(force:bool=false)->void:
 if patches.is_empty():return
 var cam:=get_viewport().get_camera_3d()
 if cam==null:return
 var point:=Vector2(cam.global_position.x,cam.global_position.z)
 if cam.global_position.y>8.0:
  for n in patches:n.multimesh.visible_instance_count=0
  last=Vector2(INF,INF);return
 if not force and point.distance_to(last)<1.8:return
 last=point
 for j in range(patches.size()):
  var mm:=patches[j].multimesh;var rng:=RandomNumberGenerator.new();rng.seed=abs(hash(Vector2(floor(point.x),floor(point.y))))+j*193;var count:=mm.instance_count
  for i in range(count):
   var p:=Vector2(rng.randf_range(-1,1),rng.randf_range(-1,1));p=p.normalized()*rng.randf_range(.18,4.2) if j==0 else p.normalized()*rng.randf_range(3.4,10.0)
   var sc:=rng.randf_range(.72,1.55);var height:=sc*rng.randf_range(.72,1.14);var rot:=rng.randf_range(0,TAU);var t:=Transform3D(Basis(Vector3.UP,rot).scaled(Vector3(sc,height,sc)),Vector3(point.x+p.x,.002,point.y+p.y));mm.set_instance_transform(i,t)
   var shade:=rng.randf_range(.73,1.0);mm.set_instance_color(i,Color(shade,shade,shade*.92))
  mm.visible_instance_count=count
func _process(_dt:float)->void:update_patch()
