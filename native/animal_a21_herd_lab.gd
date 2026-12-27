extends Node3D
var manager:AnimalA21Manager
var supply:=AnimalA21Supply.new()
var player:EstatePlayer
var cam:Camera3D
var rendered:bool
var output:String
var feeders:Dictionary={}
var regions:Dictionary={}
var events:Array=[]
var views:Dictionary={}
var failed:bool=false
var hud_status:Label
var hud_focus:Label
var field:AnimalA21Ground
var sim_timer:float=0.
var playable:bool
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";playable="--animals-play" in OS.get_cmdline_user_args();output=ProjectSettings.globalize_path("res://../qa/quality/M1/animals-a21/herd");DirAccess.make_dir_recursive_absolute(output)
 var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.88;sky.sky_material=pm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e1e3da");e.ambient_light_energy=.43;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=e;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-49,-35,0);sun.light_color=Color("#f5f3e9");sun.light_energy=.58;sun.shadow_enabled=true;sun.directional_shadow_max_distance=52;add_child(sun)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_2X
 field=AnimalA21Ground.new();add_child(field);field.build(rendered)
 manager=AnimalA21Manager.new();add_child(manager);manager.build(rendered);supply.setup(manager.herd);layout_regions()
 var p:Vector3=feeders.cow.position;player=EstatePlayer.new();player.position=p+Vector3(0,.02,-2.65);player.interaction_enabled=true;add_child(player);player.set_orientation(PI,-.13);manager.player_ref=player
 cam=Camera3D.new();cam.fov=65;cam.near=.04;cam.far=330;add_child(cam)
 if playable:create_hud()
 else:call_deferred("test")
func block(s:Vector3,p:Vector3,m:Material,collision:bool=false)->MeshInstance3D:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=s;n.mesh=b;n.material_override=m;n.position=p;add_child(n)
 if collision:
  var bd:=StaticBody3D.new();bd.position=p;var co:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=s;co.shape=sh;bd.add_child(co);add_child(bd)
 return n
func layout_regions()->void:
 for a in manager.agents:
  var kind:String=a.species;var pos:Vector2=a.home;var m:float=a.radius+AnimalA21Manager.RADIUS[kind]+1.
  if not regions.has(kind):regions[kind]=Rect2(pos-Vector2.ONE*m,Vector2.ONE*m*2)
  else:regions[kind]=(regions[kind] as Rect2).expand(pos-Vector2.ONE*m).expand(pos+Vector2.ONE*m)
 var wire:=StandardMaterial3D.new();wire.albedo_color=Color("#68766b");wire.roughness=.60;wire.metallic=.48
 var wood:=StandardMaterial3D.new();wood.albedo_color=Color("#625444");wood.roughness=.85
 var soil:=StandardMaterial3D.new();soil.albedo_texture=load("res://assets/generated/terrain/field_diff.jpg");soil.uv1_triplanar=true;soil.uv1_world_triplanar=true;soil.uv1_scale=Vector3.ONE*.5;soil.albedo_color=Color("#a5987d");soil.roughness=.94
 # Test-only pens around canonical positions, not a modification of approved estate fence geometry.
 for kind in regions:
  var b:Rect2=regions[kind];var x:=b.position.x;var z:=b.position.y;var xx:=b.end.x;var zz:=b.end.y;var h:=1.35 if kind in ["cow","dorper"] else .85;var cx:float=b.get_center().x
  fence(Vector2(x,z),Vector2(cx-.95,z),h,wire,wood);fence(Vector2(cx+.95,z),Vector2(xx,z),h,wire,wood);fence(Vector2(x,z),Vector2(x,zz),h,wire,wood);fence(Vector2(xx,z),Vector2(xx,zz),h,wire,wood);fence(Vector2(x,zz),Vector2(xx,zz),h,wire,wood)
  var feed:=AnimalA21Feeder.new();feed.setup(supply,kind);feed.position=Vector3(cx+1.45,0,z-1.05);feed.rotation.y=PI;add_child(feed);feeders[kind]=feed
  block(Vector3(2.4,.008,2.6),Vector3(cx+1.45,.004,z-1.4),soil)
func fence(a:Vector2,b:Vector2,h:float,wire:Material,wood:Material)->void:
 var length:=a.distance_to(b)
 if length<.1:return
 var center:=(a+b)*.5;var direction:=(b-a).normalized();var count:=ceili(length/2.6)
 for i in range(count+1):
  var pos:=a+(b-a)*float(i)/maxf(1,count);block(Vector3(.085,h,.085),Vector3(pos.x,h*.5,pos.y),wood)
 var rot:float=atan2(direction.x,direction.y)
 for height in [h*.30,h*.58,h*.87]:
  var n:=block(Vector3(.018,.018,length),Vector3(center.x,height,center.y),wire);n.rotation.y=rot
 var bd:=StaticBody3D.new();bd.position=Vector3(center.x,h*.5,center.y);bd.rotation.y=rot;var co:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(.10,h,length);co.shape=sh;bd.add_child(co);add_child(bd)
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func xy()->Vector2:return Vector2(player.position.x,player.position.z)
func go(x:float,z:float,tag:String)->void:
 var goal:=Vector2(x,z);var i:=0
 while xy().distance_to(goal)>.15 and i<500:
  var d:=goal-xy();player.set_orientation(atan2(-d.x,-d.y),-.08);Input.action_press("forward");await get_tree().physics_frame;i+=1
 Input.action_release("forward");player.velocity.x=0;player.velocity.z=0
 if xy().distance_to(goal)>=.25:failed=true;push_error("Blocked "+tag+" "+str(xy()));get_tree().quit(1);return
 events.append({"walk":tag,"actual_m":i,"pos":[player.position.x,player.position.z]})
