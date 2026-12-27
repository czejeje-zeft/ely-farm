extends Node3D
var bank:FeedBankA19Builder
var player:EstatePlayer
var cam:Camera3D
var rendered:bool
var output:String
var events:Array=[]
var views:Dictionary={}
var hud:CanvasLayer
var status:Label
var focus:Label
var action:Button
var save_button:Button
var load_button:Button
var pause_button:Button
var pause_panel:PanelContainer
func _ready()->void:
 rendered=DisplayServer.get_name()!="headless";output=ProjectSettings.globalize_path("res://../qa/quality/M1/feedbank-a19/scene");DirAccess.make_dir_recursive_absolute(output)
 var e:=Environment.new();e.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pm.energy_multiplier=.85;sky.sky_material=pm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e1e3da");e.ambient_light_energy=.52;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=e;add_child(w)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-51,-28,0);sun.light_color=Color("#f5f2e9");sun.light_energy=.57;sun.shadow_enabled=true;sun.directional_shadow_max_distance=48;add_child(sun)
 if rendered:get_viewport().msaa_3d=Viewport.MSAA_2X
 bank=FeedBankA19Builder.new();add_child(bank);bank.build(rendered)
 player=EstatePlayer.new();player.position=Vector3(0,.15,11.7);player.interaction_enabled=true;add_child(player);player.set_orientation(0,-.05)
 cam=Camera3D.new();cam.fov=65;cam.near=.035;cam.far=95;add_child(cam)
 if "--feedbank-hud-qa" in OS.get_cmdline_user_args():call_deferred("hud_qa")
 elif "--feedbank-play" in OS.get_cmdline_user_args():create_hud()
 else:call_deferred("test")
func xy()->Vector2:return Vector2(player.position.x,player.position.z)
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func go(x:float,z:float,tag:String)->void:
 var goal:=Vector2(x,z);var i:=0
 while xy().distance_to(goal)>.17 and i<750:
  var d:=goal-xy();player.set_orientation(atan2(-d.x,-d.y),-.06);Input.action_press("forward");await get_tree().physics_frame;i+=1
 Input.action_release("forward");player.velocity.x=0;player.velocity.z=0
 assert(xy().distance_to(goal)<.25,"Blocked "+tag+" "+str(xy()))
 events.append({"walk":tag,"pos":[player.position.x,player.position.y,player.position.z],"physics_frames":i})
func touch(target:EstateInteractable,yaw:float,pitch:float,wait_frames:int,button:bool=false)->void:
 player.set_orientation(yaw,pitch);await frames(7)
 assert(player.focused_interactable==target,"Focus mismatch "+target.name+" at "+str(xy())+" got="+str(player.focused_interactable))
 if button:player.queue_interact()
 else:Input.action_press("interact");await frames(3);Input.action_release("interact")
 await frames(wait_frames);events.append({"interaction":target.name,"actual_E":not button,"actual_button_queue":button,"state":target.state()})
