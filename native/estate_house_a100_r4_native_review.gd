extends "res://estate_simulation_a98.gd"
const World100=preload("res://estate_geometry_a100_r4_candidate.gd")
const Light100=preload("res://estate_lighting_a100_r4_candidate.gd")
const Stations100=preload("res://kitchen_stations_a100r2_ui.gd")
const Runtime=preload("res://sim_estate_runtime_s4.gd")
var local_runtime:Runtime
var local_kitchen:Node3D
var proof_lights:Dictionary={}
var layout_s4:Dictionary={}
var review_rows:Array=[]
var actual_walk:float=0.
func create_geometry()->EstateGeometry:return World100.new()
func house_layout_valid61()->bool:return home.house.doors.size()==12 and home.house.window_count==17 and home.house.privacy_glazing_count==1
func a33_path()->String:return "user://elyfarm-a100-r4-interior-review-isolated-save.json"
func settings_path()->String:return "user://elyfarm-a100-r4-interior-review-isolated-settings.json"
func control_path()->String:return "user://elyfarm-a100-r4-interior-review-isolated-controls.json"
func apply_palette_and_lighting()->void:
 super.apply_palette_and_lighting();var h:EstateHomesteadA30=(geometry as EstateGeometryA30).homestead;proof_lights=Light100.new().apply(lights_a55,h)
func _ready()->void:
 GameState.quality=0;GameState.render_quality=0;GameState.adaptive_resolution=false
 await super._ready()
 assert(DisplayServer.get_name()!="headless" and house_layout_valid61() and home.house.furniture_count==51 and lights_a55.fixture_count==45 and not use_a56_facade())
 lookdev_mode=true;simulation_climate.running=false;lights_a55.clock=simulation_climate;player.set_pov(false);Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED);get_viewport().scaling_3d_scale=.8;get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M6/house-interior-redesign/native-r4");DirAccess.make_dir_recursive_absolute(out_a30)
 local_runtime=Runtime.new();assert(local_runtime.initialize(simulation_climate));local_kitchen=Stations100.new();home.house.add_child(local_kitchen);layout_s4=local_kitchen.install(home.house,player,local_runtime.kitchen,false);assert(layout_s4.original_collision_shapes_and_transforms_unchanged and not local_kitchen.owns_job_ticks)
 local_kitchen.modal_opened.connect(func(_id):shortcuts89.set_process_input(false));local_kitchen.modal_closed.connect(func():shortcuts89.set_process_input(true));call_deferred("run_review")
func advance_review(minutes:float)->void:
 simulation_climate.advance_minutes(minutes);var receipt:=local_runtime.consume_receipt(simulation_climate.last_receipt);assert(receipt.ok);var cooked:Array[Dictionary]=[];cooked.assign(receipt.get("kitchen_receipts",[]));local_kitchen.apply_job_receipts(cooked);climate_director.apply_sample();apply_a55_sample(simulation_climate.sample())
func at(p:Vector2,y:float=-1.)->Vector3:
 var h:HouseA15Builder=home.house;return h.to_global(h.at(p.x,p.y,h.floor_y+.030 if y<0. else y))
func xy()->Vector2:
 var p:Vector3=home.house.to_local(player.global_position);return Vector2(p.x+7.5,p.z+9.)
func walk100(to:Vector2)->void:
 var i:int=0;var prev:=xy()
 while xy().distance_to(to)>.10 and i<680:
  var d:=to-xy();player.set_orientation(atan2(-d.x,-d.y),0.);Input.action_press("forward");await get_tree().physics_frame;actual_walk+=xy().distance_to(prev);prev=xy();i+=1
 Input.action_release("forward");player.velocity.x=0.;player.velocity.z=0.;await wait_ticks(3);assert(xy().distance_to(to)<.16,"actual front/social walk "+str(xy())+" target "+str(to))
func prepare_food()->void:
 # Explicit visual QA transaction against finite real merchant stock. No free
 # pantry seed, purchases not player UI action claim; actual timed ledger jobs.
 var goods:SimGoodsLedgerS4=local_runtime.director.goods;var jobs:SimKitchenJobsS4=local_runtime.kitchen
 var orders:Dictionary={"kitchen-dry":{"rice-raw":150,"water-potable":225},"kitchen-fridge":{"milk":150,"butter":40,"egg":1},"bakery-rack":{"flour":650,"sugar":160,"yeast":35,"salt":60}}
 for zone in orders:
  for id in orders[zone]:assert(goods.buy("a100-visual-purchase:"+id,"shop",zone,id,int(orders[zone][id])).ok)
 for id in ["rice-raw","water-potable"]:assert(jobs.transfer("kitchen-dry","kitchen-prep",id,int(orders["kitchen-dry"][id])).ok)
 assert(jobs.start("kitchen-stove","rice-pot").ok)
 for id in ["milk","butter","egg"]:assert(jobs.transfer("kitchen-fridge","bakery-prep",id,int(orders["kitchen-fridge"][id])).ok)
 for row in [["flour",250],["sugar",25],["yeast",5],["salt",3]]:assert(jobs.transfer("bakery-rack","bakery-prep",row[0],row[1]).ok)
 assert(jobs.start("bakery-mixer","mix-roll-dough").ok);advance_review(8.);assert(jobs.start("bakery-bench","proof-roll-dough").ok);advance_review(60.);assert(jobs.start("bakery-oven","bake-rolls").ok);advance_review(35.);assert(goods.stock("kitchen-output","cooked-rice")==350 and goods.stock("bakery-output","bread-roll")==6)
