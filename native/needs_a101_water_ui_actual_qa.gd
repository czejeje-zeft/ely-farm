extends Node3D
const Builder=preload("res://house_a100_interior_builder.gd")
const AnchorMap=preload("res://house_station_anchors_a100.gd")
const Climate=preload("res://sim_world_climate_adapter_s1.gd")
const Runtime=preload("res://sim_estate_runtime_s4.gd")
const Utility=preload("res://sim_utility_s6.gd")
const Profile=preload("res://sim_estate_runtime_s6_candidate.gd")
const Needs=preload("res://player_needs_state.gd")
const Bridge=preload("res://sim_prepared_meal_bridge_s4.gd")
const UI=preload("res://needs_stations_a101_water_ui.gd")
const Calendar=preload("res://sim_calendar_hud_s0.gd")
const Shop=preload("res://sim_goods_shop_hud_s4r2.gd")
const Life=preload("res://sim_life_status_hud_s5.gd")
var h:HouseA15Builder
var actor:EstatePlayer
var anchors:Dictionary
var c:Climate
var rt:Runtime
var u:Utility
var n:Needs
var b:Bridge
var ui:UI
var calendar:Calendar
var shop:Shop
var life:Life
var mobile:bool=false
var safe:Dictionary={}
var route:Array=[]
var water_source_ml:int=0
var test_treated_ml:int=0
func _ready()->void:
 mobile="--a101-water-mobile-qa" in OS.get_cmdline_user_args();safe={"left":76.,"right":108.,"top":30.,"bottom":24.} if mobile else {"left":16.,"right":16.,"top":16.,"bottom":16.}
 h=Builder.new();h.position=Vector3(-70.5,.04,-90.);add_child(h);h.build();anchors=AnchorMap.new().build(h)
 for d in h.doors.values():assert(d.restore({"version":1,"open":true,"direction":d.fixed_swing if d.fixed_swing!=0. else 1.}))
 actor=EstatePlayer.new();actor.interaction_enabled=true;actor.position=h.to_global(h.at(3.35,8.35,h.floor_y+.035));add_child(actor)
 c=Climate.new();assert(c.initialize({"version":1,"absolute_minute":600.,"seed":149217}));rt=Runtime.new();assert(rt.initialize(c));u=Utility.new();assert(u.setup(c,rt.director.goods,Profile.UTILITY_PROFILE))
 n=Needs.new();assert(n.reset_at(c.absolute_minute));ui=UI.new();h.add_child(ui);ui.configure_ui(mobile,func():return safe);b=Bridge.new();assert(b.setup(rt.director.goods,c.clock,n,ui.utility_schema(0),"meal-reserve"));var proof:Dictionary=ui.install(h,actor,b);assert(proof.original_collision_unchanged and proof.added_thin_ray_targets==3)
 var layer:=CanvasLayer.new();add_child(layer);var overlay:=Control.new();layer.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 calendar=Calendar.new();add_child(calendar);calendar.install(overlay,c,mobile,func():return safe,func():return actor.control_enabled and ui.active_station.is_empty(),func():actor.set_control(false),func():actor.set_control(true),func():return not ui.active_station.is_empty())
 shop=Shop.new();add_child(shop);var z:Array[String]=["farm","kitchen-dry","tool-store","seedbank","feedbank"];assert(shop.install(overlay,rt.director.goods,"shop",z,mobile,func():return safe,func():return actor.control_enabled and ui.active_station.is_empty() and not calendar.modal.visible,func():actor.set_control(false),func():actor.set_control(true)));shop.allow_storage_transfer=false
 life=Life.new();add_child(life);assert(life.install(overlay,n,mobile,func():return safe,func():return actor.control_enabled and ui.active_station.is_empty() and not calendar.modal.visible and not shop.modal.visible,func():actor.set_control(false),func():actor.set_control(true),func():return not ui.active_station.is_empty() or calendar.modal.visible or shop.modal.visible,func():return calendar.clock_button.get_global_rect()))
 call_deferred("run")
