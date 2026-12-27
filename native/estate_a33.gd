extends "res://estate_a31.gd"
var bays:Array[GreenhouseA33Builder]=[]
var qa_a33:bool=false
var resume_a33:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA33.new()
func a33_path()->String:return "user://elyfarm-a33-qa-save.json" if qa_a33 or resume_a33 else "user://elyfarm-a33-save.json"
func _ready()->void:
 qa_a33="--a33-greenhouse-qa" in OS.get_cmdline_user_args();resume_a33="--a33-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 bays=(geometry as EstateGeometryA33).greenhouse_bays;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M3/greenhouse-a33/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | GREENHOUSE A33"
 if qa_a33:call_deferred("greenhouse_route_a33")
 elif resume_a33:call_deferred("verify_a33_resume")
func candidate_saved_state()->Dictionary:
 bays=(geometry as EstateGeometryA33).greenhouse_bays;save_path=a33_path()
 var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 var snaps:Variant=d.get("greenhouses",[])
 if not snaps is Array or snaps.size()!=4:loaded={};return {}
 var before:Array=[];for gh in bays:before.append(gh.snapshot())
 for i in range(4):
  if not bays[i].restore_snapshot(snaps[i]):
   for j in range(4):bays[j].restore_snapshot(before[j])
   loaded={};return {}
 return d
func save_and_menu()->void:
 if write_a30_save():
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a33.tscn")
func toggle_pause()->void:
 super.toggle_pause()
 for gh in bays:gh.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
func toggle_map()->void:
 super.toggle_map()
 for gh in bays:gh.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible else Node.PROCESS_MODE_INHERIT
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30();var snaps:Array=[];for gh in bays:snaps.append(gh.snapshot())
 d["greenhouses"]=snaps;return d
func local_go(gh:GreenhouseA33Builder,x:float,z:float,label:String)->void:
 await walk_a30(gh.to_global(Vector3(x,.035,z)),label)
func interact_gh(target:Node3D,yaw:float,pitch:float)->void:
 player.set_orientation(yaw,pitch);for i in range(8):await get_tree().physics_frame
 assert(player.focused_interactable==target,"actual greenhouse raycast "+str(target.name));await tap_a30("interact")
func greenhouse_route_a33()->void:
 assert(bays.size()==4)
 player.position=bays[0].to_global(Vector3(.25,.035,14.15));player.velocity=Vector3.ZERO;player.set_pov(false)
 for i in range(10):await get_tree().physics_frame
 var results:Array=[]
 for i in range(4):
  var gh:=bays[i]
  await local_go(gh,.25,13.55,"bay %d apron"%(i+1))
  await interact_gh(gh.door_front,0.,-.04)
  for j in range(70):await get_tree().physics_frame
  assert(gh.door_front.opened and not gh.door_front.moving)
  await local_go(gh,0.,11.66,"bay %d entrance"%(i+1))
  if i==0 or i==3:await shot_a30("0%d-aisle"%(i+1))
  await local_go(gh,.18,11.55,"bay %d valve"%(i+1));var b:float=gh.valve.moisture
  await interact_gh(gh.valve,-PI*.5,-.42);assert(gh.valve.active)
  for j in range(180):await get_tree().physics_frame
  var w:float=gh.valve.moisture;assert(w>b+.016)
  await interact_gh(gh.valve,-PI*.5,-.42);assert(not gh.valve.active)
  await local_go(gh,.12,10.15,"bay %d harvest approach"%(i+1))
  await interact_gh(gh.harvest,-PI*.5,-.78);assert(gh.harvest.harvested and gh.harvest.basket_count==1)
  if i==0 or i==3:await shot_a30("0%d-leaves-after-harvest"%(i+1))
  for next in range(i+1,4):assert(not bays[next].harvest.harvested,"independent bay state")
  results.append({"bay":i+1,"center_plan":[75+10*i,87.5],"plants":gh.plant_instances,"leaf_materials_tuned":gh.revised_leaf_materials,"moisture_before":b,"after":w,"harvest":gh.harvest.state()})
  if i<3:
   await local_go(gh,0.,11.66,"bay %d exit aisle"%(i+1));await local_go(gh,.25,14.1,"bay %d exit apron"%(i+1))
   await walk_a30(bays[i+1].to_global(Vector3(.25,.035,14.1)),"walk to next canonical greenhouse")
 assert(write_a30_save());var data:=GameState.read_json(save_path);assert(data.greenhouses.size()==4)
 for snap in data.greenhouses:assert(snap.harvest.basket_lettuce==1 and snap.front.open)
 var report={"rendered":DisplayServer.get_name()!="headless","replacement":(geometry as EstateGeometryA33).greenhouse_replacement,"bays":results,"actual_input_travel_m":travel_m,"route":route_a30,"renders":evidence_a30,"independent_harvest":true,"physical_android":false}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"\t"));f.close();print("ESTATE_A33_ROUTE_OK ",report);get_tree().quit()
func verify_a33_resume()->void:
 assert(not loaded.is_empty() and loaded.greenhouses.size()==4)
 for gh in bays:assert(gh.harvest.harvested and gh.harvest.basket_count==1 and gh.door_front.opened and not gh.valve.active)
 var pos:=Vector3(loaded.position[0],loaded.position[1],loaded.position[2]);assert(player.position.distance_to(pos)<.3)
 await shot_a30("05-four-bay-resume")
 var proof={"rendered":DisplayServer.get_name()!="headless","saved_position_restored":true,"snapshot":state_a30().greenhouses}
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"\t"));f.close();print("ESTATE_A33_RESUME_OK ",proof);get_tree().quit()
