extends Node3D
# Actual measured house and courtyard candidate, separate from the production game.
const A22:String="res://assets/generated/pasture-a22/"
const A23:String="res://assets/generated/courtyard-a23/"
const PLANTS:String="res://assets/generated/plant-a12/"
const BEDS:Array=[Vector4(-2.35,7.1,2.4,3.9),Vector4(-2.1,13.5,2.1,2.3),Vector4(1.0,17.3,1.8,2.1),Vector4(5.85,15.6,1.15,1.55),Vector4(5.85,11.65,1.05,.78),Vector4(16.55,8.9,1.55,5.8),Vector4(10.6,21.0,4.1,2.6),Vector4(2.5,-2.0,3.8,1.45),Vector4(-6.9,17.0,2.6,3.0),Vector4(2.5,24.0,3.5,2.2)]
var house:HouseA23Builder
var player:EstatePlayer
var camera:Camera3D
var garden:Node3D
var rendered:bool
var high:bool
var out:String
var rng:=RandomNumberGenerator.new()
var tree_count:int=0
var plant_count:int=0
var grass_count:int=0
var rock_count:int=0
var flower_count:int=0
var stone_positions:Array[Vector3]=[]
var route:Array=[]
var views:Dictionary={}
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";high="--courtyard-detail" in OS.get_cmdline_user_args()
 out=ProjectSettings.globalize_path("res://../qa/quality/M1/courtyard-a23/"+("detail" if high else "eco"));DirAccess.make_dir_recursive_absolute(out)
 rng.seed=712323
 var env:=Environment.new();env.background_mode=Environment.BG_SKY
 var sky:=Sky.new();var pano:=PanoramaSkyMaterial.new();pano.panorama=load(A23+"courtyard-sky.hdr");pano.energy_multiplier=1.03;sky.sky_material=pano;env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;env.ambient_light_color=Color("#d1dacf");env.ambient_light_energy=.80;env.ambient_light_sky_contribution=.9;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 if RenderingServer.get_current_rendering_method()=="forward_plus":
  env.ssao_enabled=true;env.ssao_radius=.8;env.ssao_intensity=1.15;env.ssil_enabled=true;env.ssil_intensity=.65
  env.glow_enabled=true;env.glow_intensity=.25
 var world:=WorldEnvironment.new();world.environment=env;add_child(world)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-52.2,-36.,0.);sun.light_energy=.52;sun.light_color=Color("#fff2dc");sun.shadow_enabled=true;sun.light_angular_distance=3.0;sun.directional_shadow_max_distance=24;add_child(sun)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_4X if high else Viewport.MSAA_2X
 house=HouseA23Builder.new();add_child(house);house.build()
 garden=Node3D.new();garden.name="Layered privacy garden";add_child(garden)
 terrain()
 stepping_stones()
 if rendered:
  landscape()
  lawn()
 player=EstatePlayer.new();player.position=house.at(3.35,18.2,.17);player.interaction_enabled=true;add_child(player);player.set_orientation(0,-.05)
 camera=Camera3D.new();camera.fov=63;camera.near=.035;camera.far=100;add_child(camera)
 if "--courtyard-play" not in OS.get_cmdline_user_args():call_deferred("verify")
func bed_mask(p:Vector2)->float:
 var highest:float=0.
 for b:Vector4 in BEDS:
  var dis:float=((p-Vector2(b.x,b.y))/Vector2(b.z,b.w)).length()
  highest=maxf(highest,1.-smoothstep(.82,1.06,dis))
 return highest
func occupied(p:Vector2)->bool:
 if p.x>=-.42 and p.x<=15.42 and p.y>=-.42 and p.y<=9.45:return true
 if p.x>=6.5 and p.x<=15.42 and p.y>=9 and p.y<=18.5:return true
 if p.x>=-.25 and p.x<=7.2 and p.y>=8.85 and p.y<=11.5:return true
 if p.x>=6.3 and p.x<=9.65 and p.y>=13.1 and p.y<=14.5:return true
 if p.y>=11.0 and p.y<=25.0 and absf(p.x-path_x(p.y))<.93:return true
 return false
