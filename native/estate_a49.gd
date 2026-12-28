extends "res://estate_a46.gd"
var garage:GarageA49Builder
var qa_a49:bool=false
var resume_a49:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA49.new()
func create_grass()->EstateGrass:return EstateGrassA49.new()
func a33_path()->String:return "user://elyfarm-a49-qa-save.json" if qa_a49 or resume_a49 else "user://elyfarm-a49-save.json"
func _ready()->void:
 qa_a49="--a49-garage-qa" in OS.get_cmdline_user_args();resume_a49="--a49-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 garage=(geometry as EstateGeometryA49).garage;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M3/garage-a49/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | PRIVATE GARAGE A49"
 if qa_a49:call_deferred("garage_route")
 elif resume_a49:call_deferred("verify_a49_resume")
func candidate_saved_state()->Dictionary:
 garage=(geometry as EstateGeometryA49).garage;var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 var s:Variant=d.get("garage")
 if not s is Dictionary or not s.get("doors") is Array or s.doors.size()!=garage.doors.size() or not s.get("panels") is Dictionary or s.panels.size()!=garage.panels.size():loaded={};return {}
 for i in range(garage.doors.size()):
  if not garage.doors[i].restore(s.doors[i]):loaded={};return {}
 for id in garage.panels:
  if not s.panels.has(id) or s.panels[id].size()!=garage.panels[id].size():loaded={};return {}
  for name in garage.panels[id]:
   if not garage.panels[id][name].restore(s.panels[id].get(name,{})):loaded={};return {}
 return d
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30()
 if garage:
  var all_doors:Array=[];var all_panels:Dictionary={}
  for door in garage.doors:all_doors.append(door.state())
  for id in garage.panels:
   all_panels[id]={}
   for name in garage.panels[id]:all_panels[id][name]=garage.panels[id][name].state()
  d["garage"]={"doors":all_doors,"panels":all_panels}
 return d
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a49.tscn")
func sync_garage_pause()->void:
 if garage:garage.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible or map_ui.visible else Node.PROCESS_MODE_INHERIT
func toggle_pause()->void:
 super.toggle_pause();sync_garage_pause()
func toggle_map()->void:
 super.toggle_map();sync_garage_pause()
func garage_route()->void:
 var report:Array=[]
 for i in range(garage.doors.size()):
  var door:=garage.doors[i];player.position=door.to_global(Vector3(0,-.10,1.4));player.velocity=Vector3.ZERO;player.set_orientation(0.,-.04);await wait_ticks(10)
  Input.action_press("forward");await wait_ticks(100);Input.action_release("forward");player.velocity=Vector3.ZERO
  assert(door.to_local(player.global_position).z>.22,"closed garage shutter collision")
  await walk_a30(door.to_global(Vector3(0,-.10,1.25)),"garage bay approach "+str(i))
  await actual_bank_interact(door,0.,-.04,290);assert(door.opened and not door.moving)
  await walk_a30(door.to_global(Vector3(0,0,-.55)),"enter garage bay "+str(i))
  assert(door.to_local(player.global_position).z<-.35)
  await shot_a30("bay-%d-open"%(i+1))
 # Close the third shutter using the fixed control from outside, verify
 # physical stop again, reopen to leave all three doors available.
 var shutter:=garage.doors[2];await walk_a30(shutter.to_global(Vector3(0,-.10,1.2)),"exit pickup bay")
 await walk_a30(shutter.to_global(Vector3(shutter.width*.5+.075,-.10,1.1)),"shutter close control")
 await aim_a30(shutter.to_global(Vector3(shutter.width*.5+.075,1.1,.14)));assert(player.focused_interactable==shutter)
 await tap_a30("interact");await wait_ticks(290);assert(not shutter.opened and not shutter.moving)
 await walk_a30(shutter.to_global(Vector3(0,-.10,1.25)),"closed pickup bay approach")
 player.set_orientation(0.,-.04);Input.action_press("forward");await wait_ticks(100);Input.action_release("forward");player.velocity=Vector3.ZERO;assert(shutter.to_local(player.global_position).z>.22)
 await walk_a30(shutter.to_global(Vector3(0,-.10,1.25)),"reopen pickup bay")
 await actual_bank_interact(shutter,0.,-.04,290);assert(shutter.opened and not shutter.moving)
 var results:Array=[]
 # Actual raycast at each vehicle panel: explicit local test setup, not a
 # claim of uninterrupted walking or driving. Keep sedan driver door open.
 for id in ["flagship-luxury-saloon","luxury-suv","desert-performance-pickup"]:
  var panel:VehiclePanelA49=garage.panels[id]["Door_FL"]
  var holder:Node3D=garage.fleet[id]
  assert(await focus_panel_a49(panel,holder),"actual source driver door focus "+id+" got "+str(player.focused_interactable))
  await tap_a30("interact");await wait_ticks(70);assert(panel.opened and not panel.moving and panel.panel.quaternion.angle_to(panel.base)>.2);await shot_a30(id+"-door-open")
  results.append({"id":id,"actual_driver_door":true,"actual_angle":panel.panel.quaternion.angle_to(panel.base)})
  if id!="flagship-luxury-saloon":
   assert(await focus_panel_a49(panel,holder),"actual open door focus "+id)
   await tap_a30("interact");await wait_ticks(70);assert(not panel.opened)
 player.position=garage.to_global(Vector3(-8.75,.14,3.15));player.velocity=Vector3.ZERO;await aim_a30(garage.to_global(Vector3(-8.75,1.2,0.)));await shot_a30("motorcycle-canopy")
 assert(write_a30_save())
 var proof={"rendered":DisplayServer.get_name()!="headless","garage_m":[12,8],"canopy_m":[5.4,6.5],"bay_models":garage.actual_bays,"actual_crossing_m":travel_m,"actual_door_tests":results,"actual_shutter_close_and_reopen":true,"renders":evidence_a30,"limitations":"Parked vehicles and source hinged panels only; private fleet driving and exact Vario replica not claimed."}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"	"));f.close();print("ESTATE_A49_GARAGE_OK ",proof);get_tree().quit()
func verify_a49_resume()->void:
 assert(loaded.has("garage") and garage.panels["flagship-luxury-saloon"].Door_FL.opened)
 for door in garage.doors:assert(door.opened)
 await shot_a30("garage-resume")
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":DisplayServer.get_name()!="headless","all_garage_doors_restored":true,"sedan_panel_restored":true},"	"));f.close();print("ESTATE_A49_RESUME_OK");get_tree().quit()

func focus_panel_a49(panel:VehiclePanelA49,holder:Node3D)->bool:
 var target:=panel.focus_world();var side:=holder.global_transform.basis.x.normalized();var fwd:=holder.global_transform.basis.z.normalized()
 for a in [[.80,0.],[.64,0.],[.52,.55],[.52,-.55],[.38,.80],[.38,-.80],[0.,.95],[0.,-.95],[-.4,.9]]:
  var pos:Vector3=target+side*float(a[0])+fwd*float(a[1]);pos.y=.18
  var cap:=CapsuleShape3D.new();cap.radius=.29;cap.height=1.79;var q:=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.94);q.collision_mask=1;q.exclude=[player.get_rid()]
  if not get_world_3d().direct_space_state.intersect_shape(q,3).is_empty():continue
  player.global_position=pos;player.velocity=Vector3.ZERO;await aim_a30(target);await wait_ticks(8)
  if player.focused_interactable==panel:return true
 return false
