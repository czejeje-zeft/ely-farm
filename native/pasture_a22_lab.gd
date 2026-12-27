extends Node3D
var field:PastureA22Field
var player:EstatePlayer
var cam:Camera3D
var detailed:bool
var rendered:bool
var out:String
var views:Dictionary={}
var route:Array=[]
var hud:Label
var fail:bool=false
var sky_material:PanoramaSkyMaterial
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";detailed="--pasture-detail" in OS.get_cmdline_user_args()
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/pasture-a22/"+("detail" if detailed else "eco"));DirAccess.make_dir_recursive_absolute(out)
 var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.83;sky_material=pm;sky.sky_material=pm;e.sky=sky
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#dbe4d9");e.ambient_light_energy=.46;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 if detailed and RenderingServer.get_current_rendering_method()=="forward_plus":e.ssao_enabled=true;e.ssao_radius=1.5;e.ssao_intensity=1.05;e.ssil_enabled=false
 var w:=WorldEnvironment.new();w.environment=e;add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-50,-38,0);sun.light_energy=.43;sun.light_color=Color("#f2f1e7");sun.shadow_enabled=true;sun.light_angular_distance=2.0;sun.directional_shadow_max_distance=28.;add_child(sun)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_4X if detailed else Viewport.MSAA_2X
 field=PastureA22Field.new();add_child(field);field.build(rendered,detailed)
 if rendered:
  add_context("res://assets/generated/pasture-a22/jacaranda-a22-lod"+("0" if detailed else "1")+".glb",Vector3(-4.1,field.height_at(-4.1,-3.4),-3.4),7.3,.30)
  add_context("res://assets/generated/tree-candidates/broadleaf-mid.glb",Vector3(5.5,field.height_at(5.5,-5.5),-5.5),5.9,-1.2)
  # Layered shade planting, deliberately clustered at the base instead of random isolated plants.
  var beds:=[[-3.0,-2.9,.48],[-3.7,-1.95,.36],[-4.65,-2.05,.42],[-5.15,-3.55,.45],[-3.25,-4.45,.32],[-4.35,-4.80,.41],[5.0,-4.85,.34],[6.2,-5.2,.40]]
  for i in range(beds.size()):
   var v:Array=beds[i];var x:float=v[0];var z:float=v[1];add_context("res://assets/generated/pasture-a22/fern-a22-v%d-lod%d.glb"%[i%2,0 if detailed else 1],Vector3(x,field.height_at(x,z),z),v[2],float(i)*2.37)
  for v in [[-3.0,-3.9],[-4.8,-2.65],[-4.9,-4.25]]:
   var x:float=v[0];var z:float=v[1];add_context("res://assets/generated/plant-a12/anthurium_botany_01_a-mid.glb",Vector3(x,field.height_at(x,z),z),.57,.7+x)
  for v in [[-3.4,-2.2],[-4.6,-3.9]]:
   var x:float=v[0];var z:float=v[1];add_context("res://assets/generated/plant-a12/calathea_orbifolia_01_a-mid.glb",Vector3(x,field.height_at(x,z),z),.68,1.3+x)
  var trees:=[Vector3(-29,0,-23),Vector3(-22,0,-37),Vector3(-17,0,-28),Vector3(-9,0,-32),Vector3(-5,0,-43),Vector3(4,0,-28),Vector3(11,0,-40),Vector3(18,0,-32),Vector3(26,0,-25)]
  for i in range(trees.size()):tree_card(i,trees[i],6.6+float(i%3)*1.3)
 player=EstatePlayer.new();player.position=Vector3(0,field.height_at(0,6.)+.10,6.0);player.interaction_enabled=false;add_child(player);player.set_orientation(0,-.08)
 cam=Camera3D.new();cam.fov=59;cam.near=.025;cam.far=100;add_child(cam)
 if "--pasture-play" in OS.get_cmdline_user_args():setup_hud()
 else:call_deferred("test")
func add_context(p:String,pos:Vector3,height:float,rot:float)->void:
 if not ResourceLoader.exists(p):return
 var scene:=load(p) as PackedScene;var n:=scene.instantiate() as Node3D;add_child(n);var first:=true;var bb:=AABB()
 for o in n.find_children("*","MeshInstance3D",true,false):
  var a:AABB=o.global_transform*o.get_aabb();bb=a if first else bb.merge(a);first=false
  for j in range(o.mesh.get_surface_count()):
   var m:=o.mesh.surface_get_material(j) as StandardMaterial3D
   if m:
    m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if p.contains("jacaranda") and m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:m.albedo_color*=Color(.82,.93,.75);m.backlight_enabled=true;m.backlight=Color(.16,.23,.10)
    if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.22
 if first:return
 var parent:=Node3D.new();parent.position=pos;parent.rotation.y=rot;add_child(parent);n.reparent(parent,false);var s:float=height/maxf(.01,bb.size.y);n.scale=Vector3.ONE*s;n.position=-Vector3(bb.get_center().x,bb.position.y,bb.get_center().z)*s