func capture100(name:String,site:Vector2,target:Vector3,y:float=-1.)->void:
 var h:HouseA15Builder=home.house;player.global_position=at(site,y);player.velocity=Vector3.ZERO;await aim_a30(h.to_global(h.at(target.x,target.z,target.y)));assert(not player.third_person and not player.control_enabled)
 geometry.foliage.update_near(true);lawn_a54.refresh(true);stream_a54.refresh(true);lights_a55.apply(simulation_climate.sample())
 for i in range(8):await RenderingServer.frame_post_draw
 var intervals:Array[float]=[];var prior:int=Time.get_ticks_usec()
 for i in range(12):await RenderingServer.frame_post_draw;var now:int=Time.get_ticks_usec();intervals.append(float(now-prior)/1000.);prior=now
 intervals.sort();var cam:=get_viewport().get_camera_3d();var file:=name+".png";assert(get_viewport().get_texture().get_image().save_png(out_a30.path_join(file))==OK);review_rows.append({"file":file,"actual_eye":str(h.to_local(cam.global_position)),"actual_plan":str(site),"clock":simulation_climate.clock.calendar_label(),"short_median_sample_fps":1000./intervals[6],"frame_samples":12,"lighting":lights_a55.metrics(),"staged_after_actual_entry_walk":true});print("A100_ACTUAL_NATIVE_INTERIOR_VIEW ",name)
func run_review()->void:
 prepare_food();var minute:float=simulation_climate.absolute_minute;if minute<720.:advance_review(720.-minute)
 var h:HouseA15Builder=home.house;player.set_control(true);player.global_position=at(Vector2(3.35,9.75));player.velocity=Vector3.ZERO;await wait_ticks(4);var door:EstateDoor=h.doors["front-entry"];await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0)));assert(player.focused_interactable==door,"actual front door ray");await tap_a30("interact");await wait_ticks(65);assert(door.opened and not door.moving);await walk100(Vector2(3.35,8.35));await walk100(Vector2(4.15,7.90));await walk100(Vector2(4.20,5.30));await walk100(Vector2(6.95,5.26));await walk100(Vector2(6.95,3.90));player.set_control(false)
 # Preserve true opened-door entry picture, then close through real E from
 # outside sweep before the additional lounge composition viewpoints.
 await capture100("02-entry-open",Vector2(3.35,8.35),Vector3(1.72,1.10,4.83))
 player.global_position=at(Vector2(4.25,8.35));player.velocity=Vector3.ZERO;player.set_control(true);await wait_ticks(5);await aim_a30(door.panel.to_global(Vector3(EstateDoor.WIDTH*.5,1.2,0)));assert(player.focused_interactable==door,"actual R4 door close focus");await tap_a30("interact");await wait_ticks(65);assert(not door.opened and not door.moving,"actual close after entry");player.set_control(false)
 var scenes:Array=[
 ["01-a55-courtyard-day",Vector2(2.,18.),Vector3(8.,1.35,3.)],
 ["02b-entry-closed",Vector2(3.35,8.35),Vector3(1.72,1.10,4.83)],
 ["03-social-lounge",Vector2(4.20,6.90),Vector3(1.35,1.0,6.38)],
 ["03b-social-dining",Vector2(7.75,8.35),Vector3(5.20,1.15,6.30)],
 ["14-kitchen-window-serving",Vector2(8.55,11.80),Vector3(7.40,1.10,11.30)],
 ["18-electronics-workshop",Vector2(9.55,15.45),Vector3(9.1,1.16,17.55)],
 ["18b-printer-server",Vector2(9.85,15.75),Vector3(7.43,1.26,16.28)]]
 for s in scenes:await capture100(s[0],s[1],s[2])
 await capture100("20-rooftop-lounge",Vector2(10.3,15.55),Vector3(10.3,3.9,12.3),h.roof_y+.03)
 minute=simulation_climate.absolute_minute;if minute<1260.:advance_review(1260.-minute)
 await capture100("21-living-night",Vector2(3.35,8.35),Vector3(1.72,1.10,4.83));await capture100("22-a55-courtyard-night",Vector2(2.,18.),Vector3(8.,1.35,3.))
 assert(lights_a55.fixture_count==45 and house_layout_valid61() and not use_a56_facade() and proof_lights.external_source_transforms_unchanged)
 var result={"actual_native_full_a98_r4":true,"actual_entry_E_and_social_walk_m":actual_walk,"actual_source_house_furniture":h.furniture_count,"actual_doors":h.doors.size(),"actual_windows":h.window_count,"a55_exterior_unchanged":true,"light_proof":proof_lights,"shared_station_layout":layout_s4,"actual_food_rice_g":local_runtime.director.goods.stock("kitchen-output","cooked-rice"),"actual_food_rolls":local_runtime.director.goods.stock("bakery-output","bread-roll"),"actual_native_samples":review_rows,"limits":"Actual full native staged eye-level cameras after real entry/social walk. All room route and pocket passed separately headless. Short 0.8-resolution Intel UHD frame samples only; no Android or photorealism claim."}
 var f:=FileAccess.open(out_a30.path_join("review.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close();print("A100_R4_ACTUAL_NATIVE_INTERIOR_PASS ",review_rows.size()," entry walk ",actual_walk);get_tree().quit(0)
