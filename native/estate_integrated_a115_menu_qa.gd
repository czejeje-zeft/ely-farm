extends Node
## Real production-candidate menu, button events, save, and Continue.
## Headless structural/continuity QA only, never a native visual proof.
func _ready()->void:
 var runner:=Runner.new();runner.name="A115MenuQARunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 const MENU:="res://menu_integrated_a115_combined_candidate.tscn"
 const WORLD:="res://estate_integrated_a115_combined_candidate.tscn"
 const SAVE:="user://elyfarm-a115-combined-qa-save.json"
 const Gate=preload("res://estate_resource_gate_a113.gd")
 var receipts:Dictionary={}
 func _ready()->void:call_deferred("run")
 func frames(n:int=4)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int=4)->void:
  for i in range(n):await get_tree().physics_frame
 func wait_scene(path:String)->Node:
  for i in range(12000):
   var s:=get_tree().current_scene
   if is_instance_valid(s) and s.scene_file_path==path:
    if path==MENU:await frames(8);return s
    if is_instance_valid(s.get("preservation_bindings")) and not s.get("garden_proof113r2").is_empty():await frames(4);return s
   await get_tree().process_frame
  assert(false,"scene did not load "+path);return null
 func click(b:Button)->void:
  assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled)
  var p:=b.get_global_rect().get_center();var vp:=get_viewport();var m:=InputEventMouseMotion.new();m.position=p;m.global_position=p;vp.push_input(m,true)
  var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.global_position=p;vp.push_input(e,true);await frames(2)
  e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=p;e.global_position=p;vp.push_input(e,true);await frames(4)
 func key(k:int)->void:
  var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;Input.parse_input_event(e);await ticks(4)
  e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;Input.parse_input_event(e);await ticks(4);await frames(2)
 func find_button(n:Node,t:String)->Button:
  for b in n.find_children("*","Button",true,false):
   if b.text==t and b.is_visible_in_tree():return b
  return null
 func world_check(w:Node)->Dictionary:
  assert(w.simulation_fault.is_empty() and w.needs_ready)
  var gate:Dictionary=Gate.validate(w)
  var g:Dictionary=w.get("garden_proof113r2");var h:Dictionary=w.geometry.get("apiary_proof114")
  assert(w.garden113r2==null and g.headless_visual_skip and not g.applied and not g.native_proof and g.native_selected_count==0)
  assert(w.geometry.apiary114==null and h.headless_visual_skip and not h.applied and h.actual_source_replaced==0)
  assert(w.home.house.furniture_count==51 and w.home.house.get("r6_spine_count")==206 and w.home.house.get("r6_soft_goods").size()==9 and w.home.house.get("r6_source_contacts").size()==3)
  assert(w.kitchen_ui.model==w.shared_runtime.kitchen and w.shared_runtime.livestock.clock==w.simulation_climate.clock and w.climate_director.climate==w.simulation_climate and w.lights_a55.clock==w.simulation_climate)
  var r:Dictionary=w.shared_runtime.state()
  assert(r.version==4 and r.shared_game_ms==w.simulation_climate.clock.game_ms and not r.livestock_arrived and r.arrival_event.is_empty())
  var seed:int=w.shared_runtime.director.goods.stock("seedbank","maize_grain_seed");assert(seed==200)
  assert(w.a33_path()==SAVE)
  return {"resource_gate":gate,"apiary_headless_skip":h,"garden_headless_skip":g,"r61_furniture":51,"r61_spines":206,"r61_soft_goods":9,"r61_contact_count":3,"runtime_schema":r.version,"clock_ms":r.shared_game_ms,"opening_maize_seed":seed,"shared_kitchen_and_clock":true,"a55_facade_retained":true}
 func mismatch(a:Variant,b:Variant,path:String)->String:
  var ta:int=typeof(a);var tb:int=typeof(b)
  if ta in [TYPE_INT,TYPE_FLOAT] and tb in [TYPE_INT,TYPE_FLOAT]:
   return "" if float(a)==float(b) else path+": numeric values "+str(a)+" != "+str(b)
  if ta!=tb:return path+": type differs "+str(ta)+" != "+str(tb)
  if ta==TYPE_DICTIONARY:
   if a.size()!=b.size():return path+": dictionary size differs "+str(a.size())+" != "+str(b.size())
   for k in a:
    if not b.has(k):return path+"/"+str(k)+": absent"
    var why:=mismatch(a[k],b[k],path+"/"+str(k));if not why.is_empty():return why
   return ""
  if ta==TYPE_ARRAY:
   if a.size()!=b.size():return path+": list size differs"
   for i in range(a.size()):
    var why:=mismatch(a[i],b[i],path+"/"+str(i));if not why.is_empty():return why
   return ""
  return "" if a==b else path+": values "+str(a)+" != "+str(b)
 func run()->void:
  assert(DisplayServer.get_name()=="headless" and "--a115-combined-qa" in OS.get_cmdline_user_args())
  if "--a115-resume-only" in OS.get_cmdline_user_args():await resume_only();return
  GameState.resume_requested=false;GameState.write_json(SAVE,{});GameState.write_json("user://elyfarm-a115-combined-qa-settings.json",{});GameState.write_json("user://elyfarm-a115-combined-qa-controls.json",{})
  get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU);assert(menu.continue_game.disabled)
  await click(menu.new_game);var world:=await wait_scene(WORLD);assert(not GameState.resume_requested)
  receipts["new"]=world_check(world);print("A115_REAL_NEW_VERIFIED")
  var pos:Vector3=world.player.global_position
  await key(KEY_ESCAPE);assert(world.pause_ui.visible);var save:=find_button(world.pause_ui,"Save & Main Menu");assert(save);await click(save)
  menu=await wait_scene(MENU);assert(not menu.continue_game.disabled)
  var saved:Dictionary=GameState.read_json(SAVE);assert(saved.version==2 and saved.farm_runtime_s4.version==4 and saved.has("crop_work_s4") and saved.has("player_needs_shared"))
  assert(not saved.has("garden113r2") and not saved.has("apiary114"));var saved_ms:int=saved.farm_runtime_s4.shared_game_ms
  print("A115_REAL_SAVE_MENU_VERIFIED clock=",saved_ms)
  await click(menu.continue_game);world=await wait_scene(WORLD);assert(GameState.resume_requested)
  receipts["continue"]=world_check(world)
  assert(world.player.global_position.distance_to(pos)<.25)
  var restored:Dictionary=world.shared_runtime.state()
  assert(restored.shared_game_ms>=saved_ms and restored.shared_game_ms-saved_ms<60000)
  var why:=mismatch(restored.director.goods,saved.farm_runtime_s4.director.goods,"goods");assert(why.is_empty(),why)
  receipts["actual_new_button"]=true;receipts["actual_save_main_menu_button"]=true;receipts["actual_continue_button"]=true;receipts["saved_schema"]=saved.version;receipts["saved_runtime_schema"]=saved.farm_runtime_s4.version;receipts["saved_ms"]=saved_ms;receipts["restored_ms"]=restored.shared_game_ms;receipts["position_error_m"]=world.player.global_position.distance_to(pos);receipts["canonical_goods_state_equal"]=true;receipts["native_visual_claimed"]=false
  var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a115-combined/headless-menu");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify(receipts,"\t"));f.close()
  print("A115_ACTUAL_MENU_NEW_CONTINUE_PASS");get_tree().quit(0)
 func resume_only()->void:
  var saved:Dictionary=GameState.read_json(SAVE);assert(saved.version==2 and saved.farm_runtime_s4.version==4)
  var pos:=Vector3(saved.position[0],saved.position[1],saved.position[2]);var saved_ms:int=saved.farm_runtime_s4.shared_game_ms
  GameState.resume_requested=false;get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU);assert(not menu.continue_game.disabled)
  await click(menu.continue_game);var world:=await wait_scene(WORLD);assert(GameState.resume_requested)
  receipts["continue"]=world_check(world)
  assert(world.player.global_position.distance_to(pos)<.25)
  var restored:Dictionary=world.shared_runtime.state()
  assert(restored.shared_game_ms>=saved_ms and restored.shared_game_ms-saved_ms<60000)
  var why:=mismatch(restored.director.goods,saved.farm_runtime_s4.director.goods,"goods")
  assert(why.is_empty(),why)
  receipts["actual_continue_button"]=true;receipts["saved_schema"]=saved.version;receipts["saved_runtime_schema"]=saved.farm_runtime_s4.version;receipts["saved_ms"]=saved_ms;receipts["restored_ms"]=restored.shared_game_ms;receipts["position_error_m"]=world.player.global_position.distance_to(pos);receipts["canonical_goods_values_equal_ignoring_only_json_numeric_type"]=true;receipts["native_visual_claimed"]=false
  var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/a115-combined/headless-menu");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("resume-proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify(receipts,"\t"));f.close()
  print("A115_ACTUAL_MENU_CONTINUE_PASS");get_tree().quit(0)