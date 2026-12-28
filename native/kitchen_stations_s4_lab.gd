extends Node3D
const Jobs=preload("res://sim_kitchen_jobs_s4.gd")
const Ledger=preload("res://sim_goods_ledger_s4.gd")
const Clock=preload("res://sim_world_clock_s0.gd")
const Stations=preload("res://kitchen_stations_s4.gd")
const Economy=preload("res://sim_economy_catalog_s4.gd")
var house:HouseA15Builder
var player:EstatePlayer
var station:KitchenStationsS4
var jobs:SimKitchenJobsS4
var clock:SimWorldClockS0
var goods:SimGoodsLedgerS4
var cam:Camera3D
var rendered:bool=false
var output:String
var layout:Dictionary={}
var events:Array=[]
var views:Array[String]=[]
var canonical:bool=false
func _ready()->void:
 canonical="--s4-canonical-shared-qa" in OS.get_cmdline_user_args();rendered=DisplayServer.get_name()!="headless";output=ProjectSettings.globalize_path("res://../qa/quality/M6/kitchen-s4/"+(("canonical-actual" if rendered else "canonical-headless") if canonical else ("actual" if rendered else "headless-route")));DirAccess.make_dir_recursive_absolute(output)
 var env:=Environment.new();env.background_mode=Environment.BG_SKY;var sky:=Sky.new();var pano:=PanoramaSkyMaterial.new();pano.panorama=load("res://assets/generated/lighting/overcast_soil.hdr");pano.energy_multiplier=.85;sky.sky_material=pano;env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e5e7dd");env.ambient_light_energy=.37;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var w:=WorldEnvironment.new();w.environment=env;add_child(w);var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-44,-34,0);sun.light_color=Color("#fff2de");sun.light_energy=.66;sun.shadow_enabled=true;sun.directional_shadow_max_distance=36;add_child(sun)
 if rendered:get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_2X
 house=HouseA15Builder.new();add_child(house);house.build();assert(house.doors.size()==15 and house.furniture_count==44)
 player=EstatePlayer.new();player.position=house.at(8.40,11.28,house.floor_y+.03);player.interaction_enabled=true;add_child(player);player.set_orientation(PI*.5,-.18)
 goods=Ledger.new();clock=Clock.new();jobs=Jobs.new()
 if canonical:
  assert(goods.setup(Economy.catalog(),Economy.zones(),Economy.INITIAL_CASH) and Economy.bootstrap_new_game(goods,clock.local_unix()))
  var before:=goods.state();assert(jobs.setup(goods,clock,2400) and goods.state()==before and jobs.stamp()==clock.local_unix())
  # Explicit QA purchases use the real finite shared merchant ledger. No
  # free pantry seed / duplicate stock is created by the kitchen setup.
  var order:Dictionary={"kitchen-dry":{"rice-raw":150,"water-potable":225},"kitchen-fridge":{"egg":1,"milk":150,"butter":40},"bakery-rack":{"flour":250,"sugar":25,"yeast":5,"salt":3}}
  assert(goods.stats("kitchen-dry").quantities.is_empty() and goods.stats("kitchen-fridge").quantities.is_empty() and goods.stats("bakery-rack").quantities.is_empty())
  for zone in order:
   for item in order[zone]:assert(goods.buy("qa-shared-buy:"+item,"shop",zone,item,int(order[zone][item])).ok)
  assert(goods.cash_idr<Economy.INITIAL_CASH)
 else:assert(jobs.fixture_setup(goods,clock))
 station=Stations.new();house.add_child(station);layout=station.install(house,player,jobs,not canonical)
 cam=Camera3D.new();cam.fov=70;cam.near=.035;cam.far=50;add_child(cam)
 if "--s4-kitchen-play" in OS.get_cmdline_user_args():return
 call_deferred("route")
func _process(dt:float)->void:
 if clock and "--s4-kitchen-play" in OS.get_cmdline_user_args():clock.advance_real_seconds(dt)
