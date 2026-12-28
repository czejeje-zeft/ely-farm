extends "res://needs_stations_a100_r2.gd"
## A101 shared utility retrofit. Actual shower target; no invented supply.
## Carried water must be moved into a finite household service tank. Later
## actual S6 water treatment can fill this same tank using a physical port.
signal modal_opened
signal modal_closed
const HOUSE_TANK_CAPACITY_ML:int=200000
func offer_station(id:String)->bool:
 var was_open:bool=not active_station.is_empty()
 var opened:bool=super.offer_station(id)
 if opened and not was_open:modal_opened.emit()
 return opened
func close_station()->void:
 var was_open:bool=not active_station.is_empty()
 super.close_station()
 if was_open and active_station.is_empty():modal_closed.emit()
func refresh_actions()->void:
 super.refresh_actions()
 if active_station!="house_shower" or action_active():return
 var tank:int=int(bridge.utility_ledger.water_ml.get("house_tank",0))
 var available:int=bridge.goods.stock("house-carried","water-potable")
 var n:=Button.new();n.name="RefillActualTank";n.text="Refill from carried water (%.1f L / %.0f L tank)"%[tank/1000.,HOUSE_TANK_CAPACITY_ML/1000.]
 n.disabled=available<=0 or tank>=HOUSE_TANK_CAPACITY_ML;n.custom_minimum_size.y=44;n.pressed.connect(refill_tank);actions.add_child(n)
func refill_tank()->Dictionary:
 if active_station!="house_shower" or action_active() or not actual_reach("house_shower"):
  return result({"ok":false,"reason":"Reach the actual shower service tank; finish any active action"})
 var tank:int=int(bridge.utility_ledger.water_ml.get("house_tank",0))
 var available:int=bridge.goods.stock("house-carried","water-potable")
 var count:int=mini(available,HOUSE_TANK_CAPACITY_ML-tank)
 if count<=0:return result({"ok":false,"reason":"No carried water or tank full"})
 var tx:String="house-tank-refill:"+str(bridge.goods.transactions.size()+1)
 var moved:Dictionary=bridge.goods.consume(tx,"house-carried","water-potable",count,"physical household service tank refill")
 if not moved.ok:return result(moved)
 bridge.utility_ledger.water_ml.house_tank=tank+count
 var done:=result({"ok":true,"qty_ml":count,"tank_ml":tank+count,"canonical_stock_receipt":moved})
 feedback.text="Refilled %.1f L from carried water."%(count/1000.)
 return done
func _input(event:InputEvent)->void:
 # While the station owns the world, existing input/keyboard cannot open
 # competing map/calendar/shop or move/equip unexpectedly. Native controls
 # remain operable by GUI; numbers still type in meal quantity widgets.
 if active_station.is_empty() or not event is InputEventKey or not event.pressed:return
 if event.physical_keycode==KEY_ESCAPE or event.keycode==KEY_ESCAPE:
  if not action_active():close_station()
  get_viewport().set_input_as_handled();return
 var key:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
 if key in [KEY_M,KEY_V,KEY_TAB,KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_E,KEY_Q,KEY_R,KEY_G,KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE,KEY_SHIFT]:
  get_viewport().set_input_as_handled()