func test()->void:
 var baseline:=bank.ledger.totals();await frames(10);Input.action_press("forward");await frames(88);Input.action_release("forward");player.velocity=Vector3.ZERO
 assert(player.position.z>10.20 and player.position.z<10.50,"Closed shutter did not block "+str(player.position.z))
 await go(0,11.05,"shutter approach");await touch(bank.shutter,0,-.04,330);assert(bank.shutter.opened and not bank.shutter.moving)
 await go(0,8.6,"entry");await go(0,3.03,"central aisle");await go(-.9,2.99,"rice three deposit")
 var a:EstateInteractable=bank.ports["rice-3-in"];var before:int=bank.ledger.mass("rice-3");await touch(a,PI*.5,-.23,30);assert(bank.ledger.mass("rice-3")==before+25 and bank.ledger.mass("receive-rice")==975)
 await go(-.9,2.03,"rice three withdrawal");await touch(bank.ports["rice-3-out"],PI*.5,-.23,30,true);assert(bank.ledger.mass("rice-3")==before and bank.ledger.mass("out-rice")==25)
 await go(0,2.03,"return aisle");await go(.9,-1.07,"maize two deposit")
 a=bank.ports["maize-2-in"];before=bank.ledger.mass("maize-2");await touch(a,-PI*.5,-.23,30);assert(bank.ledger.mass("maize-2")==before+25 and bank.ledger.mass("receive-maize")==975)
 await go(.9,-2.03,"maize two withdrawal");await touch(bank.ports["maize-2-out"],-PI*.5,-.23,30,true);assert(bank.ledger.mass("maize-2")==before and bank.ledger.mass("out-maize")==25)
 assert(bank.ledger.totals()==baseline)
 var path:="user://feedbank-a19-route.json";assert(bank.ledger.save(path));var reload:=FeedBankA19Ledger.sample();assert(reload.load_saved(path));assert(reload.state()==bank.ledger.state())
 await go(0,-2.03,"rear aisle");await go(0,8.7,"exit aisle");await go(0,11.1,"exit exterior")
 var result:Dictionary={"canonical":[175,132,10,20],"sample_stocks":bank.ledger.state(),"closed_shutter_collision":true,"disk_restore":true,"placements":bank.placements,"events":events,"rendered":rendered,"limitations":"Nominal capacity and finite mass-accounting game mechanics only; no real storage engineering or ration calculation, no actual delivery truck or mill integration."}
 if rendered:
  player.set_control(false);await pictures();result.views=views
 var f:=FileAccess.open(output.path_join("native-route.json" if rendered else "headless-route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("FEEDBANK_A19_ROUTE_OK ",events.size()," totals=",baseline);get_tree().quit()
func pictures()->void:
 cam.make_current()
 for v in [["exterior",Vector3(12,4.4,18),Vector3(0,2,0)],["entry",Vector3(0,1.72,10.65),Vector3(0,1.65,1)],["aisle",Vector3(0,1.75,4.4),Vector3(0,1.9,-5.5)],["rice-control",Vector3(-.70,1.73,3.3),Vector3(-2.02,1.72,2.58)],["maize-receiving",Vector3(1.55,1.85,6.4),Vector3(3.40,1.25,7.15)],["rear-cells",Vector3(0,2.04,-8.6),Vector3(0,1.8,3.7)]]:
  cam.position=v[1];cam.look_at(v[2])
  for i in range(12):await RenderingServer.frame_post_draw
  var start:=Time.get_ticks_usec()
  for i in range(24):await RenderingServer.frame_post_draw
  var im:=get_viewport().get_texture().get_image();assert(im.save_png(output.path_join(v[0]+".png"))==OK);views[v[0]]={"fps_short_sample":24.0/maxf(.001,float(Time.get_ticks_usec()-start)/1000000),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"size":[im.get_width(),im.get_height()]}
func create_hud()->void:
 hud=CanvasLayer.new();hud.layer=30;hud.process_mode=Node.PROCESS_MODE_ALWAYS;add_child(hud);var root:=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;hud.add_child(root)
 status=Label.new();status.position=Vector2(24,24);root.add_child(status);focus=Label.new();focus.set_anchors_preset(Control.PRESET_CENTER_BOTTOM);focus.offset_left=-180;focus.offset_right=180;focus.offset_top=-109;focus.offset_bottom=-75;focus.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;root.add_child(focus)
 var b:=Button.new();b.text="Interact";b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);b.offset_left=-150;b.offset_right=-20;b.offset_top=-78;b.offset_bottom=-20;root.add_child(b);b.pressed.connect(player.queue_interact);action=b
 var pov:=Button.new();pov.text="POV";pov.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT);pov.offset_left=-240;pov.offset_right=-166;pov.offset_top=-78;pov.offset_bottom=-20;root.add_child(pov);pov.pressed.connect(func():player.set_pov(not player.third_person))
 player.interaction_focus_changed.connect(func(t):focus.text=t)
 save_button=top_button(root,"Save",-340,-240);save_button.pressed.connect(func():bank.ledger.save("user://ely-grain-bank.json"))
 load_button=top_button(root,"Load",-225,-125);load_button.pressed.connect(func():bank.ledger.load_saved("user://ely-grain-bank.json"))
 pause_button=top_button(root,"II",-100,-20);pause_button.pressed.connect(toggle_pause)
 pause_panel=PanelContainer.new();root.add_child(pause_panel);pause_panel.set_anchors_preset(Control.PRESET_CENTER);pause_panel.offset_left=-140;pause_panel.offset_right=140;pause_panel.offset_top=-64;pause_panel.offset_bottom=64
 var list:=VBoxContainer.new();pause_panel.add_child(list);var pl:=Label.new();pl.text="   PAUSED / FEED BANK   ";list.add_child(pl);var resume:=Button.new();resume.text="Resume";list.add_child(resume);resume.pressed.connect(toggle_pause);pause_panel.hide();player.pause_requested.connect(toggle_pause)