func frames(n:int)->void:
 for i in range(n):await get_tree().physics_frame
func xy()->Vector2:return Vector2(player.position.x+7.5,player.position.z+9.)
func go(x:float,z:float,tag:String)->void:
 var target:=Vector2(x,z);var i:int=0
 while xy().distance_to(target)>.16 and i<700:
  var d:=target-xy();player.set_orientation(atan2(-d.x,-d.y),-.06);Input.action_press("forward");await get_tree().physics_frame;i+=1
 Input.action_release("forward");player.velocity.x=0.;player.velocity.z=0.;await frames(2);assert(xy().distance_to(target)<.24,"blocked actual kitchen route "+tag+" "+str(xy()));events.append({"walk":tag,"position":str(xy()),"frames":i})
func aim(p:Vector3)->void:
 var d:=p-player.head.global_position;player.set_orientation(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()));await frames(8)
func use(id:String)->void:
 var target:EstateInteractable=station.stations[id];await aim(target.global_position);assert(player.focused_interactable==target,"focus mismatch "+id+" got "+str(player.focused_interactable));Input.action_press("interact");await frames(2);Input.action_release("interact");await frames(4)
 assert(station.active_station==id and station.modal_active() and not player.control_enabled);events.append({"physical_ray_E":id,"actual_position":str(xy())})
func click(b:Button)->void:
 assert(b and b.is_visible_in_tree() and not b.disabled,"missing actual modal button")
 for i in range(4):await get_tree().process_frame
 var ancestor:Node=b.get_parent()
 while ancestor and not ancestor is ScrollContainer:ancestor=ancestor.get_parent()
 if ancestor:
  if not ancestor.get_global_rect().has_point(b.get_global_rect().get_center()):
   ancestor.ensure_control_visible(b)
   for i in range(4):await get_tree().process_frame
  assert(ancestor.get_global_rect().has_point(b.get_global_rect().get_center()),"actual button clipped")
 var p:=b.get_global_rect().get_center();var vp:=get_viewport();var motion:=InputEventMouseMotion.new();motion.position=p;motion.global_position=p;vp.push_input(motion,true)
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;vp.push_input(e,true);await get_tree().process_frame
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;vp.push_input(e,true);await get_tree().process_frame;await get_tree().process_frame
func push_key(key:Key,unicode_value:int=0,ctrl:bool=false)->void:
 var e:=InputEventKey.new();e.keycode=key;e.physical_keycode=key;e.unicode=unicode_value;e.ctrl_pressed=ctrl;e.pressed=true;get_viewport().push_input(e,true);await get_tree().process_frame
 e=InputEventKey.new();e.keycode=key;e.physical_keycode=key;e.unicode=unicode_value;e.ctrl_pressed=ctrl;e.pressed=false;get_viewport().push_input(e,true);await get_tree().process_frame
func test_modal_keyboard()->void:
 var before:=player.global_transform;var old_value:=station.quantity.value
 for key in [KEY_M,KEY_TAB,KEY_F1,KEY_F4,KEY_W,KEY_SPACE,KEY_E,KEY_Q,KEY_V]:await push_key(key)
 assert(station.modal_active() and not player.control_enabled and player.global_transform.is_equal_approx(before) and station.quantity.value==old_value)
 for name in station.WORLD_ACTIONS:
  if InputMap.has_action(name):assert(not Input.is_action_pressed(name),"world action leaked "+name)
 var edit:=station.quantity.get_line_edit();edit.grab_focus();edit.select_all();await push_key(KEY_1,49);await push_key(KEY_5,53);await push_key(KEY_0,48);await push_key(KEY_ENTER);assert(int(station.quantity.value)==150,"numeric SpinBox keyboard entry blocked")
 edit.release_focus();await push_key(KEY_ESCAPE);assert(not station.modal_active() and player.control_enabled and player.global_transform.is_equal_approx(before),"Escape modal ownership")
 events.append({"modal_keyboard_guard":true,"blocked_shortcuts":9,"numeric_spinbox_entry":150,"escape_restored":true})
