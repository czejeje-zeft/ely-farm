extends "res://estate_a51.gd"
var fish_school:FishA52School
var aquatic:AquaticA52Controller
var sluices:Dictionary={}
var fish_feeders:Dictionary={}
var qa_a52:bool=false
var resume_a52:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA52.new()
func a33_path()->String:return "user://elyfarm-a52-qa-save.json" if qa_a52 or resume_a52 else "user://elyfarm-a52-save.json"
func bind_aquatic()->void:
 var g:=geometry as EstateGeometryA52;fish_school=g.fish_school;aquatic=g.aquatic;sluices=g.sluices;fish_feeders=g.fish_feeders
func _ready()->void:
 qa_a52="--a52-water-qa" in OS.get_cmdline_user_args();resume_a52="--a52-resume-qa" in OS.get_cmdline_user_args()
 await super._ready();bind_aquatic();save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M5/aquatic-a52/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | AQUATIC FARM A52"
 if qa_a52:call_deferred("water_route")
 elif resume_a52:call_deferred("verify_water_resume")
func candidate_saved_state()->Dictionary:
 bind_aquatic();var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 if not fish_school.restore(d.get("fish_school",{})):loaded={};return {}
 var g:Variant=d.get("sluices")
 if not g is Dictionary or g.size()!=sluices.size():loaded={};return {}
 for id in sluices:
  if not g.has(id) or not g[id] is Array or g[id].size()!=2:loaded={};return {}
  for i in range(2):
   if not sluices[id][i].restore(g[id][i]):loaded={};return {}
 return d
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30();var states:Dictionary={}
 if fish_school:d["fish_school"]=fish_school.state()
 for id in sluices:states[id]=[sluices[id][0].state(),sluices[id][1].state()]
 d["sluices"]=states;return d
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a52.tscn")
func sync_aquatic_pause()->void:
 var stopped:bool=pause_ui.visible or map_ui.visible
 if fish_school:fish_school.process_mode=Node.PROCESS_MODE_DISABLED if stopped else Node.PROCESS_MODE_INHERIT
 for pair in sluices.values():
  for gate in pair:gate.process_mode=Node.PROCESS_MODE_DISABLED if stopped else Node.PROCESS_MODE_INHERIT
func toggle_pause()->void:
 super.toggle_pause();sync_aquatic_pause()
func toggle_map()->void:
 super.toggle_map();sync_aquatic_pause()
func stage_gate(g:SluiceA52)->void:
 var pt:=g.focus_world();var dir:=g.global_basis.x*g.inside_sign;player.global_position=pt+dir*1.05;player.position.y=.08;player.velocity=Vector3.ZERO;await aim_a30(pt);await wait_ticks(8);assert(player.focused_interactable==g,"actual sluice raycast "+g.cell_id+" "+g.end_id)
func stage_fish_feed(id:String)->void:
 var f:FishFeedA52=fish_feeders[id];var west:bool=fish_school.cells[id].edge=="west";var dir:=Vector3.RIGHT if west else Vector3.BACK;player.global_position=f.global_position+dir*1.2;player.position.y=.08;player.velocity=Vector3.ZERO;await aim_a30(f.global_position+Vector3.UP*.32);await wait_ticks(8);assert(player.focused_interactable==f,"fish feed actual raycast "+id)
func water_route()->void:
 var records:Array=[];var original:int=fish_school.feed_stock_g
 # Capture existing real waterfowl agents after actual elapsed simulation.
 for kind in ["duck","goose"]:
  var p:Rect2=AquaticA52Controller.PONDS[kind];player.position=geometry.v(p.get_center().x,p.end.y+.65,.08);player.velocity=Vector3.ZERO;await aim_a30(geometry.v(p.get_center().x,p.get_center().y,-.05))
  var ready:bool=false
  for i in range(4800):
   if aquatic.metrics(living).currently_swimming[kind]>0:ready=true;break
   await get_tree().physics_frame
  assert(ready,"waterfowl actually in pond "+kind+" "+str(aquatic.metrics(living)));print("A52_WATERFOWL_ACTUAL ",kind," ",aquatic.metrics(living));await shot_a30(kind+"-actual-swimming")
 for id in sluices:
  var pair:Array=sluices[id]
  for i in range(2):
   var g:SluiceA52=pair[i];await stage_gate(g);await tap_a30("interact");await wait_ticks(150);assert(g.opened and not g.moving and g.fraction>.99)
   if i==0:await shot_a30(id+"-sluice-open")
   if i==1:await stage_gate(g);await tap_a30("interact");await wait_ticks(150);assert(not g.opened and not g.moving and g.fraction<.01)
  await stage_fish_feed(id);await tap_a30("interact");await wait_ticks(60);assert(fish_school.cells[id].feed_delivered_g==300 and fish_school.valid())
  var rect:Rect2=fish_school.cells[id].rect;var p:=rect.get_center();var west:bool=fish_school.cells[id].edge=="west";player.position=geometry.v(3.65,p.y+1.1,.08) if west else geometry.v(p.x+1.1,3.65,.08);player.velocity=Vector3.ZERO;await aim_a30(geometry.v(p.x,p.y,-.58));await shot_a30(id+"-fish-cell");if DisplayServer.get_name()!="headless":assert(int(fish_school.visible_by_species.get(id,0))>0,"actual fish geometry visible in local batch "+id)
  print("A52_CELL_ACTUAL ",id," ",fish_school.metrics())
  records.append({"species":id,"inlet_open":pair[0].opened,"outlet_closed":not pair[1].opened,"feed_delivered_g":fish_school.cells[id].feed_delivered_g,"simulated_count":fish_school.cells[id].count,"native_visible":fish_school.visible_by_species.get(id,0)})
 assert(fish_school.feed_stock_g==original-1500 and fish_school.valid())
 var snapshot:Dictionary=aquatic.metrics(living);assert(snapshot.pen_escapes==0 and snapshot.pond_visits.duck>0 and snapshot.pond_visits.goose>0);assert(write_a30_save())
 var proof={"actual_gate_interactions":records,"fish":fish_school.metrics(),"waterfowl":snapshot,"renders":evidence_a30,"rendered":DisplayServer.get_name()!="headless","physical_android":false,"limitations":"Sample fish stock and feed mass diagnostic, not biological stocking or nutrition guidance. Water gates move physically but not a hydraulic engineering or water-level solver; fish screens retain compartment boundaries. Waterfowl use source locomotion below waterline, not a captured swimming clip."};var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();print("ESTATE_A52_WATER_OK ",proof);get_tree().quit()
func verify_water_resume()->void:
 assert(loaded.has("fish_school") and loaded.has("sluices") and fish_school.valid())
 assert(fish_school.feed_stock_g==18500)
 for id in sluices:assert(sluices[id][0].opened and not sluices[id][1].opened)
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"restored":true,"fish":fish_school.metrics(),"waterfowl":aquatic.metrics(living),"rendered":DisplayServer.get_name()!="headless"},"\t"));f.close();print("ESTATE_A52_RESUME_OK");get_tree().quit()