func touch(n:EstateInteractable,button:bool=false)->void:
 player.set_orientation(PI,-.64);await frames(8)
 if player.focused_interactable!=n:failed=true;push_error("Focus mismatch "+n.name+" at "+str(xy())+" got "+str(player.focused_interactable));get_tree().quit(1);return
 if button:player.queue_interact()
 else:Input.action_press("interact");await frames(3);Input.action_release("interact")
 await frames(24);events.append({"interaction":n.name,"actual_E":not button,"actual_button_queue":button,"state":n.state()})
func test()->void:
 await frames(12);assert(manager.herd.receive_water(100000))
 for i in range(6):
  var kind:String=["cow","dorper","hen","duck","goose","turkey"][i];var f:AnimalA21Feeder=feeders[kind]
  if i>0:
   player.position=f.position+Vector3(0,.02,-2.65);player.velocity=Vector3.ZERO;events.append({"local_probe":kind,"setup_only":true});await frames(12)
  await go(f.position.x,f.position.z-1.18,kind+" station approach");await touch(f,i%2==1)
 assert(manager.herd.delivered_g.wet_silage==25000 and manager.herd.delivered_g.dry_straw==15000 and manager.herd.delivered_g.poultry_mix==20000)
 manager.herd.tick_hour();assert(supply.valid() and manager.herd.consumed_g.wet_silage==10000 and manager.herd.consumed_g.dry_straw==3000)
 await frames(180);assert(manager.moved_distance>1.)
 var result:Dictionary={"canonical_centers":manager.agents.size(),"regions_test_only":true,"actual_interactions":events,"stock_reconciliation":supply.valid(),"consumed_g":manager.herd.consumed_g,"simulation":manager.summary(),"rendered":rendered,"limitations":"Far phase meshes are baked native skin poses, 10 Hz updates; local wander cells, no pathfinding/water swimming/real animal nutrition. Isolated pens are QA bounds, not production map."}
 if rendered:
  player.set_control(false);await pictures();result.views=views;result.simulation=manager.summary();assert(manager.far_current+manager.near_current==206 and manager.max_near<=18 and manager.phase_changes>0)
 assert(not failed);var f:=FileAccess.open(output.path_join("native-herd.json" if rendered else "headless-herd.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("ANIMAL_A21_HERD_ROUTE_OK ",manager.summary()," consumption=",manager.herd.consumed_g);get_tree().quit()
func pictures()->void:
 cam.make_current()
 for kind in ["cow","dorper","hen","duck","goose","turkey","overview"]:
  var target:=Vector3(0,0,14);var v:=Vector3(110,102,75)
  if kind!="overview":
   var a:Dictionary={}
   for item in manager.agents:
    if item.species==kind:a=item;break
   target=Vector3(a.position.x,AnimalA21Manager.BODY_H[kind]*.55,a.position.y);var mult:float=1.3 if kind=="cow" else .82 if kind=="dorper" else .54
   v=target+Vector3(mult*2.1,mult*.75,mult*3.4)
  cam.position=v;cam.look_at(target);manager.update_visuals(true);field.update_patch(true);await frames(14)
  for i in range(10):await RenderingServer.frame_post_draw
  var start:=Time.get_ticks_usec()
  for i in range(28):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();assert(im.save_png(output.path_join(kind+".png"))==OK)
  views[kind]={"fps_short_sample":28.0/maxf(.001,float(Time.get_ticks_usec()-start)/1000000),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"size":[im.get_width(),im.get_height()],"animals":manager.summary()}
func create_hud()->void:
 var hud:=CanvasLayer.new();hud.layer=30;add_child(hud);var root:=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;hud.add_child(root)
 hud_status=Label.new();hud_status.position=Vector2(24,24);root.add_child(hud_status);hud_focus=Label.new();hud_focus.set_anchors_preset(Control.PRESET_CENTER_BOTTOM);hud_focus.offset_left=-180;hud_focus.offset_right=180;hud_focus.offset_top=-109;hud_focus.offset_bottom=-75;hud_focus.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;root.add_child(hud_focus)
 var b:=Button.new();b.text="Interact";b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);b.offset_left=-150;b.offset_right=-20;b.offset_top=-78;b.offset_bottom=-20;root.add_child(b);b.pressed.connect(player.queue_interact)
 var pov:=Button.new();pov.text="POV";pov.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);pov.offset_left=-240;pov.offset_right=-166;pov.offset_top=-78;pov.offset_bottom=-20;root.add_child(pov);pov.pressed.connect(func():player.set_pov(not player.third_person))
 var advance:=Button.new();advance.text="+1 hour (QA)";advance.set_anchors_preset(Control.PRESET_TOP_RIGHT);advance.offset_left=-160;advance.offset_right=-20;advance.offset_top=20;advance.offset_bottom=72;root.add_child(advance);advance.pressed.connect(func():manager.herd.tick_hour())
 player.interaction_focus_changed.connect(func(t):hud_focus.text=t)
func _process(dt:float)->void:
 if playable and is_instance_valid(hud_status):
  sim_timer+=dt
  if sim_timer>=90.:sim_timer-=90.;manager.herd.tick_hour()
  hud_status.text="ELY FARM | LIVESTOCK CANDIDATE\n206 animals | Hour %d\nFeed g: %s\nE / Interact | Move | POV"%[manager.herd.hour,str(manager.herd.feed_g)]
