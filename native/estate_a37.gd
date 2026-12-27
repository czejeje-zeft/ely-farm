extends "res://estate_a35.gd"
var forage:ForageA20Builder
var qa_a37:bool=false
var resume_a37:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA37.new()
func create_grass()->EstateGrass:return EstateGrassA37.new()
func a33_path()->String:return "user://elyfarm-a37-qa-save.json" if qa_a37 or resume_a37 else "user://elyfarm-a37-save.json"
func _ready()->void:
 qa_a37="--a37-forage-qa" in OS.get_cmdline_user_args();resume_a37="--a37-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 forage=(geometry as EstateGeometryA37).forage;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M3/forage-a37/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | FORAGE A37"
 if qa_a37:call_deferred("forage_route_a37")
 elif resume_a37:call_deferred("verify_a37_resume")
func candidate_saved_state()->Dictionary:
 forage=(geometry as EstateGeometryA37).forage
 var before:Dictionary=forage.stock.state();var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 var seals:Variant=d.get("forage_closed",{})
 if not seals is Dictionary or not forage.stock.restore({"version":1,"closed":seals,"stock":d.grain.ledger}):
  forage.stock.restore(before);loaded={};return {}
 return d
func save_and_menu()->void:
 if write_a30_save():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a37.tscn")
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if forage:d["forage_closed"]=forage.stock.sealed.duplicate()
 return d
func toggle_pause()->void:
 super.toggle_pause()
 if forage:forage.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
func toggle_map()->void:
 super.toggle_map()
 if forage:forage.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
func _process(dt:float)->void:
 super._process(dt)
 if is_instance_valid(bank_hud) and is_instance_valid(forage):
  if Rect2(184.,131.,36.,23.).has_point(Vector2(player.position.x+200.,player.position.z+125.)):
   var m:Dictionary=grain.ledger.totals();bank_hud.visible=true;bank_hud.text="Forage ledger | Straw %d kg · Silage %d kg | sample simulation stock"%[m.dry_straw,m.wet_silage]
func forage_go(x:float,z:float,label:String)->void:await walk_a30(forage.to_global(Vector3(x,.04,z)),label)
func forage_route_a37()->void:
 assert(grain.ledger==forage.stock.ledger);var base:=grain.ledger.totals()
 player.position=geometry.v(180.,154.2,.08);player.velocity=Vector3.ZERO
 await forage_go(-.85,10.15,"straw receiving port")
 await actual_bank_interact(forage.ports["hay-in"],0.,-.33,26);assert(grain.ledger.mass("hay-bank")==18150);await shot_a30("01-straw-intake")
 await forage_go(.85,10.15,"straw dispatch port");await actual_bank_interact(forage.ports["hay-out"],0.,-.33,26)
 assert(grain.ledger.mass("hay-bank")==18000 and grain.ledger.mass("out-straw")==150)
 await forage_go(0.,8.05,"barn central aisle");await forage_go(0.,-7.5,"walk through dry feed storage");player.set_orientation(PI,-.04);for i in range(8):await get_tree().physics_frame
 await shot_a30("02-hay-storage")
 await forage_go(0.,10.7,"return from barn");await forage_go(11.,10.7,"yard silo lane");await forage_go(11.46,9.2,"sealed withdrawal port")
 await actual_bank_interact(forage.ports["silage-3-out"],0.,-.38,20);assert(grain.ledger.mass("silage-3")==7000 and forage.stock.sealed["silage-3"])
 await forage_go(11.,9.2,"cover control");await actual_bank_interact(forage.ports["silage-3-seal"],0.,-.38,80)
 assert(not forage.stock.sealed["silage-3"] and not forage.bunkers["silage-3"].busy and not forage.bunkers["silage-3"].tarp.visible);await shot_a30("03-open-silage")
 await forage_go(11.46,9.2,"opened withdrawal port");await actual_bank_interact(forage.ports["silage-3-out"],0.,-.38,25)
 assert(grain.ledger.mass("silage-3")==6750 and grain.ledger.mass("out-silage")==250)
 await forage_go(11.,9.2,"reseal");await actual_bank_interact(forage.ports["silage-3-seal"],0.,-.38,80);assert(forage.stock.sealed["silage-3"])
 await forage_go(11.,10.2,"service lane");await forage_go(23.54,10.2,"empty bunker approach");await forage_go(23.54,9.2,"empty bunker intake")
 await actual_bank_interact(forage.ports["silage-9-in"],0.,-.38,25);assert(grain.ledger.mass("silage-9")==250)
 await forage_go(24.,9.2,"empty bunker now loaded");await actual_bank_interact(forage.ports["silage-9-seal"],0.,-.38,80);assert(forage.stock.sealed["silage-9"]);await shot_a30("04-resealed-bunker")
 assert(grain.ledger.totals()==base);assert(write_a30_save())
 var d:=GameState.read_json(save_path);assert(not d.has("forage_ledger") and d.grain.ledger.masses["out-straw"]==150 and d.grain.ledger.masses["out-silage"]==250 and d.forage_closed["silage-9"])
 var proof={"rendered":DisplayServer.get_name()!="headless","shared_stock_ledger":grain.ledger==forage.stock.ledger,"replacement":(geometry as EstateGeometryA37).forage_replacement,"actual_travel_m":travel_m,"route":route_a30,"baseline_totals":base,"final_totals":grain.ledger.totals(),"storage_snapshot":d.grain.ledger,"seal_state":d.forage_closed,"renders":evidence_a30,"physical_android":false}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();print("ESTATE_A37_FORAGE_OK ",proof);get_tree().quit()
func verify_a37_resume()->void:
 assert(loaded.has("forage_closed") and grain.ledger==forage.stock.ledger)
 assert(grain.ledger.mass("out-straw")==150 and grain.ledger.mass("out-silage")==250 and grain.ledger.mass("silage-9")==250 and forage.stock.sealed["silage-9"])
 var p:=Vector3(loaded.position[0],loaded.position[1],loaded.position[2]);assert(player.position.distance_to(p)<.3);await shot_a30("05-resume")
 var proof={"rendered":DisplayServer.get_name()!="headless","shared_stock_ledger":true,"stock":grain.ledger.state(),"seals":forage.stock.sealed,"position_restored":true}
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();print("ESTATE_A37_RESUME_OK ",proof);get_tree().quit()
