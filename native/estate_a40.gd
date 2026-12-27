extends "res://estate_a37.gd"
var shop:WorkshopA17Builder
var qa_a40:bool=false
var resume_a40:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA40.new()
func create_grass()->EstateGrass:return EstateGrassA40.new()
func a33_path()->String:return "user://elyfarm-a40-qa-save.json" if qa_a40 or resume_a40 else "user://elyfarm-a40-save.json"
func _ready()->void:
 qa_a40="--a40-workshop-qa" in OS.get_cmdline_user_args();resume_a40="--a40-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 shop=(geometry as EstateGeometryA40).workshop;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M3/workshop-a40/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | WORKSHOP A40"
 if qa_a40:call_deferred("workshop_route")
 elif resume_a40:call_deferred("verify_a40_resume")
func candidate_saved_state()->Dictionary:
 shop=(geometry as EstateGeometryA40).workshop
 var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 var s:Variant=d.get("workshop",{})
 if not s is Dictionary:return {}
 var before:Dictionary={"shutter":shop.shutter.state(),"door":shop.service_door.state(),"drill":shop.drill.state()}
 if not shop.shutter.restore(s.get("shutter",{})) or not shop.service_door.restore(s.get("door",{})) or not shop.drill.restore(s.get("drill",{})):
  shop.shutter.restore(before.shutter);shop.service_door.restore(before.door);shop.drill.restore(before.drill);loaded={};return {}
 return d
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if shop:d["workshop"]={"shutter":shop.shutter.state(),"door":shop.service_door.state(),"drill":shop.drill.state()}
 return d
func save_and_menu()->void:
 if write_a30_save():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a40.tscn")
func sync_shop_pause()->void:
 if shop:
  shop.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
  if shop.drill.motor:shop.drill.motor.stream_paused=pause_ui.visible
  if shop.shutter.motor:shop.shutter.motor.stream_paused=pause_ui.visible
func toggle_pause()->void:
 super.toggle_pause();sync_shop_pause()
func toggle_map()->void:
 super.toggle_map();sync_shop_pause()
func shop_go(x:float,z:float,label:String)->void:await walk_a30(shop.to_global(Vector3(x,.17,z)),label)
func workshop_route()->void:
 player.position=shop.to_global(Vector3(0,.04,8.));player.velocity=Vector3.ZERO;player.set_orientation(0.,-.04)
 Input.action_press("forward");for i in range(85):await get_tree().physics_frame
 Input.action_release("forward");player.velocity=Vector3.ZERO
 var closed_z:float=shop.to_local(player.global_position).z
 assert(closed_z>6.20 and closed_z<6.55,"actual closed shutter collision "+str(closed_z))
 await shop_go(0.,7.10,"approach shutter");player.set_orientation(0.,-.04);await shot_a30("01-closed-workshop")
 await actual_bank_interact(shop.shutter,0.,-.04,340);assert(shop.shutter.opened and not shop.shutter.moving)
 await shop_go(1.46,6.90,"entry side");await shop_go(1.65,4.95,"inside service bay");await shot_a30("02-open-service-bay")
 await shop_go(1.65,-3.50,"central aisle");await shop_go(2.64,-3.50,"drill approach")
 await actual_bank_interact(shop.drill,-PI*.5,-.30,85);assert(shop.drill.guard_closed and not shop.drill.motor_active)
 await actual_bank_interact(shop.drill,-PI*.5,-.30,110);assert(shop.drill.motor_active and shop.drill.actual_revolutions>15.);assert(shop.drill.motor.playing);await shot_a30("03-drill-operating")
 var before:float=shop.drill.actual_revolutions;toggle_pause();await get_tree().create_timer(.45,true).timeout
 assert(is_equal_approx(shop.drill.actual_revolutions,before));toggle_pause()
 await actual_bank_interact(shop.drill,-PI*.5,-.30,20);assert(not shop.drill.motor_active and not shop.drill.motor.playing)
 await shop_go(1.65,-3.50,"return aisle");await shop_go(1.65,4.90,"return bay");await shop_go(1.70,7.40,"exit shutter")
 await shop_go(2.55,7.35,"control station");await actual_bank_interact(shop.shutter,0.,-.35,270);assert(not shop.shutter.opened and not shop.shutter.moving)
 assert(write_a30_save())
 var report={"rendered":DisplayServer.get_name()!="headless","actual_travel_m":travel_m,"blocked_closed_shutter_z":closed_z,"actual_drill_revolutions":before,"pause_freeze":true,"save":state_a30().workshop,"removed_proxy":(geometry as EstateGeometryA40).workshop_replacement,"route":route_a30,"renders":evidence_a30,"physical_android":false}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"	"));f.close();print("ESTATE_A40_WORKSHOP_OK ",report);get_tree().quit()
func verify_a40_resume()->void:
 assert(loaded.has("workshop") and not shop.shutter.opened and shop.drill.guard_closed and not shop.drill.motor_active)
 var p:=Vector3(loaded.position[0],loaded.position[1],loaded.position[2]);assert(player.position.distance_to(p)<.3)
 player.set_orientation(0.,-.04);await shot_a30("04-resume")
 # Explicit after-resume inspection; do not change saved position.
 player.position=shop.to_global(Vector3(6.9,.04,11.5));player.velocity=Vector3.ZERO;await aim_a30(shop.to_global(Vector3(0.,2.3,5.9)));await shot_a30("05-front-inspect")
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":DisplayServer.get_name()!="headless","restored":state_a30().workshop,"position_restored":true},"	"));f.close()
 print("ESTATE_A40_RESUME_OK");get_tree().quit()
