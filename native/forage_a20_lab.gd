extends Node3D
var farm:ForageA20Builder
var player:EstatePlayer
var cam:Camera3D
var rendered:bool
var output:String
var events:Array=[]
var failed:bool=false
var views:Dictionary={}
var hud_status:Label
var hud_focus:Label
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";output=ProjectSettings.globalize_path("res://../qa/quality/M1/forage-a20/scene");DirAccess.make_dir_recursive_absolute(output)
 var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.85;sky.sky_material=pm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e1e3da");e.ambient_light_energy=.47;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=e;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-51,-28,0);sun.light_color=Color("#f5f2e9");sun.light_energy=.57;sun.shadow_enabled=true;sun.directional_shadow_max_distance=55;add_child(sun)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_2X
 farm=ForageA20Builder.new();add_child(farm);farm.build(rendered)
 player=EstatePlayer.new();player.position=Vector3(0,.15,10.5);player.interaction_enabled=true;add_child(player);player.set_orientation(0,-.05)
 cam=Camera3D.new();cam.fov=65;cam.near=.035;cam.far=120;add_child(cam)
 if "--forage-play" in OS.get_cmdline_user_args():create_hud()
 else:call_deferred("test")
func xy()->Vector2:return Vector2(player.position.x,player.position.z)
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func go(x:float,z:float,tag:String)->void:
 var goal:=Vector2(x,z);var i:=0
 while xy().distance_to(goal)>.17 and i<1100:
  var d:=goal-xy();player.set_orientation(atan2(-d.x,-d.y),-.06);Input.action_press("forward");await get_tree().physics_frame;i+=1
 Input.action_release("forward");player.velocity.x=0;player.velocity.z=0
 if xy().distance_to(goal)>=.25:failed=true;push_error("Blocked "+tag+" "+str(xy()));get_tree().quit(1);return
 events.append({"walk":tag,"position":[player.position.x,player.position.y,player.position.z],"physics_frames":i})
func touch(target:EstateInteractable,yaw:float,pitch:float,wait_frames:int,button:bool=false)->void:
 player.set_orientation(yaw,pitch);await frames(7)
 if player.focused_interactable!=target:failed=true;push_error("Focus mismatch "+target.name+" at "+str(xy())+" got="+str(player.focused_interactable));get_tree().quit(1);return
 if button:player.queue_interact()
 else:Input.action_press("interact");await frames(3);Input.action_release("interact")
 await frames(wait_frames);events.append({"interaction":target.name,"actual_E":not button,"actual_button_queue":button,"state":target.state()})
