extends Node3D
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Runtime=preload("res://sim_estate_runtime_s4.gd")
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Cell=preload("res://crop_cell_playable_s4.gd")
const Station=preload("res://crop_logistics_station_s4.gd")
var runtime
var climate
var player:EstatePlayer
var cell
var goods
var logs:Array=[]
func point(x:float,z:float)->Vector3:return Vector3(x-200.,.05,z-125.)
func station(role:String,pos:Vector3):
 var s=Station.new();assert(s.setup(runtime,player,role,pos));add_child(s);return s
func aim_and_tap(target:EstateInteractable,height:float=.45)->void:
 # Staged physics fixture at actual canonical anchors. Reaching each target is
 # measured by real player collision/raycast; long-distance walking is not claimed.
 player.global_position=target.global_position+Vector3(0,.02,2.)
 player.velocity=Vector3.ZERO
 await get_tree().physics_frame;await get_tree().physics_frame
 var d:Vector3=target.global_position+Vector3.UP*height-player.head.global_position
 player.set_orientation(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()))
 await get_tree().physics_frame;await get_tree().physics_frame
 assert(player.hit_interactable()==target,"actual ray missed "+target.name)
 player.queue_interact();await get_tree().physics_frame;await get_tree().physics_frame
 logs.append({"target":str(target.name),"message":target.last_message,"player_at":str(player.global_position),"target_at":str(target.global_position)})