func path_x(z:float)->float:
 return 3.35+.70*sin(maxf(0.,z-13.)*.27)
func terrain()->void:
 var m:=ShaderMaterial.new();m.shader=load("res://courtyard_a23_ground.gdshader")
 for pair in [["lawn_color",A22+"Grass001-color.jpg"],["lawn_normal",A22+"Grass001-normalgl.jpg"],["grass_color",A22+"Grass004-color.jpg"],["grass_normal",A22+"Grass004-normalgl.jpg"],["soil_color","res://assets/generated/courtyard-ground/Ground037/diffuse.jpg"],["soil_normal","res://assets/generated/courtyard-ground/Ground037/nor_gl.jpg"]]:m.set_shader_parameter(pair[0],load(pair[1]))
 m.set_shader_parameter("beds",PackedVector4Array(BEDS))
 house.body_box(garden,Vector3(90.,.10,90.),Vector3(0,-.05,0),m)
func stone_material()->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_texture=load("res://assets/generated/house-materials/rock_01/diffuse.jpg");m.normal_enabled=true;m.normal_texture=load("res://assets/generated/house-materials/rock_01/nor_gl.jpg");m.normal_scale=.6;m.roughness=.92;m.albedo_color=Color("#aeaaa0");m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*.9
 return m
func stepping_stones()->void:
 # Actual scanned slate source rock_09. Flattened/partly embedded as a visual
 # paver at measured 0.5ÃƒÂ¢Ã¢â€šÂ¬Ã¢â‚¬Å“0.7 m depth, not claimed as a true surveyed path.
 # Continuously walkable base collider; visible upper relief <= 2.5 cm.
 for i in range(19):
  var z:=12.18+float(i)*.69;var pos:=house.at(path_x(z)+rng.randf_range(-.07,.07),z,-.008)
  if rendered:
   var pack:=load(A23+"rock_09-v0-lod"+("0" if high else "1")+".glb") as PackedScene;var n:=pack.instantiate() as Node3D;var holder:=Node3D.new();holder.position=pos;holder.rotation.y=PI*.5+PI*float(i%2)+rng.randf_range(-.075,.075);garden.add_child(holder);holder.add_child(n)
   var first:=true;var bb:=AABB()
   for o in n.find_children("*","MeshInstance3D",true,false):
    var a:AABB=(holder.global_transform.affine_inverse()*o.global_transform)*o.get_aabb();bb=a if first else bb.merge(a);first=false
   assert(not first)
   var target:=Vector3(rng.randf_range(.51,.66),.034,rng.randf_range(1.10,1.33));var scale:=target/bb.size;n.scale=scale;n.position=-Vector3(bb.get_center().x,bb.position.y,bb.get_center().z)*scale
  stone_positions.append(pos)
 # Physical beveled approach bridging the actual 12cm raised deck without a jump.
 var ramp:=SurfaceTool.new();ramp.begin(Mesh.PRIMITIVE_TRIANGLES);ramp.set_material(house.mats["timber"])
 var pts:=[house.at(2.52,12.0,.003),house.at(4.18,12.0,.003),house.at(4.18,11.38,.12),house.at(2.52,11.38,.12)]
 for k in [0,1,2,0,2,3]:ramp.set_uv(Vector2(pts[k].x,pts[k].z));ramp.add_vertex(pts[k])
 ramp.generate_normals();ramp.generate_tangents();var m:=MeshInstance3D.new();m.mesh=ramp.commit();garden.add_child(m);m.create_trimesh_collision();var rb:=m.get_child(0) as StaticBody3D;var cs:=rb.get_child(0) as CollisionShape3D;var shape:=cs.shape as ConcavePolygonShape3D;shape.backface_collision=true
