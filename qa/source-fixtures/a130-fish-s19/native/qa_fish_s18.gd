extends Node3D
const Runtime=preload("res://sim_estate_runtime_s8_tool_candidate.gd")
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Inv=preload("res://estate_inventory.gd")
const Custody=preload("res://tool_custody_s8.gd")
const Shop=preload("res://sim_goods_shop_hud_s8_tools.gd")
var rt:Runtime
var c:Climate
var school:FishA52School
var stations:Dictionary={}
var binding:FishFeedWorldBindingS18
var shop:Shop
var enabled:=true
func inventory()->Inv:
 var i:=Inv.new()
 for id in Custody.STATIC_KINDS:assert(i.register_item(id,Custody.STATIC_KINDS[id],Vector3.ZERO))
 return i
func source()->void:
 var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/world-plan.json"))
 school=FishA52School.new();add_child(school);school.build(plan.fish)
 for entry in plan.fish:
  var id:String=FishA52School.NAMES[entry[0]];var west:bool=entry[1]=="west";var start:float=entry[2];var length:float=entry[3]
  var f:=FishFeedA52.new();f.school=school;f.species=id
  f.position=Vector3(3.75-200.,.04,start+length*.5-125.) if west else Vector3(start+length*.5-200.,.04,3.75-125.)
  add_child(f);stations[id]=f
 binding=FishFeedWorldBindingS18.new()
 assert(binding.install(rt.director.goods,c.clock,school,stations,func():return enabled))
func install_shop()->void:
 shop=Shop.new();add_child(shop);assert(shop.bind_tool_custody(rt.tool_custody))
 var overlay:=Control.new();add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var zones:Array[String]=["kitchen-dry","feedbank","tool-store"]
 assert(shop.install(overlay,rt.director.goods,"shop",zones,false,func():return {"left":16.,"right":16.,"top":16.,"bottom":16.},func():return true,func():pass,func():pass,{"kitchen-dry":["Kitchen"],"feedbank":["Farm produce","Feed & residue"],"tool-store":["Tools"]}))
 shop.delivery_destinations.assign(["feedbank"]);shop.allow_storage_transfer=false
func buy(item:String,qty:int)->void:
 assert(shop.open_panel("buy"));shop.dest_index=shop.public_zones.find("feedbank");shop.refresh_rows();shop.select_item(item);shop.set_qty(qty)
 var quote:Dictionary=shop.quote(item,qty)
 assert(quote.ok)
 var g=rt.director.goods;var cash:int=g.cash_idr;var before:int=g.stock("feedbank",item)
 shop.buttons.commit.pressed.emit();assert(shop.result.ok)
 assert(g.cash_idr==cash-int(quote.total_idr) and g.stock("feedbank",item)==before+qty);shop.close_panel()
func at(id:String)->Vector3:
 var f:FishFeedA52=stations[id];var dir:=Vector3.RIGHT if school.cells[id].edge=="west" else Vector3.BACK
 return f.global_position+dir*1.2
func press_actual(id:String)->bool:
 var f:FishFeedA52=stations[id]
 var q:=PhysicsRayQueryParameters3D.create(at(id)+Vector3.UP*1.0,f.global_position+Vector3.UP*.32,1)
 var hit:Dictionary=get_world_3d().direct_space_state.intersect_ray(q)
 assert(not hit.is_empty() and hit.collider.get_parent()==f,"actual source port ray mismatch "+id)
 return f.toggle(at(id))