func test()->void:
 var base:=farm.stock.ledger.totals();await frames(10)
 await go(-.85,10.15,"straw receiving port");await touch(farm.ports["hay-in"],0,-.33,26);assert(farm.stock.ledger.mass("hay-bank")==18150)
 await go(.85,10.15,"straw dispatch port");await touch(farm.ports["hay-out"],0,-.33,26,true);assert(farm.stock.ledger.mass("hay-bank")==18000 and farm.stock.ledger.mass("out-straw")==150)
 await go(0,8.05,"barn central aisle");await go(0,-7.5,"walk through dry feed storage");await go(0,10.7,"return from barn")
 await go(11,10.7,"yard silo lane");await go(11.46,9.2,"sealed withdrawal port");await touch(farm.ports["silage-3-out"],0,-.38,20);assert(farm.stock.ledger.mass("silage-3")==7000 and farm.stock.sealed["silage-3"])
 await go(11.,9.2,"cover control");await touch(farm.ports["silage-3-seal"],0,-.38,80);assert(not farm.stock.sealed["silage-3"] and not farm.bunkers["silage-3"].busy and not farm.bunkers["silage-3"].tarp.visible)
 await go(11.46,9.2,"opened withdrawal port");await touch(farm.ports["silage-3-out"],0,-.38,25);assert(farm.stock.ledger.mass("silage-3")==6750 and farm.stock.ledger.mass("out-silage")==250)
 await go(11,9.2,"reseal");await touch(farm.ports["silage-3-seal"],0,-.38,80,true);assert(farm.stock.sealed["silage-3"] and farm.bunkers["silage-3"].tarp.visible)
 await go(11,10.2,"main service lane");await go(23.54,10.2,"empty bunker approach");await go(23.54,9.2,"empty bunker intake")
 await touch(farm.ports["silage-9-in"],0,-.38,25);assert(farm.stock.ledger.mass("silage-9")==250)
 await go(24.,9.2,"empty bunker now has stock");await touch(farm.ports["silage-9-seal"],0,-.38,80);assert(farm.stock.sealed["silage-9"])
 assert(farm.stock.ledger.totals()==base);var path:="user://forage-a20-route.json";assert(farm.stock.save(path));var reload:=ForageA20State.new();assert(reload.load_saved(path));assert(reload.state()==farm.stock.state())
 assert(not failed);var r:Dictionary={"canonical":farm.positions,"events":events,"totals":base,"save_restore":true,"rendered":rendered,"sample_only":"Conceptual inventory, 150kg per dry bale, 250kg wet silage per transfer; no engineering/nutrition proof or animal consumption integration."}
 if rendered:
  player.set_control(false);await pictures();r.views=views
 var f:=FileAccess.open(output.path_join("native-route.json" if rendered else "headless-route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(r,"\t"));f.close();print("FORAGE_A20_ROUTE_OK events=",events.size()," totals=",base);get_tree().quit()
func pictures()->void:
 cam.make_current()
 for v in [["complex-overview",Vector3(32,18,24),Vector3(9,2,0)],["dry-barn",Vector3(7,3.2,14),Vector3(0,2.5,-1)],["dry-aisle",Vector3(0,1.8,5.9),Vector3(0,1.6,-7.8)],["bale-close",Vector3(-.8,1.75,3.4),Vector3(-3.0,1.25,2.1)],["bunker-row",Vector3(16,3.1,11),Vector3(19,1,-2)],["covered-bunker",Vector3(12.8,2.6,9.8),Vector3(11,.5,6.)],["open-bunker",Vector3(12.8,2.6,9.8),Vector3(11,.5,6.)],["empty-bunker",Vector3(25,2.2,-2.7),Vector3(24,.5,-6.)]]:
  if v[0]=="open-bunker":farm.stock.toggle_seal("silage-3");await frames(75)
  cam.position=v[1];cam.look_at(v[2]);farm.update_lod(true)
  for i in range(12):await RenderingServer.frame_post_draw
  var start:=Time.get_ticks_usec()
  for i in range(24):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();assert(im.save_png(output.path_join(v[0]+".png"))==OK);views[v[0]]={"fps_short_sample":24.0/maxf(.001,float(Time.get_ticks_usec()-start)/1000000),"near_bales":farm.last_near.size(),"far_bales":farm.last_far.size(),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"size":[im.get_width(),im.get_height()]}
func create_hud()->void:
 var hud:=CanvasLayer.new();hud.layer=30;add_child(hud);var root:=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;hud.add_child(root)
 hud_status=Label.new();hud_status.position=Vector2(24,24);root.add_child(hud_status);hud_focus=Label.new();hud_focus.set_anchors_preset(Control.PRESET_CENTER_BOTTOM);hud_focus.offset_left=-180;hud_focus.offset_right=180;hud_focus.offset_top=-109;hud_focus.offset_bottom=-75;hud_focus.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;root.add_child(hud_focus)
 var b:=Button.new();b.text="Interact";b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);b.offset_left=-150;b.offset_right=-20;b.offset_top=-78;b.offset_bottom=-20;root.add_child(b);b.pressed.connect(player.queue_interact)
 var pov:=Button.new();pov.text="POV";pov.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);pov.offset_left=-240;pov.offset_right=-166;pov.offset_top=-78;pov.offset_bottom=-20;root.add_child(pov);pov.pressed.connect(func():player.set_pov(not player.third_person))
 player.interaction_focus_changed.connect(func(t):hud_focus.text=t)
func _process(_delta:float)->void:
 if is_instance_valid(hud_status):hud_status.text="ELY FARM | FORAGE BANK\nStraw: %d kg    Silage: %d kg\nE / Interact | Move | POV"%[farm.stock.ledger.totals().dry_straw,farm.stock.ledger.totals().wet_silage]