func model(path:String,pos:Vector3,height:float,rotation:float,is_tree:bool=false)->void:
 if not ResourceLoader.exists(path):push_error("Missing model "+path);return
 var src:=load(path) as PackedScene;var parent:=Node3D.new();parent.position=pos;parent.rotation.y=rotation;garden.add_child(parent);var node:=src.instantiate() as Node3D;parent.add_child(node);var bb:=AABB();var first:=true
 for o in node.find_children("*","MeshInstance3D",true,false):
  var a:AABB=o.global_transform*o.get_aabb();a.position-=pos
  bb=a if first else bb.merge(a);first=false
  for j in range(o.mesh.get_surface_count()):
   var m:=o.mesh.surface_get_material(j) as StandardMaterial3D
   if m:
    m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
     m.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE;m.alpha_antialiasing_edge=.2
     m.backlight_enabled=true;m.backlight=Color(.13,.20,.09)
 if first:return
 # Local bounds before rotation; use actual descendant transform by inverse parent.
 first=true
 for o in node.find_children("*","MeshInstance3D",true,false):
  var a:AABB=(parent.global_transform.affine_inverse()*o.global_transform)*o.get_aabb();bb=a if first else bb.merge(a);first=false
 var s:float=height/maxf(.02,bb.size.y);node.scale=Vector3.ONE*s;node.position=-Vector3(bb.get_center().x,bb.position.y,bb.get_center().z)*s
 if not is_tree and not high and height<.72:
  for o in node.find_children("*","MeshInstance3D",true,false):o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if is_tree:
  tree_count+=1
  if not high and Vector2(pos.x+3.5,pos.z-4.).length()>15.:
   for o in node.find_children("*","MeshInstance3D",true,false):o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 else:plant_count+=1
func landscape()->void:
 # Trees intentionally off the circulation route, not in front of doors, with canopy shading and private outer screen.
 var trees:=[[-3.0,6.3,8.3,0],[-5.2,17.5,7.4,1],[10.45,21.3,8.2,0],[20.1,10.2,7.0,1],[4.5,-4.2,7.5,1],[-9.3,18.6,8.9,1],[2.8,24.1,6.6,1],[17.6,-2.8,7.2,1]]
 for i in range(trees.size()):
  var a:Array=trees[i];var path:=A22+"jacaranda-a22-lod"+("0" if high else "1")+".glb" if a[3]==0 else "res://assets/generated/tree-candidates/broadleaf-mid.glb"
  if not high and i in [3,4,5,7]:
   card_tree(i,house.at(a[0],a[1]),a[2],true);tree_count+=1
  else:model(path,house.at(a[0],a[1],.015),a[2],float(i)*1.89,true)
 # Multi-layer foliage masses around visible trees and service side, never scatter plants over the entire lawn.
 for j in range(BEDS.size()):
  var b:Vector4=BEDS[j];var count:int=9 if j in [0,1,5,6,8] else 6
  for i in range(count):
   var angle:=float(i)*2.399+rng.randf_range(-.21,.21);var rr:=sqrt(float(i+.6)/float(count))*.71
   var p:=Vector2(b.x+cos(angle)*b.z*rr,b.y+sin(angle)*b.w*rr)
   if occupied(p):continue
   var a:=i%5;var path:String=A22+"fern-a22-v%d-lod1.glb"%(i%2) if a==0 or a==3 else PLANTS+"calathea_orbifolia_01_a-mid.glb" if a==1 else PLANTS+"anthurium_botany_01_b-mid.glb" if a==2 else A22+"shrub-a22-v0-lod1.glb"
   var h:float=rng.randf_range(.42,.68) if a!=4 else rng.randf_range(.6,.95)
   model(path,house.at(p.x,p.y,.009),h,rng.randf_range(0,TAU))
 # Individually reviewed scan assets: use rock 09 only for pavers, keep other
 # rocky shapes as accents with appropriate scale and root/ground embed.
 for i in range(9):
  var v:Array=[[-2.85,12.2,.32],[-1.3,13.8,.25],[-3.15,8.5,.50],[1.3,16.1,.36],[5.65,16.2,.23],[5.45,11.65,.18],[10.5,21.5,.70],[-5.2,17.4,.55],[-3.9,14.5,.38]][i]
  var path:=A23+"rock_moss_set_01-v%d-lod1.glb"%(i%6) if i!=6 else A23+"boulder_01-v0-lod1.glb"
  model(path,house.at(v[0],v[1],-.075),v[2],float(i)*.71);rock_count+=1
 # Gazania is an ornamental visual candidate, not a proven local horticulture recommendation.
 # Group actual blooming variants around brighter outer edges and never on the walking strip.
 for j in range(4):
  var b:Vector2=[Vector2(-1.3,12.9),Vector2(1.25,16.4),Vector2(5.5,15.45),Vector2(5.55,11.72)][j]
  for i in range(6):
   var a:float=float(i)*2.399;var rr:float=.17+.09*i
   var p:=b+Vector2(cos(a),sin(a))*rr
   if occupied(p):continue
   var h:float=rng.randf_range(.21,.32);model(A23+"flower_gazania-v%d-lod1.glb"%(4+i%4),house.at(p.x,p.y,-h*.12),h,angle_for(i,j));flower_count+=1
 # Outer boundary understory screen, irregular/tree-card distant background, not a fake near tree.
 for i in range(24):
  var ang:float=float(i)*TAU/24.+rng.randf_range(-.06,.06);var r:float=rng.randf_range(25.,36.);var x:=7.5+cos(ang)*r;var z:=9.+sin(ang)*r;var h:=7.+float(i%4)*1.3
  card_tree(i,house.at(x,z),h,false)