func _ready()->void:
 climate=Climate.new();assert(climate.initialize({"version":1,"absolute_minute":600.,"seed":149217}))
 runtime=Runtime.new();assert(runtime.initialize(climate));goods=runtime.director.goods
 assert(goods.zones.has("field-maize-159-118") and goods.stock("seedbank","maize_grain_seed")==200)
 var source:Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/world/crop-sites.json"))
 var a47:=CropFieldA47.new();add_child(a47);a47.build(source)
 player=EstatePlayer.new();player.interaction_enabled=true;add_child(player)
 for action in ["equip_toggle","drop_equipped","equip_next"]:
  if not InputMap.has_action(action):InputMap.add_action(action)
 var inv:=EstateInventory.new();player.inventory=inv
 cell=Cell.new();cell.name="ExactMaizeCell";assert(cell.setup_playable(a47,runtime,player));add_child(cell)
 var field_crate=station("field-crate",point(163.5,120.5));field_crate.name="FieldCrate"
 var seedbank=station("seedbank",point(180.,134.));seedbank.name="SeedBank"
 var dispatch=station("dispatch",point(184.,134.));dispatch.name="Dispatch"
 var feedbank=station("feedbank",point(191.,134.));feedbank.name="FeedBank"
 # Broad collision fixture spans real selected anchor coordinates, not an estate
 # ground proof. Native route to be audited separately.
 var ground:=StaticBody3D.new();ground.position=point(175.,127.)+Vector3.DOWN*.15;add_child(ground)
 var floor:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(65,.30,35);floor.shape=shape;ground.add_child(floor)
 var spade:=EstatePickup.new();spade.setup(inv,"physical-spade","rusted_spade_01",point(169.,122.));add_child(spade)
 var bucket:=EstatePickup.new();bucket.setup(inv,"physical-bucket","wooden_bucket_01",point(172.,122.));add_child(bucket)
 assert(cell.phase_name=="empty" and not runtime.director.crops.plots.has(cell.PLOT_ID))
 await aim_and_tap(cell,.30)
 assert(cell.phase_name=="empty" and cell.last_message.contains("spade"))
 await aim_and_tap(spade,spade.bounds.size.y*.5)
 assert(inv.items["physical-spade"].location=="inventory")
 player.queue_inventory_action("equip_toggle");await get_tree().physics_frame;await get_tree().physics_frame;assert(inv.equipped=="physical-spade")
 await aim_and_tap(cell,.30)
 assert(cell.phase_name=="empty" and cell.last_message.contains("seed"))
 await aim_and_tap(seedbank)
 assert(goods.stock("seedbank","maize_grain_seed")==180 and goods.stock("house-carried","maize_grain_seed")==20)
 await aim_and_tap(cell,.30)
 assert(cell.phase_name=="sown" and goods.stock("house-carried","maize_grain_seed")==0 and cell.sow_receipt.ok)
 await aim_and_tap(cell,.30);assert(cell.sow_receipt.ok and goods.stock("seedbank","maize_grain_seed")==180)
 climate.advance_minutes(1440.*180.);assert(runtime.consume_receipt(climate.last_receipt).ok);cell.consume_live_receipt(climate.last_receipt,true)
 assert(cell.phase_name=="mature" and runtime.director.crops.stage(cell.PLOT_ID)=="harvestable")
 await aim_and_tap(cell,.30);assert(not cell.work_active)
 await aim_and_tap(bucket,bucket.bounds.size.y*.5);assert(inv.items["physical-bucket"].location=="inventory")
 player.queue_inventory_action("equip_next");await get_tree().physics_frame;await get_tree().physics_frame;assert(inv.equipped=="physical-bucket")
 # Capacity stress fixture only: finite canonical merchant goods deliberately
 # fill crate to 50 kg. Never used as opening stock or production planting.
 for row in [["rice-raw",20000],["flour",20000],["sugar",10000]]:
  assert(goods.buy("qa-fill:"+row[0],"shop",cell.FIELD_ZONE,row[0],row[1]).ok)
 assert(int(goods.stats(cell.FIELD_ZONE).mass_mg)==50000000)
 await aim_and_tap(cell,.30);assert(cell.work_active)
 var old_crop:Dictionary=runtime.director.crops.state();var old_goods:Dictionary=goods.state()
 climate.advance(24.);assert(runtime.consume_receipt(climate.last_receipt).ok);cell.consume_live_receipt(climate.last_receipt,false)
 assert(not cell.work_active and cell.phase_name=="mature" and cell.harvested_receipt.is_empty())
 assert(old_crop==runtime.director.crops.state() and old_goods==goods.state())
 assert(goods.transfer_bundle("qa-clear",cell.FIELD_ZONE,"farm",{"rice-raw":20000,"flour":20000,"sugar":10000}).ok)
 await aim_and_tap(cell,.30);assert(cell.work_active)
 climate.advance(.1);assert(runtime.consume_receipt(climate.last_receipt).ok);cell.consume_live_receipt(climate.last_receipt,false)
 assert(cell.phase_name=="harvested" and cell.harvested_receipt.ok)
 assert(goods.stock("farm","maize_grain")==0 and goods.stock("house-carried","maize_grain")==0)
 var grain:int=goods.stock(cell.FIELD_ZONE,"maize_grain");var stover:int=goods.stock(cell.FIELD_ZONE,"maize_stover")
 assert(grain>0 and stover>0 and runtime.director.crops.receipts.size()==1)
 assert(not dispatch.dispatch_sale(1,player.global_position).ok)
 await aim_and_tap(field_crate,field_crate.interaction_height);assert(goods.stock("house-carried","maize_grain")==grain and goods.stock(cell.FIELD_ZONE,"maize_grain")==0)
 assert(goods.stock("farm","maize_grain")==0)
 await aim_and_tap(dispatch);assert(goods.stock("farm","maize_grain")==grain and goods.stock("house-carried","maize_grain")==0)
 var trips:int=0
 while goods.stock(cell.FIELD_ZONE,"maize_stover")>0 and trips<10:
  await aim_and_tap(field_crate,field_crate.interaction_height);assert(goods.stock("house-carried","maize_stover")>0)
  await aim_and_tap(feedbank);assert(goods.stock("house-carried","maize_stover")==0)
  trips+=1
 assert(trips>1 and goods.stock(cell.FIELD_ZONE,"maize_stover")==0 and goods.stock("feedbank","maize_stover")==stover)
 await aim_and_tap(dispatch)
 var cash:int=goods.cash_idr
 assert(dispatch.dispatch_sale(1000,player.global_position).ok)
 assert(goods.cash_idr==cash+5000 and goods.stock("farm","maize_grain")==grain-1000)
 assert(not dispatch.dispatch_sale(grain,player.global_position).ok)
 assert(goods.stats("farm").known_dry_g.get("maize_grain",0)+goods.stats("shop").known_dry_g.get("maize_grain",0)==int(cell.harvested_receipt.lots[0].dry_g))
 var saved:Dictionary=runtime.state();assert(not saved.is_empty())
 var new_climate=Climate.new();assert(new_climate.initialize(JSON.parse_string(JSON.stringify(climate.state()))))
 var restored=Runtime.new();assert(restored.initialize(new_climate,JSON.parse_string(JSON.stringify(saved))))
 assert(restored.director.goods.stock("feedbank","maize_stover")==stover and restored.director.crops.stage(cell.PLOT_ID)=="finished")
 print("S4_CROP_PLAYABLE_ACTUAL_HEADLESS_PASS ",JSON.stringify({"source_sites":cell.source_before,"unchanged_other_rows":cell.preserved_other_rows,"actual_interactions":logs.size(),"empty_and_missing_seed_rejected":true,"actual_tool_pickups":true,"opening_seed_debit_g":20,"historical_clock":true,"rollback":true,"grain_wet_g":grain,"stover_wet_g":stover,"stover_trips":trips,"real_sale_idr":goods.cash_idr-cash,"single_receipt":runtime.director.crops.receipts.size(),"save_restore":true}))
 get_tree().quit()
