extends Node
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Director=preload("res://sim_crop_ledger_director_s2.gd")
const Catalog=preload("res://sim_economy_catalog_s4.gd")
const Shop=preload("res://sim_goods_shop_hud_s4r2.gd")
var c:Climate
var sim:Director
var hud:Shop
var layer:Control
var mobile:bool=true
var control:bool=true
var opened:int=0
var closed:int=0
var bounds:Dictionary={"left":76.,"right":108.,"top":30.,"bottom":24.}
var zones:Array[String]=["farm","tool-store","seedbank","feedbank","tight"]
var category_rules:Dictionary={"tool-store":["Tools"],"seedbank":["Propagation"],"feedbank":["Feed & residue","Farm produce"]}
func _ready()->void:
 mobile=not "--shop-desktop-qa" in OS.get_cmdline_user_args()
 c=Climate.new();assert(c.initialize({"version":1,"absolute_minute":600.,"seed":149217}))
 var z:Dictionary=Catalog.zones();z["tight"]={"capacity_mg":1,"capacity_ul":1}
 sim=Director.new();assert(sim.setup(c,Catalog.catalog(),z,Catalog.INITIAL_CASH) and Catalog.bootstrap_new_game(sim.goods,c.clock.local_unix()))
 assert(sim.goods.stock("farm","maize_grain")==0)
 # Actual trusted crop cycle (QA acceleration, genuine historical weather).
 assert(sim.sow("shop-qa-sow","plot","maize_lamuru",200.,"seedbank","maize_grain_seed",200,[100.,100.,100.]).ok)
 c.advance_minutes(1440.*180.);assert(sim.process_clock(c.last_receipt).ok and sim.crops.stage("plot")=="harvestable")
 var h:Dictionary=sim.harvest("shop-qa-harvest","plot","manual",3600.,1000.,"farm",true);assert(h.ok and sim.goods.stock("farm","maize_grain")>2000 and sim.goods.stock("farm","maize_grain_seed")>0)
 layer=Control.new();add_child(layer);layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 make_hud(sim.goods);call_deferred("run")
func make_hud(ledger:SimGoodsLedgerS4)->void:
 hud=Shop.new();add_child(hud)
 assert(hud.install(layer,ledger,"shop",zones,mobile,func():return bounds,func():return control,func():control=false;opened+=1,func():control=true;closed+=1,category_rules))
func frames(n:int=5)->void:
 for i in range(n):await get_tree().process_frame
func touch(id:int,p:Vector2,down:bool,canceled:bool=false)->void:
 var e:=InputEventScreenTouch.new();e.index=id;e.position=p;e.pressed=down;e.canceled=canceled;get_viewport().push_input(e,true)
func tap(b:Button,id:int=7)->void:
 assert(is_instance_valid(b) and b.is_visible_in_tree())
 if hud.rows.is_ancestor_of(b):hud.scroll.ensure_control_visible(b);await frames(8)
 var p:=b.get_global_rect().get_center()
 if mobile:touch(id,p,true);await frames(2);touch(id,p,false)
 else:
  var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;get_viewport().push_input(m,true)
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=true;get_viewport().push_input(e,true);await frames(2)
  e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=false;get_viewport().push_input(e,true)
 await frames()
func key(k:int)->void:
 var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;get_viewport().push_input(e,true);await frames(2);e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;get_viewport().push_input(e,true);await frames()