func angle_for(i:int,j:int)->float:
 return float(i)*1.7+float(j)*.9
func card_tree(i:int,pos:Vector3,h:float,broadleaf:bool)->void:
 for axis in range(2):
  var tex:Texture2D=load("res://assets/generated/tree-candidates/broadleaf-card-%d.png"%((i+axis)%4)) if broadleaf else load(A22+"jacaranda-card-%d.png"%((i+axis)%4))
  var mesh:=QuadMesh.new();mesh.size=Vector2(h*1.44,h*1.44);var n:=MeshInstance3D.new();n.mesh=mesh;n.position=pos+Vector3.UP*h*.5;n.rotation.y=float(axis)*PI*.5+float(i%3)*.35
  var m:=StandardMaterial3D.new();m.albedo_texture=tex;m.albedo_color=Color("#a9b2a0");m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;m.alpha_scissor_threshold=.35;m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.roughness=1.;n.material_override=m;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;garden.add_child(n)

func lawn()->void:
 # Only true grass meshes around camera-accessible court and footpath; terrain texture carries outer area.
 var helper:=PastureA22Field.new();var mat:=helper.blade_mat(load(A22+"bermuda-dilated-alpha.png"),load(A22+"bermuda-dilated-normal.jpg"),.16,false);helper.free();mat.shader=load("res://courtyard_a23_blade.gdshader");mat.set_shader_parameter("atlas",load(A22+"bermuda-dilated-alpha.png"));mat.set_shader_parameter("atlas_normal",load(A22+"bermuda-dilated-normal.jpg"));mat.set_shader_parameter("tuft_height",.16)
 var step:float=.33 if high else .42
 for v in range(2):
  var path:=PLANTS+"bermuda-sward-%d-%s.glb"%[v,"mid" if high else "low"]
  var src:Node=load(path).instantiate();var sm:MeshInstance3D=src.find_children("*","MeshInstance3D",true,false)[0];var mesh:=sm.mesh as ArrayMesh
  mesh=mesh.duplicate();for i in range(mesh.get_surface_count()):mesh.surface_set_material(i,mat)
  var placements:Array[Transform3D]=[];var colors:Array[Color]=[]
  for x in range(ceili(13.0/step)):
   for z in range(ceili(14.0/step)):
    if (x+z)%2!=v:continue
    var p:=Vector2(-4.1+x*step+rng.randf_range(-.09,.09),10.+z*step+rng.randf_range(-.09,.09))
    if occupied(p) or bed_mask(p)>.68:continue
    var sc:float=rng.randf_range(.9,1.16);var b:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(sc,.68*sc,sc));placements.append(Transform3D(b,house.at(p.x,p.y,.005)));var c:=rng.randf_range(.85,1.04);colors.append(Color(c,c,c*.95))
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=mesh;mm.instance_count=placements.size()
  for k in range(placements.size()):mm.set_instance_transform(k,placements[k]);mm.set_instance_color(k,colors[k])
  var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;garden.add_child(n);grass_count+=placements.size();src.free()