func _ready()->void:call_deferred("run")
func run()->void:
 c=Climate.new();assert(c.initialize({"version":1,"absolute_minute":390.,"seed":149217}))
 rt=Runtime.new();assert(rt.initialize(c) and rt.bind_tool_inventory(inventory()))
 var g=rt.director.goods;source();assert(school.fish.size()==60 and rt.state().version==5)
 await get_tree().physics_frame
 install_shop()
 var old:Dictionary=g.state();assert(not press_actual("gabus") and g.state()==old)
 buy("fish-feed-omnivore",1000);buy("fish-feed-carnivore",1000)
 var bought_cash:int=g.cash_idr
 var doses:Dictionary={}
 for id in FishFeedAuthorityS18.PROFILES:
  var p:Dictionary=FishFeedAuthorityS18.PROFILES[id];var before:int=g.stock("feedbank",p.item)
  assert(press_actual(id));assert(g.stock("feedbank",p.item)==before-int(p.g))
  doses[id]=int(p.g)
  old=g.state();assert(not press_actual(id) and g.state()==old)
 assert(g.cash_idr==bought_cash and g.stock("feedbank","fish-feed-omnivore")==916 and g.stock("feedbank","fish-feed-carnivore")==928)
 assert(school.feed_stock_g==20000 and school.consumed_g==0 and school.valid() and binding.save_safe())
 old=g.state();assert(not binding.authority.offer("unknown").ok and g.state()==old)
 var elapsed_before:int=c.clock.game_ms
 var snapshot:Dictionary=JSON.parse_string(JSON.stringify({"runtime":rt.state(),"clock":c.clock.state(),"fish":school.state(),"inventory":rt.tool_inventory_state()}))
 var restore_climate:=Climate.new();assert(restore_climate.initialize(c.state()))
 var restored:=Runtime.new();assert(restored.initialize(restore_climate,snapshot.runtime) and restored.bind_tool_inventory(inventory(),snapshot.inventory))
 assert(restored.climate.clock.state()==c.clock.state())
 var normalized:Dictionary=JSON.parse_string(JSON.stringify(restored.director.goods.state()))
 assert(normalized==snapshot.runtime.director.goods,"normalized ledger roundtrip")
 assert(restored.director.goods.cash_idr==g.cash_idr and restored.director.goods.transactions.size()==g.transactions.size())
 for zone in g.zones:assert(restored.director.goods.stats(zone)==g.stats(zone))
 assert(school.restore(snapshot.fish) and school.valid() and school.fish.size()==60)
 var restored_authority:=FishFeedAuthorityS18.new();assert(restored_authority.bind(restored.director.goods,restore_climate.clock))
 assert(not restored_authority.offer("gabus").ok)
 # Tampered fish receipt is rejected even though generic ledger validates shape.
 var bad:Dictionary=snapshot.runtime.director.goods.duplicate(true)
 var forged_id:String=restored_authority.tx_id("gabus",restored_authority.day())
 bad.transactions[forged_id].details.qty_base=99
 assert(restored.director.goods.restore(bad))
 var rejected:=FishFeedAuthorityS18.new();assert(not rejected.bind(restored.director.goods,restore_climate.clock))
 assert(restored.director.goods.restore(snapshot.runtime.director.goods))
 # Preserve actual shared runtime clock path; no separate fish time ledger.
 c.advance_minutes(1440.);assert(rt.consume_receipt(c.last_receipt).ok)
 assert(c.clock.game_ms-elapsed_before==86400000)
 old=g.state();c.clock.set_paused(true);assert(not press_actual("gabus") and g.state()==old);c.clock.set_paused(false)
 enabled=false;assert(not press_actual("gabus") and g.state()==old);enabled=true
 var f:FishFeedA52=stations.gabus;assert(not f.toggle(f.global_position+Vector3.RIGHT*3.) and g.state()==old)
 assert(press_actual("gabus") and g.stock("feedbank","fish-feed-carnivore")==892 and g.cash_idr==bought_cash)
 # Old saves containing legacy feed consumption cannot be bound silently.
 var other:=FishFeedAuthorityS18.new();assert(other.bind(g,c.clock));assert(school.feed("sepat",300))
 var rejected_binding:=FishFeedWorldBindingS18.new();assert(not rejected_binding.install(g,c.clock,school,stations,func():return true))
 print("S18_ACTUAL_CANONICAL_FISH_OFFER_PASS ",JSON.stringify({"dose_g":doses,"carnivore_left_g":892,"omnivore_left_g":916,"actual_ray_receipts":6,"legacy_source_fish":60,"same_clock":true,"save_restore":true,"receipt_tamper_rejected":true,"legacy_nonpristine_rejected":true,"real_intake":false,"physical_android":false}))
 get_tree().quit()
