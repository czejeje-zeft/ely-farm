extends "res://needs_stations_a115_sleep_occupancy.gd"
## Physically located shower: same canonical water reservations and hygiene.
## Refill remains usable by the valve; start shower requires actual standing
## capsule fully on the source tray beneath the shower head.
const ShowerFixture=preload("res://shower_fixture_a115_physical.gd")
var shower_fixture:ShowerFixture
var wash_cover:CanvasLayer
func install(h:HouseA15Builder,p:EstatePlayer,b:RefCounted)->Dictionary:
 var proof:Dictionary=super.install(h,p,b)
 shower_fixture=ShowerFixture.new();shower_fixture.name="ActualShowerFixtureOccupancy";add_child(shower_fixture);assert(shower_fixture.install(h,p))
 wash_cover=CanvasLayer.new();wash_cover.layer=65;add_child(wash_cover);var cover:=ColorRect.new();cover.color=Color(.022,.036,.046,1.);cover.mouse_filter=Control.MOUSE_FILTER_IGNORE;wash_cover.add_child(cover);cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);wash_cover.hide()
 proof["source_shower_fixture"]=shower_fixture.proof();return proof
func showering()->bool:return not bridge.needs.action.is_empty() and bridge.needs.action.kind=="shower"
func start_nonmeal(kind:String,duration:float)->Dictionary:
 if kind!="shower":return super.start_nonmeal(kind,duration)
 if active_station!="house_shower" or not super.actual_reach("house_shower") or action_active():return result({"ok":false,"reason":"Reach the actual shower control"})
 if not shower_fixture.claim():return result({"ok":false,"reason":shower_fixture.last_reason})
 var r:Dictionary=super.start_nonmeal(kind,duration)
 if not r.ok:shower_fixture.release();return r
 wash_cover.show();title.text="Showering • privacy mode";return r
func actual_reach(id:String)->bool:
 if id=="house_shower" and is_instance_valid(shower_fixture) and shower_fixture.active:return super.actual_reach(id) and shower_fixture.valid_active()
 return super.actual_reach(id)
func release_shower_if_done()->void:
 if is_instance_valid(shower_fixture) and shower_fixture.active and not showering():shower_fixture.release();wash_cover.hide();title.text="Shared bathroom shower"
func cancel_action()->Dictionary:
 var r:Dictionary=super.cancel_action();release_shower_if_done();return r
func consume_receipt(receipt:Dictionary,activity:String,paused:bool)->Dictionary:
 var r:Dictionary=super.consume_receipt(receipt,activity,paused);release_shower_if_done();return r
func seating_blocks_save()->bool:return super.seating_blocks_save() or (is_instance_valid(shower_fixture) and shower_fixture.active)
func refresh_actions()->void:
 super.refresh_actions()
 if active_station!="house_shower" or not is_instance_valid(shower_fixture):return
 if shower_fixture.active:title.text="Showering • privacy mode"
 elif not action_active() and is_instance_valid(start_button) and not shower_fixture.inside():
  start_button.disabled=true;var line:=label_line("Close this panel, step fully onto the shower tray beneath the head, then use the valve.");actions.add_child(line)
