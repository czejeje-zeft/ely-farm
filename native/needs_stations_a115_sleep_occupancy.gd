extends "res://needs_stations_a115_r5_recovery.gd"
## Isolated gameplay candidate. No new inventory, utility supply, clock,
## sleep duration or nutrition. Existing canonical sleep receipt only.
const BedOccupancy=preload("res://sleep_bed_occupancy_a115.gd")
var sleep_berth:BedOccupancy
var sleep_fade:CanvasLayer
func install(h:HouseA15Builder,p:EstatePlayer,b:RefCounted)->Dictionary:
 var proof:Dictionary=super.install(h,p,b)
 sleep_berth=BedOccupancy.new();sleep_berth.name="SourceMattressSleepOccupancy";add_child(sleep_berth);assert(sleep_berth.install(h,p,targets.main_bed.target_body))
 sleep_fade=CanvasLayer.new();sleep_fade.layer=65;add_child(sleep_fade)
 var cover:=ColorRect.new();cover.color=Color(.016,.021,.030,1.);cover.mouse_filter=Control.MOUSE_FILTER_IGNORE;cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sleep_fade.add_child(cover);sleep_fade.hide()
 proof["source_sleep_berth"]=sleep_berth.proof();return proof
func sleeping()->bool:return not bridge.needs.action.is_empty() and bridge.needs.action.kind=="sleep"
func start_nonmeal(kind:String,duration:float)->Dictionary:
 if kind!="sleep":return super.start_nonmeal(kind,duration)
 if active_station!="main_bed" or not super.actual_reach("main_bed") or action_active():return result({"ok":false,"reason":"Reach the actual bed before sleeping"})
 if not sleep_berth.claim():return result({"ok":false,"reason":sleep_berth.last_reason if not sleep_berth.last_reason.is_empty() else "Actual sleep berth unavailable"})
 var r:Dictionary=super.start_nonmeal(kind,duration)
 if not r.ok:sleep_berth.release();return r
 sleep_fade.show();title.text="Sleeping • master bedroom";return r
func actual_reach(id:String)->bool:
 if id=="main_bed" and is_instance_valid(sleep_berth) and sleep_berth.occupied():return super.actual_reach(id) and sleep_berth.active_valid()
 return super.actual_reach(id)
func release_sleep_if_done()->void:
 if is_instance_valid(sleep_berth) and sleep_berth.occupied() and not sleeping():
  sleep_berth.release();sleep_fade.hide();title.text="Master bed"
func cancel_action()->Dictionary:
 var r:Dictionary=super.cancel_action();release_sleep_if_done();return r
func consume_receipt(receipt:Dictionary,activity:String,paused:bool)->Dictionary:
 var r:Dictionary=super.consume_receipt(receipt,activity,paused);release_sleep_if_done();return r
func seating_blocks_save()->bool:return super.seating_blocks_save() or (is_instance_valid(sleep_berth) and sleep_berth.occupied())
func refresh_actions()->void:
 super.refresh_actions()
 if active_station=="main_bed" and is_instance_valid(sleep_berth) and sleep_berth.occupied():title.text="Sleeping • master bedroom"