func run()->void:
 await frames(15);await key(KEY_F4);assert(hud.modal.visible and not control and opened==1)
 var viewport:=get_viewport().get_visible_rect();var safe:=Rect2(viewport.position+Vector2(bounds.left,bounds.top),viewport.size-Vector2(bounds.left+bounds.right,bounds.top+bounds.bottom))
 assert(safe.grow(1.).encloses(hud.panel.get_global_rect()),str(hud.panel.get_global_rect()))
 for b in hud.buttons.values():assert(safe.grow(1.).encloses(b.get_global_rect()) and b.size.x>=(56. if mobile else 44.) and b.size.y>=(56. if mobile else 44.),str(b.get_global_rect()))
 assert(hud.to_zone()=="tool-store" and hud.item_buttons.has("hand-trowel") and not hud.item_buttons.has("rice-raw"))
 await tap(hud.item_buttons["hand-trowel"]);assert(hud.qty==1 and hud.quote("hand-trowel",1).total_idr==35000)
 var prior_cash:int=sim.goods.cash_idr;var market_tools:int=sim.goods.stock("shop","hand-trowel")
 await tap(hud.buttons.commit);assert(sim.goods.cash_idr==prior_cash-35000 and sim.goods.stock("shop","hand-trowel")==market_tools-1 and sim.goods.stock("tool-store","hand-trowel")==1)
 # Explicit double tap same action; UI resets amount and ledger cannot duplicate.
 await tap(hud.item_buttons["hand-trowel"])
 var before_double:int=sim.goods.transactions.size()
 if mobile:
  var p:Vector2=hud.buttons.commit.get_global_rect().get_center();touch(3,p,true);touch(4,p,true);await frames(2);touch(3,p,false);touch(4,p,false);await frames()
 else:await tap(hud.buttons.commit);await tap(hud.buttons.commit)
 assert(sim.goods.transactions.size()==before_double+1 and sim.goods.stock("tool-store","hand-trowel")==2)
 # Tight zone is explicit QA-only, actual capacity enforced by canonical ledger.
 await tap(hud.dest_btn);await tap(hud.dest_btn);await tap(hud.dest_btn);assert(hud.to_zone()=="tight")
 await tap(hud.item_buttons["hand-trowel"]);assert(hud.maximum("hand-trowel")==0 and hud.buttons.commit.disabled and not hud.quote("hand-trowel",1).ok)
 var blocked:Dictionary=sim.goods.state();await tap(hud.buttons.commit);assert(sim.goods.state()==blocked)
 # Actual harvested goods, reserved seed never saleable.
 await tap(hud.buttons.sell);assert(hud.from_zone()=="farm" and hud.item_buttons.has("maize_grain") and not hud.item_buttons.has("maize_grain_seed"))
 var grain:int=sim.goods.stock("farm","maize_grain");var reserved:int=sim.goods.stock("farm","maize_grain_seed")
 await tap(hud.item_buttons["maize_grain"]);assert(hud.qty==1000 and hud.quote("maize_grain",1000).total_idr==5000)
 var pre_sale:int=sim.goods.cash_idr;await tap(hud.buttons.commit);assert(sim.goods.cash_idr==pre_sale+5000 and sim.goods.stock("farm","maize_grain")==grain-1000 and sim.goods.stock("shop","maize_grain")==1000 and sim.goods.stock("farm","maize_grain_seed")==reserved)
 # Transfer real public stock to feed bank; no money mutation.
 await tap(hud.buttons.storage);await tap(hud.dest_btn);await tap(hud.dest_btn);await tap(hud.dest_btn);await tap(hud.dest_btn);assert(hud.to_zone()=="feedbank")
 await tap(hud.item_buttons["maize_grain"]);var q:int=hud.qty;assert(q>0);var cash:int=sim.goods.cash_idr;var from_before:int=sim.goods.stock("farm","maize_grain");await tap(hud.buttons.commit);assert(sim.goods.stock("farm","maize_grain")==from_before-q and sim.goods.stock("feedbank","maize_grain")==q and sim.goods.cash_idr==cash)
 # Stale preview after real separate authorised transfer cannot execute twice.
 await tap(hud.item_buttons["maize_grain"]);assert(sim.goods.transfer("shop-qa-stock-change","farm","feedbank","maize_grain",1).ok)
 var stale_state:Dictionary=sim.goods.state();await tap(hud.buttons.commit);assert(sim.goods.state()==stale_state and hud.feedback.text.begins_with("Stock changed"))
 if mobile:
  var p:Vector2=hud.buttons.plus.get_global_rect().get_center();var old:int=hud.qty;touch(5,p,true);touch(5,p,false,true);await frames();assert(hud.qty==old and hud.claims.is_empty())
 hud.allow_storage_transfer=false;hud.sale_sources.assign(["farm"]);await tap(hud.buttons.sell);assert(hud.source_btn.disabled and hud.from_zone()=="farm")
 await tap(hud.buttons.storage);assert(not hud.quantity_group.visible and not hud.action_group.visible and hud.item_buttons.has("maize_grain_seed"))
 var inspect_state:Dictionary=sim.goods.state();await tap(hud.item_buttons["maize_grain_seed"]);assert(not hud.quote("maize_grain_seed",1).ok and hud.quote_label.text.contains("inspection only") and sim.goods.state()==inspect_state)
 await tap(hud.buttons.close);assert(control and not hud.modal.visible and hud.claims.is_empty() and closed==1)
 var state:Dictionary=JSON.parse_string(JSON.stringify(sim.state()));var c2=Climate.new();assert(c2.initialize(JSON.parse_string(JSON.stringify(c.state()))));var s2=Director.new();assert(s2.setup(c2,Catalog.catalog(),sim.goods.zones,Catalog.INITIAL_CASH) and s2.restore(state))
 assert(s2.goods.cash_idr==sim.goods.cash_idr and s2.goods.stock("feedbank","maize_grain")==sim.goods.stock("feedbank","maize_grain"))
 var prior_metrics:Dictionary=hud.metrics();hud.modal.queue_free();hud.queue_free();await frames();make_hud(s2.goods);await frames();await key(KEY_F4);assert(hud.modal.visible and hud.header.text.contains(hud.rupiah(s2.goods.cash_idr)));await key(KEY_ESCAPE);assert(control)
 # Independent canonical catalog poor merchant fixture, finite trusted stock.
 hud.modal.queue_free();hud.queue_free();await frames();var poor=SimGoodsLedgerS4.new();assert(poor.setup(Catalog.catalog(),sim.goods.zones,1));assert(poor.produce("poor-market","shop","hand-trowel",1,c.clock.local_unix(),"QA finite merchant stock").ok)
 make_hud(poor);await frames();await key(KEY_F4);await tap(hud.item_buttons["hand-trowel"]);assert(hud.maximum("hand-trowel")==0 and hud.buttons.commit.disabled and hud.quote_label.text.contains("Insufficient funds"));var poor_state:Dictionary=poor.state();await tap(hud.buttons.commit);assert(poor.state()==poor_state);await key(KEY_ESCAPE);assert(control)
 print("S4R2_SHOP_STORAGE_ACTUAL_PASS ",{"mobile_synthetic":mobile,"real_crop_harvest_g":grain,"reserved_seed_g":reserved,"finite_market_tool_buy":2,"sale_g":1000,"sale_idr":5000,"transfer_g":q,"insufficient_funds_no_mutation":true,"capacity_no_mutation":true,"stale_preview_rejected":true,"remote_storage_read_only":true,"dispatch_source_restricted":true,"save_restore":true,"safe_rect":str(safe),"metric":prior_metrics,"physical_android":false})
 get_tree().quit()