func walk_to(x:float,z:float,label:String)->void:
 var goal:=house.at(x,z);var n:int=0
 while Vector2(player.position.x-goal.x,player.position.z-goal.z).length()>.18 and n<540:
  var d:=goal-player.position;player.set_orientation(atan2(-d.x,-d.z),0);Input.action_press("forward");await get_tree().physics_frame;n+=1
 Input.action_release("forward");player.velocity.x=0;player.velocity.z=0
 if Vector2(player.position.x-goal.x,player.position.z-goal.z).length()>=.27:
  push_error("A23 route blocked "+label+" at "+str(player.position)+" goal "+str(goal));get_tree().quit(1);return
 route.append({"event":label,"position":Array([player.position.x,player.position.y,player.position.z]),"input_frames":n})
func verify()->void:
 for i in range(15):await get_tree().physics_frame
 await walk_to(3.9,15.0,"stone approach")
 await walk_to(3.35,11.7,"near deck")
 await walk_to(3.35,10.14,"entry")
 player.set_orientation(0,-.08)
 for i in range(8):await get_tree().physics_frame
 var door:=house.doors["front-entry"] as EstateDoor
 assert(player.focused_interactable==door,"front entry focus")
 Input.action_press("interact");for i in range(3):await get_tree().physics_frame
 Input.action_release("interact");for i in range(76):await get_tree().physics_frame
 assert(door.opened and not door.moving);route.append({"event":"actual E front door opened"})
 await walk_to(3.35,8.1,"living arrival")
 if rendered:
  player.set_control(false);camera.make_current()
  for a in [["reference-angle",[-5.,15.,2.25],[5.,6.7,1.9]],["garden-approach",[3.7,19.3,1.65],[3.2,8.8,1.72]],["shaded-deck",[.35,12.3,1.5],[4.5,8.4,1.55]],["ground-contact",[2.1,16.7,.29],[3.75,15.0,.03]],["inside-entry",[3.35,10.2,1.8],[3.1,6.3,1.04]],["roof-terrace",[11.9,16.7,4.78],[10.3,11.85,3.85]],["garden-overview",[-5.5,23.5,10.4],[6.5,10.,1.]]]:
   var p:Array=a[1];var t:Array=a[2];camera.position=house.at(p[0],p[1],p[2]);camera.look_at(house.at(t[0],t[1],t[2]))
   for i in range(12):await RenderingServer.frame_post_draw
   var start:=Time.get_ticks_usec();var times:Array=[];var prev:=start
   for i in range(40):
    await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();times.append(float(now-prev)/1000.);prev=now
   var elapsed:=float(Time.get_ticks_usec()-start)/1000000.;times.sort();var im:=get_viewport().get_texture().get_image();assert(im.save_png(out.path_join(a[0]+".png"))==OK);views[a[0]]={"fps":40./elapsed,"p95_ms":times[37],"triangles":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"size":[im.get_width(),im.get_height()]}
 var result:={"rooms":house.plan.rooms.size(),"doors":house.doors.size(),"windows":house.window_count,"furniture":house.furniture_count,"stone_slabs":stone_positions.size(),"scanned_rock_accents":rock_count,"flowering_plants":flower_count,"trees":tree_count,"plants":plant_count,"grass_swards":grass_count,"actual_input_route":route,"rendered":rendered,"renderer":RenderingServer.get_current_rendering_method(),"views":views}
 var f:=FileAccess.open(out.path_join("metrics.json" if rendered else "headless.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close()
 print("COURTYARD_A23_ROUTE_OK ",result);get_tree().quit()