func pick(o:OptionButton,id:String)->void:
 for i in range(o.item_count):
  if str(o.get_item_metadata(i))==id:o.select(i);o.item_selected.emit(i);return
 assert(false,"missing inventory option "+id)
func transfer_ui(from:String,to:String,id:String,count:int)->void:
 pick(station.source_option,from);pick(station.item_option,id);pick(station.destination_option,to);station.quantity.value=count;await get_tree().process_frame
 var before:int=goods.stock(to,id);await click(station.transfer_button);assert(goods.stock(to,id)==before+count,"actual modal transfer did not commit "+id);events.append({"actual_transfer_button":id,"quantity":count,"unit":goods.catalog[id].unit,"from":from,"to":to})
func close_ui()->void:
 var btn:=station.modal.find_child("CloseStation",true,false) as Button;await click(btn);assert(not station.modal_active() and player.control_enabled)
func start_ui(recipe_id:String)->void:
 var b:Button=station.recipe_buttons[recipe_id];await click(b);assert(jobs.jobs.has(station.active_station));events.append({"actual_recipe_button":recipe_id,"started_at":jobs.stamp()})
func advance_game(s:int)->void:
 # Test explicitly advances S0 clock using simulated elapsed game seconds.
 # Normal gameplay runs clock from real dt; no instantaneous UI craft action.
 clock.advance_game_seconds(float(s))
 if canonical:station.apply_job_receipts(jobs.update())
 await frames(3);await get_tree().process_frame
