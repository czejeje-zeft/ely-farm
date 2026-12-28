extends Node
## Actual menu New/Save&Main menu/Continue + live map projection in headless.
## Native aerial pixels are verified separately; this scene never claims them.
func _ready()->void:
 var runner:=Runner.new();runner.name="A97MenuQARunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 var receipts:Dictionary={}
 const MENU:="res://menu_live_aerial_map_a97.tscn"
 const WORLD:="res://estate_live_aerial_map_a97_runtime.tscn"
 func _ready()->void:call_deferred("run")
 func frames(n:int=4)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int=4)->void:
  for i in range(n):await get_tree().physics_frame
 func wait_scene(path:String,needs_map:bool=false)->Node:
  for i in range(12000):
   var s:=get_tree().current_scene
   if is_instance_valid(s) and s.scene_file_path==path:
    if not needs_map or (is_instance_valid(s.get("live_map97")) and is_instance_valid(s.live_map97.canvas)):await frames(8);return s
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
 func marker(world:Node)->Dictionary:
  var lm:Node=world.live_map97;var proof:Dictionary=lm.metrics();var p:Vector3=world.player.global_position
  assert(world.map_ui.visible and not world.player.control_enabled and not lm.actual_render and proof.real_shared_world)
  assert(lm.status.projection_error_px<.08 and lm.status.world.distance_to(p)<.001)
  assert(lm.requests==0,"headless must not claim rendering")
  return {"actual_plan":[p.x+200.,p.z+125.],"projected_pixel":proof.pixel_numeric,"projection_error_px":lm.status.projection_error_px,"heading":proof.heading_numeric,"main_camera_unchanged":proof.main_camera_still_same}
 func run()->void:
  assert(DisplayServer.get_name()=="headless" and "--a97-map-menu-qa" in OS.get_cmdline_user_args())
  GameState.resume_requested=false;GameState.write_json("user://elyfarm-a97-map-qa-save.json",{});GameState.write_json("user://elyfarm-a97-map-qa-settings.json",{});GameState.write_json("user://elyfarm-a97-map-qa-controls.json",{})
  get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU);assert(menu.continue_game.disabled)
  await click(menu.new_game);var world:=await wait_scene(WORLD,true);assert(not world.map_ui.visible and world.player.control_enabled and world.immersive_r2 and world.shortcuts89)
  await key(KEY_M);receipts["new_game_map"]=marker(world);await key(KEY_ESCAPE);assert(not world.map_ui.visible and world.player.control_enabled and world.live_map97.sub.render_target_update_mode==SubViewport.UPDATE_DISABLED)
  # Real input movement in source yard, route path already validated in native.
  var start:Vector3=world.player.global_position;var target:Vector3=world.home_target(3.9,15.);await world.walk_a30(target,"A97 actual menu smoke yard");var p:Vector3=world.player.global_position;assert(p.distance_to(start)>.5)
  await key(KEY_M);receipts["walked_map"]=marker(world);await click(world.live_map97.buttons.close);assert(not world.map_ui.visible and world.player.control_enabled)
  await key(KEY_ESCAPE);assert(world.pause_ui.visible);var save:=find_button(world.pause_ui,"Save & Main Menu");assert(save);await click(save)
  menu=await wait_scene(MENU);assert(not menu.continue_game.disabled);var saved:Dictionary=GameState.read_json("user://elyfarm-a97-map-qa-save.json");assert(saved.get("version",0)==2)
  await click(menu.continue_game);world=await wait_scene(WORLD,true);assert(world.player.global_position.distance_to(p)<.25)
  await key(KEY_M);receipts["continued_map"]=marker(world);await key(KEY_M);assert(not world.map_ui.visible and world.player.control_enabled)
  receipts["new_game_actual_button"]=true;receipts["save_main_menu_actual_button"]=true;receipts["continue_actual_button"]=true;receipts["map_shortcuts_preserved"]=true;receipts["native_aerial_pixels_claimed"]=false;receipts["qa_save_only"]=true
  var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/live-map-a97/cloud-menu");DirAccess.make_dir_recursive_absolute(out);var f:=FileAccess.open(out.path_join("menu-headless.json"),FileAccess.WRITE);f.store_string(JSON.stringify(receipts,"\t"));f.close()
  print("A97_ACTUAL_MENU_MAP_HEADLESS_PASS ",JSON.stringify(receipts));get_tree().quit(0)
