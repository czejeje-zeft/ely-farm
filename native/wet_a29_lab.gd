extends Node3D
# Independent actual source material and reflected camera specimen.
var cam:Camera3D
var mirror:PlanarReflectionA29
var ground_mats:Array[ShaderMaterial]=[]
var water:ShaderMaterial
var puddle:MeshInstance3D
var marker:MeshInstance3D
var out:String
var state:=SurfaceMoistureA29.new()
var result:Dictionary={}
func material(path:String,rough:float,absorb:float,uv:float)->ShaderMaterial:
 var m:=ShaderMaterial.new();m.shader=load("res://wet_surface_a29.gdshader");m.set_shader_parameter("base_map",load(path+"/diffuse.jpg"));m.set_shader_parameter("normal_map",load(path+"/nor_gl.jpg"));m.set_shader_parameter("dry_roughness",rough);m.set_shader_parameter("absorption",absorb);m.set_shader_parameter("uv_scale",uv)
 if ResourceLoader.exists(path+"/rough.jpg"):m.set_shader_parameter("rough_map",load(path+"/rough.jpg"));m.set_shader_parameter("use_rough_map",true)
 ground_mats.append(m);return m
func block(pos:Vector3,size:Vector3,mat:Material,layer:int=1)->MeshInstance3D:
 var node:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;node.mesh=b;node.material_override=mat;node.position=pos;node.layers=layer;add_child(node);return node
func _ready()->void:
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/wet-a29/specimen");DirAccess.make_dir_recursive_absolute(out)
 var env:=Environment.new();env.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pan:=PanoramaSkyMaterial.new();pan.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pan.energy_multiplier=.75;sky.sky_material=pan;env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#dce1d6");env.ambient_light_energy=.42;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;var w:=WorldEnvironment.new();w.environment=env;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48,-30,0);sun.light_color=Color("#f4eee5");sun.light_energy=.44;sun.shadow_enabled=true;sun.directional_shadow_max_distance=24.;add_child(sun)
 var soil:=material("res://assets/generated/courtyard-ground/Ground037",.93,.56,.76);var stone:=material("res://assets/generated/house-materials/rock_01",.84,.46,1.0);var wood:=material("res://assets/generated/house-a15/materials/wood_floor",.78,.34,1.4)
 soil.set_shader_parameter("dry_tint",Color(.68,.59,.48));wood.set_shader_parameter("dry_tint",Color(.82,.77,.68));stone.set_shader_parameter("dry_tint",Color(.83,.83,.80))
 block(Vector3(0,-.15,0),Vector3(12,.30,11),soil,PlanarReflectionA29.GROUND_LAYER)
 block(Vector3(-3.,.035,0),Vector3(2.7,.07,5.7),stone,PlanarReflectionA29.GROUND_LAYER)
 block(Vector3(3.2,.035,0),Vector3(2.4,.07,5.7),wood,PlanarReflectionA29.GROUND_LAYER)
 var timber:=StandardMaterial3D.new();timber.albedo_texture=load("res://assets/generated/house-a15/materials/wood_floor/diffuse.jpg");timber.normal_enabled=true;timber.normal_texture=load("res://assets/generated/house-a15/materials/wood_floor/nor_gl.jpg");timber.roughness=.77;timber.uv1_triplanar=true;timber.uv1_world_triplanar=true
 for x in [-3.3,3.3]:block(Vector3(x,1.4,-3.4),Vector3(.22,2.8,.22),timber)
 block(Vector3(0,2.8,-3.4),Vector3(6.9,.25,.23),timber)
 var tree:=TreeA26.new();tree.position=Vector3(-2.0,0,-4.6);add_child(tree);tree.build("island_tree_01",5.1,false)
 var plant:=load("res://assets/generated/plant-a12/calathea_orbifolia_01_a-mid.glb") as PackedScene;assert(plant!=null)
 for v in [Vector3(-4.6,0,1.7),Vector3(4.7,0,-2.7)]:
  var n:=plant.instantiate() as Node3D;n.position=v;add_child(n)
 var red:=StandardMaterial3D.new();red.albedo_color=Color(1.,.012,.008);red.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 marker=block(Vector3(.35,1.1,-2.2),Vector3(.34,.34,.34),red)
 cam=Camera3D.new();cam.near=.04;cam.far=60.;cam.fov=57.;add_child(cam);cam.position=Vector3(4.2,2.65,6.6);cam.look_at(Vector3(0,.35,-.1));cam.make_current()
 mirror=PlanarReflectionA29.new();add_child(mirror);mirror.setup(cam,.012,Vector2i(512,roundi(512.*get_viewport().get_visible_rect().size.y/get_viewport().get_visible_rect().size.x)));mirror.active=false
 puddle=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(3.25,2.25);puddle.mesh=plane;puddle.position=Vector3(0,.012,.2);puddle.layers=PlanarReflectionA29.WATER_LAYER;puddle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;water=ShaderMaterial.new();water.shader=load("res://planar_puddle_a29.gdshader");water.set_shader_parameter("reflected_view",mirror.texture());puddle.material_override=water;puddle.hide();add_child(puddle)
 call_deferred("review")