func route()->void:
 await frames(12)
 await use("kitchen-dry");await test_modal_keyboard();await use("kitchen-dry");await capture_modal("pantry-modal-footer");assert(station.action_bar.get_global_rect().encloses(station.quantity.get_global_rect()),"quantity footer clipped");await transfer_ui("kitchen-dry","kitchen-prep","rice-raw",150);await transfer_ui("kitchen-dry","kitchen-prep","water-potable",225);await close_ui()
 await go(9.45,11.60,"approach source stove");await use("kitchen-stove");await start_ui("rice-pot");await capture_modal("stove-reserved-active-modal");assert(goods.stock("kitchen-prep","rice-raw")==0 and goods.stock("kitchen-reserve-stove","rice-raw")==150 and goods.stock("kitchen-output","cooked-rice")==0);await close_ui();await advance_game(1199);assert(goods.stock("kitchen-output","cooked-rice")==0);await advance_game(1);assert(goods.stock("kitchen-output","cooked-rice")==350 and goods.stats("kitchen-reserve-stove").quantities.is_empty() and station.visuals.rice_bowl.visible)
 await go(8.38,11.95,"actual serving counter");await use("kitchen-output");await transfer_ui("kitchen-output","house-carried","cooked-rice",250);await close_ui()
 await go(8.65,10.2,"fridge access aisle");await go(9.70,10.40,"actual source fridge");await use("kitchen-fridge");await transfer_ui("kitchen-fridge","bakery-prep","milk",150);await transfer_ui("kitchen-fridge","bakery-prep","butter",40);await transfer_ui("kitchen-fridge","bakery-prep","egg",1);await close_ui()
 await go(9.77,10.82,"actual bakery door approach");var d:EstateDoor=house.doors["kitchen-bakery-door"];await aim(d.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0)));assert(player.focused_interactable==d,"actual bakery door ray");Input.action_press("interact");await frames(3);Input.action_release("interact");await frames(75);assert(d.opened and not d.moving)
 await go(11.65,10.82,"through original bakery door");await go(11.70,12.30,"actual source ingredient rack");await use("bakery-rack");await transfer_ui("bakery-rack","bakery-prep","flour",250);await transfer_ui("bakery-rack","bakery-prep","sugar",25);await transfer_ui("bakery-rack","bakery-prep","yeast",5);await transfer_ui("bakery-rack","bakery-prep","salt",3);await close_ui()
 await go(11.50,10.45,"stand mixer access");await use("bakery-mixer");await start_ui("mix-roll-dough");await close_ui();await advance_game(480);assert(goods.stock("bakery-prep","mixed-dough")==525 and station.visuals.mixer_dough.visible)
 await go(12.02,10.45,"pastry bench access");await use("bakery-bench");await start_ui("proof-roll-dough");await close_ui();await advance_game(3600);assert(goods.stock("bakery-prep","proofed-dough")==525 and station.visuals.proof_dough.visible)
 await go(12.35,11.05,"oven face access");await use("bakery-oven");await start_ui("bake-rolls");await capture_modal("bakery-active-modal");await close_ui();await advance_game(2099);assert(goods.stock("bakery-output","bread-roll")==0);await advance_game(1);assert(goods.stock("bakery-output","bread-roll")==6)
 await go(11.70,12.30,"finished pastry rack");await use("bakery-output");await capture_modal("bakery-output-modal");await transfer_ui("bakery-output","house-carried","bread-roll",2);await close_ui();assert(goods.stock("bakery-output","bread-roll")==4 and goods.stock("house-carried","bread-roll")==2)
 if canonical:
  assert(not station.owns_job_ticks and station.model==jobs and jobs.ledger==goods and jobs.clock==clock)
  for zone in ["house-carried","kitchen-output","bakery-output"]:
   for lot in goods.lots[zone]:assert(int(lot.created_game_s)>=clock.start_local_unix and int(lot.created_game_s)<=clock.local_unix())
 if rendered:player.set_control(false);cam.make_current();await pictures()
 var result={"actual_source_house":true,"canonical_shared_mode":canonical,"absolute_local_unix_stamp":jobs.stamp(),"shared_clock_owns_job_ticks":not station.owns_job_ticks,"a55_not_modified":true,"layout":layout,"route":events,"job_state":jobs.state(),"ledger_state":goods.state(),"clock_state":clock.state(),"actual_food_outputs":{"cooked_rice_g":350,"bread_rolls":6},"actual_remaining_rolls":4,"actual_carried_rolls":2,"fixture_energy_wh_used":jobs.energy_used_wh,"real_action_buttons":true,"headless_pixels_claimed":false,"rendered":rendered,"views":views,"limits":"Existing fridge door is not animated; oven heat/food graphics reflect state only; fixture energy/ingredients not a live farm supply yet."}
 var f:=FileAccess.open(output.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("S4_CANONICAL_SHARED_STATION_ROUTE_PASS " if canonical else "S4_ACTUAL_KITCHEN_BAKERY_ROUTE_PASS ",events.size());get_tree().quit(0)
func capture_modal(name:String)->void:
 if not rendered:return
 for i in range(8):await RenderingServer.frame_post_draw
 var img:=get_viewport().get_texture().get_image();assert(img.save_png(output.path_join(name+".png"))==OK);views.append(name)
func pictures()->void:
 var shots:Array=[ ["kitchen-layout",house.at(8.45,10.2,1.82),house.at(8.2,11.9,1.05)],["source-stove-pot",house.at(9.25,11.4,1.72),house.at(9.95,12.63,1.03)],["source-rice-serving",house.at(7.96,11.94,1.59),house.at(7.34,11.94,1.02)],["bakery-layout",house.at(11.65,11.52,1.90),house.at(12.0,9.45,1.12)],["bakery-oven",house.at(12.15,11.50,1.65),house.at(13.24,10.24,1.05)],["actual-ingredient-roll-rack",house.at(12.04,12.75,1.96),house.at(10.88,12.30,1.45)]]
 for row in shots:
  cam.position=row[1];cam.look_at(row[2]);for i in range(12):await RenderingServer.frame_post_draw
  var img:=get_viewport().get_texture().get_image();assert(img.save_png(output.path_join(row[0]+".png"))==OK);views.append(row[0])