func frames(k:int)->void:
 for i in range(k):await get_tree().process_frame
func physics(k:int)->void:
 for i in range(k):await get_tree().physics_frame
func key(k:int)->void:
 var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;get_viewport().push_input(e,true);await frames(2);e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;get_viewport().push_input(e,true);await frames(4)
func touch(id:int,p:Vector2,down:bool,canceled:bool=false)->void:
 var e:=InputEventScreenTouch.new();e.index=id;e.position=p;e.pressed=down;e.canceled=canceled;get_viewport().push_input(e,true)
func tap(btn:Button)->void:
 assert(is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled,"expected actual active button")
 if ui.actions.is_ancestor_of(btn):ui.scroll_ui.ensure_control_visible(btn);await frames(4)
 var p:=btn.get_global_rect().get_center()
 if mobile:touch(7,p,true);await frames(2);touch(7,p,false)
 else:
  var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;get_viewport().push_input(m,true)
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=true;get_viewport().push_input(e,true);await frames(2);e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=false;get_viewport().push_input(e,true)
 await frames(5)
func can_stand(p:Vector3)->bool:
 var sh:=CapsuleShape3D.new();sh.radius=.30;sh.height=1.80;var q:=PhysicsShapeQueryParameters3D.new();q.shape=sh;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.90);q.collision_mask=1;q.exclude=[actor.get_rid()];return actor.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func open_actual(id:String)->void:
 assert(ui.active_station.is_empty() and actor.control_enabled)
 var a:Vector2=anchors[id].approach_plan;var pos:=h.to_global(h.at(a.x,a.y,h.floor_y+.035));assert(can_stand(pos));actor.global_position=pos;actor.velocity=Vector3.ZERO;await physics(10)
 var target:Node3D=ui.targets[id];var delta:=target.global_position-actor.head.global_position;actor.set_orientation(atan2(-delta.x,-delta.z),atan2(delta.y,Vector2(delta.x,delta.z).length()));await physics(6);assert(actor.is_on_floor() and actor.hit_interactable()==target and ui.actual_reach(id),"real R2 station ray")
 Input.action_press("interact");await physics(2);Input.action_release("interact");await physics(3);await frames(4);assert(ui.active_station==id and not actor.control_enabled,"real E station opening")
 var v:=get_viewport().get_visible_rect();var inset:=Rect2(v.position+Vector2(safe.left,safe.top),v.size-Vector2(safe.left+safe.right,safe.top+safe.bottom));assert(inset.grow(1.).encloses(ui.panel.get_global_rect()) and ui.close_button.size.y>=(56. if mobile else 44.))
 route.append({"station":id,"real_ray":true,"standing_capsule":true,"actual_E":true})
func close_actual()->void:
 await tap(ui.close_button);assert(ui.active_station.is_empty() and actor.control_enabled and ui.claims.is_empty())
func advance(minutes:float)->void:
 c.advance_minutes(minutes);var r:Dictionary=c.last_receipt;assert(rt.consume_receipt(r).ok and u.process_receipt(r).ok and ui.consume_receipt(r,"idle",false).ok);await frames(4)
func refill_actual(expected:int)->void:
 var g=rt.director.goods;var before:int=int(b.utility_ledger.water_ml.house_tank);var carried:int=g.stock("house-carried","water-potable")
 assert(ui.refill_button.text.contains(ui.liters(expected)) and ui.tank_label.text.contains(ui.liters(before)) and ui.tank_label.text.contains(ui.liters(carried)))
 await tap(ui.refill_button);assert(ui.last_result.ok and int(ui.last_result.qty_ml)==expected and g.stock("house-carried","water-potable")==carried-expected and int(b.utility_ledger.water_ml.house_tank)==before+expected)
 route.append({"actual_refill_ml":expected,"tank_before":before,"tank_after":before+expected,"actual_ledger":ui.last_result.canonical_stock_receipt.transaction_id})