func top_button(root:Control,t:String,left:float,right:float)->Button:
 var b:=Button.new();b.text=t;root.add_child(b);b.set_anchors_preset(Control.PRESET_TOP_RIGHT);b.offset_left=left;b.offset_right=right;b.offset_top=20;b.offset_bottom=65;return b
func toggle_pause()->void:
 var paused:=not get_tree().paused
 if paused:player.set_control(false)
 get_tree().paused=paused;pause_panel.visible=paused
 if not paused:player.set_control(true)
func click(button:Button)->void:
 var center:=button.get_global_rect().get_center();var ev:=InputEventMouseMotion.new();ev.position=center;ev.global_position=center;get_viewport().push_input(ev,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=center;e.global_position=center;e.button_mask=MOUSE_BUTTON_MASK_LEFT;e.pressed=true;get_viewport().push_input(e,true);await get_tree().process_frame
 var r:=InputEventMouseButton.new();r.button_index=MOUSE_BUTTON_LEFT;r.position=center;r.global_position=center;r.pressed=false;get_viewport().push_input(r,true);await get_tree().process_frame
func hud_qa()->void:
 create_hud();bank.shutter.restore({"version":1,"open":true});player.position=Vector3(-.90,.145,2.99);player.velocity=Vector3.ZERO;player.set_orientation(PI*.5,-.23);await frames(12);assert(player.focused_interactable==bank.ports["rice-3-in"])
 var before:int=bank.ledger.mass("rice-3");await click(action);await frames(25);assert(bank.ledger.mass("rice-3")==before+25)
 await click(save_button);await frames(4);await click(action);await frames(40);assert(bank.ledger.mass("rice-3")==before+50)
 await click(load_button);await frames(4);assert(bank.ledger.mass("rice-3")==before+25)
 for i in range(15):await RenderingServer.frame_post_draw
 assert(get_viewport().get_texture().get_image().save_png(output.path_join("wide-hud.png"))==OK)
 await click(pause_button);assert(get_tree().paused);await get_tree().create_timer(.18,true).timeout
 assert(get_viewport().get_texture().get_image().save_png(output.path_join("wide-pause.png"))==OK);toggle_pause();await frames(4);assert(not get_tree().paused)
 var f:=FileAccess.open(output.path_join("hud-metrics.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"actual_gui_click":true,"save_restore_from_gui":true,"pause_resume":true,"device":"Wide desktop proxy; Android not tested","stored_kg":bank.ledger.mass("rice-3")}));f.close();print("FEEDBANK_A19_HUD_OK");get_tree().quit()

func _process(_delta:float)->void:
 if is_instance_valid(status):status.text="ELY FARM | GRAIN BANK\nRice: %d kg    Maize: %d kg\nE / Interact | Move | POV"%[bank.ledger.totals().rice,bank.ledger.totals().maize]