func tree_card(i:int,pos:Vector3,h:float)->void:
 # Source tree rendered orthographically from four directions; only in distant scenery.
 var metrics:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/pasture-a22/jacaranda-card-metrics.json"))
 for side in [0,1]:
  var file:="jacaranda-card-%d.png"%((i+side)%4);var tex:=load("res://assets/generated/pasture-a22/"+file) as Texture2D
  if tex==null:continue
  var item:Dictionary=metrics[file];var size:float=h*float(item.ortho_size_m)/float(item.source_bounds_m[1]);var quad:=QuadMesh.new();quad.size=Vector2(size,size);var n:=MeshInstance3D.new();n.mesh=quad;n.position=pos+Vector3(0,h*.5,0);n.rotation.y=side*PI*.5+.12*float(i%3);var m:=StandardMaterial3D.new();m.albedo_texture=tex;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;m.alpha_scissor_threshold=.34;m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.roughness=.95;m.albedo_color=Color("#c1c9b8");m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;n.material_override=m;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func go(z:float)->void:
 var steps:=0
 while absf(player.position.z-z)>.13 and steps<750:
  player.set_orientation(0,-.08);Input.action_press("forward");await get_tree().physics_frame;steps+=1
 Input.action_release("forward");player.velocity=Vector3.ZERO
 if absf(player.position.z-z)>=.25:fail=true;push_error("Displaced terrain route blocked");get_tree().quit(1);return
 route.append({"walk_goal_z":z,"actual_movement_position":[player.position.x,player.position.y,player.position.z],"physics_frames":steps})
func test()->void:
 await frames(14);await go(2.);await go(-2.);await go(-5.0);assert(not fail and absf(player.position.y-field.height_at(player.position.x,player.position.z))<.16)
 var result:Dictionary={"displacement_collision_route":route,"field":field.metrics(),"rendered":rendered,"quality":"detail" if detailed else "eco","renderer":RenderingServer.get_current_rendering_method(),"source":"Actual CC0 Grass001/004 PBR, grass path 2, previously verified Bermuda native sward, new source tuft accents, actual transparent far cards. Source turf material procedurally authored, not a photograph."}
 if rendered:
  player.set_control(false);await pictures();result.views=views
 var f:=FileAccess.open(out.path_join("metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("PASTURE_A22_ROUTE_OK ",field.metrics());get_tree().quit()
func pictures()->void:
 cam.make_current()
 for v in [["path-eye",Vector3(.2,1.68,6.15),Vector3(.15,.45,-4.)],["grass-macro",Vector3(2.9,.27,4.15),Vector3(2.7,.11,2.7)],["side-grazing",Vector3(2.2,.16,2.9),Vector3(1.75,.09,.8)],["tree-shade",Vector3(-1.8,1.42,2.9),Vector3(-4.3,1.25,-3.6)],["field-overview",Vector3(8.9,8.0,10.8),Vector3(0,.2,0.)],["forest-edge",Vector3(.2,1.68,6.15),Vector3(-1.7,.8,-4.)]]:
  if v[0]=="forest-edge":sky_material.panorama=load("res://assets/generated/lighting/rainforest_trail.hdr")
  cam.position=v[1];cam.look_at(v[2]);field.update_lod(true)
  for i in range(16):await RenderingServer.frame_post_draw
  var start:=Time.get_ticks_usec();var times:Array=[];var prev:=start
  for i in range(50):
   await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();times.append(float(now-prev)/1000.);prev=now
  var fps:=50./maxf(.001,float(Time.get_ticks_usec()-start)/1000000.);times.sort();var p95:float=times[mini(49,int(ceil(50*.95))-1)]
  var im:=get_viewport().get_texture().get_image();assert(im.save_png(out.path_join(v[0]+".png"))==OK);views[v[0]]={"fps_short_sample":fps,"p95_ms_short_sample":p95,"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"field":field.metrics(),"size":[im.get_width(),im.get_height()]}
func setup_hud()->void:
 var ui:=CanvasLayer.new();add_child(ui);hud=Label.new();hud.position=Vector2(24,24);ui.add_child(hud)
func _process(_delta:float)->void:
 if is_instance_valid(hud):hud.text="ELY FARM | A22 visual field\n"+("Detail" if detailed else "Eco")+" | "+str(Engine.get_frames_per_second())+" FPS\n"+str(field.metrics().grass_triangles)+" grass tris | WASD"
