extends Node3D
const Ground=preload("res://ground_a57.gd")
const Grass=preload("res://grass_a54_field.gd")
var ground:GroundA57
var old:MeshInstance3D
var grass:Node3D
var stone_nodes:Array[Node3D]=[]
var camera:Camera3D
var environment:Environment
var sun:DirectionalLight3D
var positions:=PackedVector4Array()
var beds:=PackedVector4Array()
var pools:=PackedVector4Array()
func _ready()->void:
 var e:=WorldEnvironment.new();environment=Environment.new();e.environment=environment;environment.background_mode=Environment.BG_COLOR;environment.background_color=Color("#b7c6cc");environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.ambient_light_color=Color("#e0e5dd");environment.ambient_light_energy=.34;add_child(e)
 sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-47,-47,0);sun.light_energy=.72;sun.shadow_enabled=true;sun.directional_shadow_max_distance=15.;sun.shadow_blur=1.4;add_child(sun)
 camera=Camera3D.new();camera.current=true;camera.fov=63.;add_child(camera);camera.position=Vector3(-4.8,1.65,9.1);camera.look_at(Vector3(-3.65,.18,4.5),Vector3.UP)
 ground=Ground.new();ground.lab=true;add_child(ground);beds.resize(18);beds[0]=Vector4(1.8,15.,1.3,1.25);beds[1]=Vector4(6.0,16.5,1.,1.0);for i in range(2,18):beds[i]=Vector4(-99.,-99.,1.,1.)
 pools.resize(4)
 for j in range(4):pools[j]=Vector4(-99.,-99.,1.,1.)
 positions.resize(19);var pack:=load("res://assets/generated/courtyard-a23/rock_09-v0-lod1.glb") as PackedScene
 for i in range(10):
  var z:float=3.0+float(i)*.63;var px:float=3.35+.70*sin(maxf(0.,z+9.-13.)*.27)-7.5;var holder:=Node3D.new();holder.position=Vector3(px,-.008,z);holder.rotation.y=PI*.5+PI*float(i%2)+sin(i*13.1)*.065;add_child(holder);var n:Node3D=pack.instantiate();holder.add_child(n);var bb:AABB;var first=true
  for mi in n.find_children("*","MeshInstance3D",true,false):var b:AABB=(holder.global_transform.affine_inverse()*mi.global_transform)*mi.get_aabb();bb=b if first else bb.merge(b);first=false
  var scale:=Vector3(.56+sin(i*2.4)*.05,.034,1.18+sin(i)*.08)/bb.size;n.scale=scale;n.position=-Vector3(bb.get_center().x,bb.position.y,bb.get_center().z)*scale;stone_nodes.append(n);positions[i]=Vector4(px+7.5,z+9.,.64,.32)
 for i in range(10,19):positions[i]=Vector4(-99,-99,0,0)
 # Matched old A54 material, no new geometry, same camera/sun/grass placement.
 ground.stone_sites=positions;var m:=ground.make_material(Vector2.ZERO,beds,pools);var old_params:Dictionary={};for item in m.shader.get_shader_uniform_list():old_params[item.name]=m.get_shader_parameter(item.name)
 m.shader=load("res://courtyard_a54_ground.gdshader");for item in m.shader.get_shader_uniform_list():
  if old_params.has(item.name):m.set_shader_parameter(item.name,old_params[item.name])
 old=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(10.,8.);old.mesh=plane;old.material_override=m;old.position=Vector3(-3.,0.,5.5);add_child(old)
 grass=Grass.new();grass.lawn=true;grass.position=Vector3(-3.,.003,5.5);add_child(grass);grass.setup(10.,8.,false,func(p:Vector3)->bool:
  var w:=grass.position+p;var x:float=3.35+.70*sin(maxf(0.,w.z+9.-13.)*.27)-7.5;return absf(w.x-x)>.76)
 call_deferred("test")
func capture(p:String,name:String)->void:
 var sites=[{"at":Vector3(-4.8,1.65,9.1),"target":Vector3(-3.65,.25,4.5)},{"at":Vector3(-4.8,.40,7.3),"target":Vector3(-3.9,.035,6.2)},{"at":Vector3(-1.0,.65,6.0),"target":Vector3(-3.0,.05,5.4)}]
 var i:int=0;for s in sites:
  camera.position=s.at;camera.look_at(s.target,Vector3.UP);grass.refresh(true);for j in range(30):await RenderingServer.frame_post_draw
  assert(get_viewport().get_texture().get_image().save_png(p.path_join(name+"-"+str(i)+".png"))==OK);i+=1
func test()->void:
 var p:=ProjectSettings.globalize_path("res://../qa/quality/M1/ground-a57/rev4/"+RenderingServer.get_current_rendering_method());DirAccess.make_dir_recursive_absolute(p);await capture(p,"a54-before")
 old.hide();ground.add_terrain(Vector2(-8.,1.5),Vector2(10.,8.),beds,pools,true);ground.add_ground_details()
 for item in grass.sites:
  var v:Vector3=item.position;var w:=grass.position+v;v.y=ground.height_at(w.x,w.z)-.005;item.position=v
 ground.upgrade_grass_geometry(grass,true)
 for n in grass.find_children("*","MultiMeshInstance3D",true,false):
  var mat:=n.multimesh.mesh.surface_get_material(0) as ShaderMaterial;if int(mat.get_shader_parameter("lod"))==0:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 for n in stone_nodes:n.scale.y*=1.85;n.position.y*=1.85;n.position.y-=.009
 await capture(p,"a57-after");var f:=FileAccess.open(p.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_native":true,"capture_count":6,"terrain":ground.proof(),"source_scan_stones":stone_nodes.size(),"grass_sites":grass.sites.size(),"real_collision":ground.mesh_node.get_child_count()>0},"\t"));f.close();print("A57_GROUND_LAB_PASS ",ground.proof());get_tree().quit()