func run()->void:
 await physics(8);var g=rt.director.goods;assert(g.stock("house-carried","water-potable")==0 and int(b.utility_ledger.water_ml.house_tank)==0)
 # Actual finite paid merchant supply; transfer fixture staged between visits
 # (physical kitchen transfer independently proved by R2 canonical route).
 assert(g.buy("water-ui-paid","shop","kitchen-dry","water-potable",6000).ok and rt.kitchen.transfer("kitchen-dry","house-carried","water-potable",6000).ok);water_source_ml=6000
 await open_actual("house_shower");assert(ui.start_button.disabled and ui.refill_button.text.contains("6.000 L"))
 if mobile:
  ui.scroll_ui.ensure_control_visible(ui.refill_button);await frames(5);var p:Vector2=ui.refill_button.get_global_rect().get_center();touch(2,p,true);touch(2,p,false,true);await frames(4);assert(int(b.utility_ledger.water_ml.house_tank)==0 and ui.cancels==1)
 await refill_actual(6000);assert(ui.start_button.disabled and ui.refill_button.disabled)
 await key(KEY_F3);await key(KEY_F4);await key(KEY_F5);await key(KEY_X);assert(ui.active_station=="house_shower" and not calendar.modal.visible and not shop.modal.visible and not life.modal.visible)
 await close_actual()
 # Same actual S1 historical rain/solar generates finite S6 raw stock & energy.
 # Direct treatment call is fixture staging only; physical S6 treatment route
 # separately proves machine interaction. No external or invented potable stock.
 await advance(1440.*3.);var days:int=3
 while u.raw_ml<200000 and days<10:await advance(1440.);days+=1
 assert(u.raw_ml>=200000 and u.battery_wh>=400 and u.mass_balanced())
 for i in range(20):
  assert(u.treat_water("ui-qa-treatment:%d"%i,10000,"kitchen-dry").ok and rt.kitchen.transfer("kitchen-dry","house-carried","water-potable",10000).ok);test_treated_ml+=10000
  await open_actual("house_shower");var amount:int=10000 if i<19 else 4000;await refill_actual(amount);await close_actual()
 assert(int(b.utility_ledger.water_ml.house_tank)==200000 and g.stock("house-carried","water-potable")==6000 and u.mass_balanced() and u.treated_ml==200000)
 # Actual full tank cap is respected; shower reserves 42 L then partial
 # elapsed shared receipt consumes 21 L; Cancel refunds unused reserve exactly.
 await open_actual("house_shower");assert(ui.refill_button.disabled and ui.refill_button.text=="Tank full" and not ui.start_button.disabled)
 await tap(ui.start_button);assert(ui.action_active() and int(b.utility_ledger.water_ml.house_tank)==158000 and ui.close_button.disabled)
 await key(KEY_ESCAPE);assert(ui.action_active() and ui.active_station=="house_shower")
 await advance(3.);assert(int(n.action.water_used_ml)==21000 and ui.activity_label.text.contains("50%") and ui.activity_label.text.contains("21.000 L"));await tap(ui.cancel_button);assert(not ui.action_active() and int(b.utility_ledger.water_ml.house_tank)==179000)
 await tap(ui.start_button);await advance(6.);assert(not ui.action_active() and int(b.utility_ledger.water_ml.house_tank)==137000 and ui.last_result.ok and g.stock("house-carried","water-potable")==6000)
 await close_actual()
 # Actual prepared meals, exact canonical provenance; selection Max buttons
 # are real input from actual source table, cancellation returns actual food.
 assert(g.buy("water-ui-rice","shop","kitchen-prep","rice-raw",150).ok and g.buy("water-ui-rice-water","shop","kitchen-prep","water-potable",225).ok and rt.kitchen.start("kitchen-stove","rice-pot").ok)
 await advance(20.);assert(g.stock("kitchen-output","cooked-rice")==350 and rt.kitchen.transfer("kitchen-output","house-carried","cooked-rice",350).ok)
 await open_actual("main_table");assert(ui.start_button.disabled and ui.quantities["cooked-rice"].max_value==350);await tap(ui.quantity_max["cooked-rice"]);assert(int(ui.quantities["cooked-rice"].value)==350 and not ui.start_button.disabled)
 await tap(ui.start_button);assert(ui.action_active() and g.stock("meal-reserve","cooked-rice")==350);await tap(ui.cancel_button);assert(not ui.action_active() and g.stock("house-carried","cooked-rice")==350 and g.stock("meal-reserve","cooked-rice")==0)
 await tap(ui.quantity_max["cooked-rice"]);await tap(ui.start_button);await advance(8.);assert(not ui.action_active() and g.stock("house-carried","cooked-rice")==0 and g.stock("meal-reserve","cooked-rice")==0 and n.consumed_total.kcal>0.)
 await close_actual();await key(KEY_F3);assert(calendar.modal.visible);await key(KEY_ESCAPE);await key(KEY_F4);assert(shop.modal.visible);await key(KEY_ESCAPE);await key(KEY_F5);assert(life.modal.visible);await key(KEY_ESCAPE);assert(actor.control_enabled)
 # Persist/restore exact same canonical stock, household tank, utility mass,
 # clock and nutrition proof; no duplicated refills or consumption.
 var c2=Climate.new();assert(c2.initialize(JSON.parse_string(JSON.stringify(c.state()))));var rt2=Runtime.new();assert(rt2.initialize(c2,JSON.parse_string(JSON.stringify(rt.state()))));var u2=Utility.new();assert(u2.setup(c2,rt2.director.goods,Profile.UTILITY_PROFILE) and u2.restore(JSON.parse_string(JSON.stringify(u.state()))));var n2=Needs.new();var util:Dictionary=JSON.parse_string(JSON.stringify(b.utility_ledger));assert(n2.restore(JSON.parse_string(JSON.stringify(n.snapshot())),util,c2.absolute_minute));var b2=Bridge.new();assert(b2.setup(rt2.director.goods,c2.clock,n2,util,"meal-reserve") and b2.restore(JSON.parse_string(JSON.stringify(b.state()))));assert(int(util.water_ml.house_tank)==137000 and rt2.director.goods.stock("house-carried","water-potable")==6000 and u2.treated_ml==200000 and n2.consumed_total.kcal>0.)
 var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/needs-a101-ui");DirAccess.make_dir_recursive_absolute(out);var result:Dictionary={"actual_source":"A100-R2 house shower/table","mobile_synthetic":mobile,"real_paid_water_ml":water_source_ml,"actual_s6_treatment_fixture_ml":test_treated_ml,"actual_historical_days":days,"tank_cap_ml":200000,"carry_remainder_ml":6000,"cancel_unused_refund_ml":21000,"completed_shower_ml":42000,"actual_final_tank_ml":137000,"real_meal_kcal":n.consumed_total.kcal,"utility_mass_balance":u.mass_balanced(),"shared_clock":true,"modal_arbitration":true,"save_restore":true,"physical_android":false,"route":route,"ui":ui.ui_receipt()}
 var f:=FileAccess.open(out.path_join("actual-"+("mobile" if mobile else "desktop")+".json"),FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close()
 print("A101_WATER_NEEDS_UI_ACTUAL_PASS ",{"mobile_synthetic":mobile,"real_paid_water_ml":6000,"treated_ml":200000,"tank_cap_ml":200000,"carry_remainder_ml":6000,"cancel_refund_ml":21000,"completed_shower_ml":42000,"final_tank_ml":137000,"actual_meal_kcal":n.consumed_total.kcal,"modal_guard":true,"save_restore":true,"ui":ui.ui_receipt()});get_tree().quit()
