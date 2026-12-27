extends "res://estate_a33.gd"
var grain:FeedBankA19Builder
var qa_a35:bool=false
var resume_a35:bool=false
var bank_hud:Label
func create_geometry()->EstateGeometry:return EstateGeometryA35.new()
func a33_path()->String:return "user://elyfarm-a35-qa-save.json" if qa_a35 or resume_a35 else "user://elyfarm-a35-save.json"
func _ready()->void:
 qa_a35="--a35-feedbank-qa" in OS.get_cmdline_user_args();resume_a35="--a35-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 grain=(geometry as EstateGeometryA35).grain;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M3/feedbank-a35/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | FEED BANK A35"
 bank_hud=Label.new();bank_hud.position=Vector2(20,124);bank_hud.add_theme_font_size_override("font_size",16);bank_hud.add_theme_color_override("font_outline_color",Color("#18251e"));bank_hud.add_theme_constant_override("outline_size",5);overlay_root.add_child(bank_hud);bank_hud.hide()
 if qa_a35:call_deferred("feedbank_route_a35")
 elif resume_a35:call_deferred("verify_a35_resume")
func candidate_saved_state()->Dictionary:
 grain=(geometry as EstateGeometryA35).grain
 var bank_before:=grain.ledger.state();var door_before:=grain.shutter.state()
 var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 var saved:Variant=d.get("grain",{})
 if not saved is Dictionary or not grain.ledger.restore(saved.get("ledger",{})) or not grain.shutter.restore(saved.get("shutter",{})):
  grain.ledger.restore(bank_before);grain.shutter.restore(door_before);loaded={};return {}
 return d
func save_and_menu()->void:
 if write_a30_save():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a35.tscn")
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if grain:d["grain"]={"ledger":grain.ledger.state(),"shutter":grain.shutter.state()}
 return d
func toggle_pause()->void:
 super.toggle_pause()
 if grain:grain.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
func toggle_map()->void:
 super.toggle_map()
 if grain:grain.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
func _process(dt:float)->void:
 super._process(dt)
 if is_instance_valid(bank_hud) and is_instance_valid(grain):
  var inside:bool=Rect2(173.,130.,14.,24.).has_point(Vector2(player.position.x+200.,player.position.z+125.))
  bank_hud.visible=inside
  if inside:
   var m:Dictionary=grain.ledger.totals();bank_hud.text="Grain bank | Rice %d kg · Maize %d kg | sample simulation stock"%[m.rice,m.maize]
func bank_go(x:float,z:float,label:String)->void:await walk_a30(grain.to_global(Vector3(x,.04,z)),label)
func actual_bank_interact(target:EstateInteractable,yaw:float,pitch:float,frames:int)->void:
 player.set_orientation(yaw,pitch);for i in range(8):await get_tree().physics_frame
 assert(player.focused_interactable==target,"grain raycast "+target.name);await tap_a30("interact");for i in range(frames):await get_tree().physics_frame
func feedbank_route_a35()->void:
 var initial:=grain.ledger.totals()
 player.position=geometry.v(105.25,102.1,.08);player.velocity=Vector3.ZERO
 for row in [[125.,103.,"greenhouse exit"],[145.5,105.,"farm service path"],[170.,120.,"farm road"],[172.,131.,"grain bank west"],[172.,154.2,"south of grain bank"],[180.,154.2,"grain receiving apron"]]:await walk_a30(geometry.v(row[0],row[1]),row[2],true)
 await bank_go(0.,11.05,"shutter approach");await shot_a30("01-grain-exterior")
 await actual_bank_interact(grain.shutter,0.,-.04,330);assert(grain.shutter.opened and not grain.shutter.moving)
 await bank_go(0.,8.6,"grain entry");await bank_go(0.,3.03,"central aisle");await shot_a30("02-grain-warehouse")
 await bank_go(-.9,2.99,"rice deposit");var before:int=grain.ledger.mass("rice-3");await actual_bank_interact(grain.ports["rice-3-in"],PI*.5,-.23,30)
 assert(grain.ledger.mass("rice-3")==before+25 and grain.ledger.mass("receive-rice")==975);await shot_a30("03-rice-deposit")
 await bank_go(-.9,2.03,"rice withdrawal");await actual_bank_interact(grain.ports["rice-3-out"],PI*.5,-.23,30)
 assert(grain.ledger.mass("rice-3")==before and grain.ledger.mass("out-rice")==25)
 await bank_go(0.,2.03,"central aisle return");await bank_go(.9,-1.07,"maize deposit");before=grain.ledger.mass("maize-2");await actual_bank_interact(grain.ports["maize-2-in"],-PI*.5,-.23,30)
 assert(grain.ledger.mass("maize-2")==before+25 and grain.ledger.mass("receive-maize")==975);await shot_a30("04-maize-deposit")
 await bank_go(.9,-2.03,"maize withdrawal");await actual_bank_interact(grain.ports["maize-2-out"],-PI*.5,-.23,30)
 assert(grain.ledger.mass("maize-2")==before and grain.ledger.mass("out-maize")==25 and grain.ledger.totals()==initial)
 assert(write_a30_save());var d:=GameState.read_json(save_path);assert(d.grain.ledger.masses["out-rice"]==25 and d.grain.ledger.masses["out-maize"]==25 and d.grain.shutter.open)
 var report={"rendered":DisplayServer.get_name()!="headless","canonical":[175,132,10,20],"removed_proxy":(geometry as EstateGeometryA35).grain_replacement,"actual_travel_m":travel_m,"route":route_a30,"baseline_totals":initial,"final_totals":grain.ledger.totals(),"stored_snapshot":d.grain,"renders":evidence_a30,"physical_android":false,"limitations":"sample transfer ledger, not actual feed sufficiency or complete farm simulation"}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close();print("ESTATE_A35_FEEDBANK_OK ",report);get_tree().quit()
func verify_a35_resume()->void:
 assert(loaded.has("grain") and grain.ledger.mass("out-rice")==25 and grain.ledger.mass("out-maize")==25 and grain.shutter.opened)
 var pos:=Vector3(loaded.position[0],loaded.position[1],loaded.position[2]);assert(player.position.distance_to(pos)<.3)
 await shot_a30("05-grain-resume")
 # Independent matched visual views after validating saved actor state;
 # reposition for inspection only, never saved as progression.
 player.position=grain.to_global(Vector3(0,.17,3.1));player.velocity=Vector3.ZERO;player.set_orientation(0.,-.04);await shot_a30("06-grain-interior-revised")
 player.position=geometry.v(167.8,159.5,.08);player.velocity=Vector3.ZERO;await aim_a30(geometry.v(180,142,2.5));await shot_a30("07-grain-exterior-wide")
 # Discrete diagnostic to identify residual geometry ownership, never
 # present hidden neighboring buildings as final estate render.
 if "--a35-source-inspect" in OS.get_cmdline_user_args():
  geometry.roots["farm"].hide();await shot_a30("08-debug-with-old-farm-hidden");geometry.roots["farm"].show()
 var proof={"rendered":DisplayServer.get_name()!="headless","position_restored":true,"stock":grain.ledger.state(),"shutter":grain.shutter.state()}
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();print("ESTATE_A35_RESUME_OK ",proof);get_tree().quit()