func apply_moisture()->void:
 for m in ground_mats:m.set_shader_parameter("wetness",state.saturation)
 water.set_shader_parameter("wetness",state.ponding);puddle.visible=state.ponding>.20
func capture(name:String)->void:
 if DisplayServer.get_name()=="headless":return
 mirror.sync();for i in range(10):await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image();assert(im.save_png(out.path_join(name+".png"))==OK)
func projection_check(name:String)->Dictionary:
 mirror.sync();var p:=marker.global_position;var reflected:=Vector3(p.x,mirror.plane_height*2.-p.y,p.z);var main_uv:=cam.unproject_position(reflected)/get_viewport().get_visible_rect().size;var reflected_uv:=mirror.reflected_camera.unproject_position(p)/Vector2(mirror.view.size);var match_uv:=Vector2(reflected_uv.x,1.-reflected_uv.y);var err:float=main_uv.distance_to(match_uv);assert(err<.003,"planar geometric alignment")
 var data:Dictionary={"name":name,"projected_virtual_uv":[main_uv.x,main_uv.y],"reflected_camera_uv":[reflected_uv.x,reflected_uv.y],"uv_error":err,"mirrored_camera_position":[mirror.reflected_camera.global_position.x,mirror.reflected_camera.global_position.y,mirror.reflected_camera.global_position.z]}
 if DisplayServer.get_name()!="headless":
  for i in range(6):await RenderingServer.frame_post_draw
  var im:=mirror.texture().get_image();assert(im.save_png(out.path_join(name+"-reflection-buffer.png"))==OK);var sum:=Vector2.ZERO;var count:int=0
  for y in range(im.get_height()):
   for x in range(im.get_width()):
    var c:Color=im.get_pixel(x,y)
    if c.r>.65 and c.g<.27 and c.b<.27:sum+=Vector2(x,y);count+=1
  assert(count>5,"actual red source geometry reflected, not a static image");var center:Vector2=sum/float(count)/Vector2(im.get_size());assert(center.distance_to(reflected_uv)<.045,"actual reflected pixel agrees with mirrored projection");data.red_pixels=count;data.actual_red_centroid_uv=[center.x,center.y];data.pixel_error=center.distance_to(reflected_uv)
 return data
func review()->void:
 result["projection_1"]=await projection_check("camera-1");cam.position=Vector3(-3.8,2.15,6.4);cam.look_at(Vector3(0,.3,-.1));result["projection_2"]=await projection_check("camera-2")
 marker.hide();cam.position=Vector3(4.2,2.65,6.6);cam.look_at(Vector3(0,.35,-.1));apply_moisture();await capture("01-dry-materials")
 var sheltered:=SurfaceMoistureA29.new();for i in range(24):state.advance(1.,1.);sheltered.advance(1.,1.,1.)
 assert(state.saturation>.95 and state.ponding>.8 and sheltered.saturation<.001);result["wet_state"]=state.state();result["sheltered"]=sheltered.state();apply_moisture();await capture("02-wet-materials-reflection")
 cam.position=Vector3(.3,.73,3.15);cam.look_at(Vector3(0,.01,-.8));await capture("03-grazing-angle")
 var restored:=SurfaceMoistureA29.new();assert(restored.restore(state.state()) and absf(restored.ponding-state.ponding)<.0001);state.advance(120.,0.);assert(state.saturation<.20 and state.ponding<.10);result["drying_after_120_game_min"]=state.state();apply_moisture();await capture("04-after-drying")
 result["actual_reflection_updates"]=mirror.updates;result["renderer"]=RenderingServer.get_current_rendering_method();var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("WET_A29_SPECIMEN_OK ",result);get_tree().quit()
