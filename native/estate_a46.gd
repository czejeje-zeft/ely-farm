extends "res://estate_a42.gd"
var pens:Dictionary={}
var qa_a46:bool=false
var resume_a46:bool=false
func create_geometry()->EstateGeometry:return EstateGeometryA46.new()
func create_grass()->EstateGrass:return EstateGrassA45.new()
func a33_path()->String:return "user://elyfarm-a46-qa-save.json" if qa_a46 or resume_a46 else "user://elyfarm-a46-save.json"
func _ready()->void:
 qa_a46="--a46-pen-qa" in OS.get_cmdline_user_args();resume_a46="--a46-resume-qa" in OS.get_cmdline_user_args()
 await super._ready()
 pens=(geometry as EstateGeometryA46).pens;save_path=a33_path()
 out_a30=ProjectSettings.globalize_path("res://../qa/quality/M3/pens-a46/"+("headless" if DisplayServer.get_name()=="headless" else "wide"));DirAccess.make_dir_recursive_absolute(out_a30)
 for l in overlay_root.find_children("*","Label",true,false):
  if l.text.begins_with("ELY FARM"):l.text="ELY FARM | LIVESTOCK PENS A46"
 if qa_a46:call_deferred("pen_route")
 elif resume_a46:call_deferred("verify_a46_resume")
func candidate_saved_state()->Dictionary:
 pens=(geometry as EstateGeometryA46).pens
 var d:Dictionary=super.candidate_saved_state()
 if d.is_empty():return d
 var p:Variant=d.get("pens")
 if not p is Dictionary or p.size()!=pens.size():loaded={};return {}
 for id in pens:
  if not p.has(id) or not pens[id].fence_gate.restore(p[id]):loaded={};return {}
 return d
func state_a30()->Dictionary:
 var d:Dictionary=super.state_a30();var s:Dictionary={}
 for kind in pens:s[kind]=pens[kind].fence_gate.state()
 d["pens"]=s;return d
func save_and_menu()->void:
 if write_a30_save():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;get_tree().change_scene_to_file("res://menu_a46.tscn")
func sync_pen_pause()->void:
 for p in pens.values():p.process_mode=Node.PROCESS_MODE_DISABLED if pause_ui.visible or map_ui.visible else Node.PROCESS_MODE_INHERIT
func toggle_pause()->void:
 super.toggle_pause();sync_pen_pause()
func toggle_map()->void:
 super.toggle_map();sync_pen_pause()
func pen_route()->void:
 var results:Array=[]
 for kind in pens:
  var p:PenA46Builder=pens[kind];var gate:=p.fence_gate;var yaw:float=PI*.5 if kind=="sapi" else -PI*.5
  # Explicit local start per distinct pen. Physical input validates each
  # separate fence/gate without pretending this is a continuous walk.
  player.position=gate.to_global(Vector3(-1.5,.04,0));player.velocity=Vector3.ZERO;player.set_orientation(yaw,-.04)
  Input.action_press("forward");await wait_ticks(100);Input.action_release("forward");player.velocity=Vector3.ZERO
  var blocked_x:float=gate.to_local(player.global_position).x;assert(blocked_x<-.19 and blocked_x>-.55,"closed gate "+kind+" blocked x "+str(blocked_x))
  await walk_a30(gate.to_global(Vector3(-1.25,.04,0)),"gate approach "+kind)
  await actual_bank_interact(gate,yaw,-.27,90);assert(gate.opened and not gate.moving)
  await walk_a30(gate.to_global(Vector3(1.15,.04,0)),"enter "+kind);assert(gate.to_local(player.global_position).x>.95)
  var a:Array=geometry.plan.zones[kind];var c:=Vector2(float(a[0])+float(a[2])*.4,float(a[1])+float(a[3])*.24)
  await aim_a30(geometry.v(c.x,c.y,1.3));await shot_a30("pen-"+kind)
  await walk_a30(gate.to_global(Vector3(-1.25,.04,0)),"exit "+kind)
  if kind!="sapi":
   await walk_a30(gate.to_global(Vector3(-1.25,.04,PenGateA46.WIDTH*.5)),"latch "+kind)
   await actual_bank_interact(gate,yaw,-.27,90);assert(not gate.opened)
  results.append({"kind":kind,"physical_gate_collision":blocked_x,"actual_crossing":true,"open_after_test":gate.opened,"shelters":p.physical_shelters,"furniture":p.furnishing_count,"colliders":p.colliders})
 # Separate physical shelter-entry tests (each starts at its own apron).
 var inspected:Array=[]
 for kind in ["sapi","domba","ayam","kalkun","itik","angsa"]:
  var spec:Array=[]
  for a in EstateGeometryA46.SHELTERS:
   if a[0]==kind:spec=a;break
  var x:float=float(spec[1])+float(spec[3])*.5;var z:float=float(spec[2])+float(spec[4])
  player.position=geometry.v(x,z+.80,.08);player.velocity=Vector3.ZERO;await walk_a30(geometry.v(x,z-.95,.15),"physical shelter entry "+kind)
  assert(player.position.y>.08,"raised shelter floor "+kind)
  await aim_a30(geometry.v(x,float(spec[2])+1.,1.0));await shot_a30("interior-"+kind)
  inspected.append({"kind":kind,"physical_floor_y":player.position.y})
 assert(write_a30_save());var proof={"rendered":DisplayServer.get_name()!="headless","actual_route_m":travel_m,"pens":results,"shelter_entries":inspected,"source_replacements":(geometry as EstateGeometryA46).pen_replacements,"renders":evidence_a30,"physical_android":false}
 var f:=FileAccess.open(out_a30.path_join("route.json"),FileAccess.WRITE);f.store_string(JSON.stringify(proof,"	"));f.close();print("ESTATE_A46_PENS_OK ",proof);get_tree().quit()
func verify_a46_resume()->void:
 assert(loaded.has("pens") and pens.sapi.fence_gate.opened)
 for kind in pens:
  if kind!="sapi":assert(not pens[kind].fence_gate.opened)
 await shot_a30("08-resume")
 var f:=FileAccess.open(out_a30.path_join("resume.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"rendered":DisplayServer.get_name()!="headless","gates_restored":true},"	"));f.close();print("ESTATE_A46_RESUME_OK");get_tree().quit()
