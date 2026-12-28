extends Node
func _ready()->void:
 var runner:=Runner.new();runner.name="A98ClockQARunner";get_tree().root.add_child.call_deferred(runner)
class Runner extends Node:
 const MENU="res://menu_simulation_a98.tscn"
 const WORLD="res://estate_simulation_a98.tscn"
 func _ready()->void:call_deferred("run")
 func frames(n:int)->void:
  for i in range(n):await get_tree().process_frame
 func ticks(n:int)->void:
  for i in range(n):await get_tree().physics_frame
 func wait_scene(path:String,world_ready:bool=false)->Node:
  for i in range(12000):
   var current:=get_tree().current_scene
   if is_instance_valid(current) and current.scene_file_path==path:
    if not world_ready or (is_instance_valid(current.get("calendar_hud")) and is_instance_valid(current.calendar_hud.clock_button)):await frames(8);return current
   await get_tree().process_frame
  assert(false,"A98 scene not ready");return null
 func click(b:Button)->void:
  assert(b and b.is_visible_in_tree() and not b.disabled)
  var p:=b.get_global_rect().get_center();var vp:=get_viewport();var e:=InputEventMouseMotion.new();e.position=p;e.global_position=p;vp.push_input(e,true)
  var b1:=InputEventMouseButton.new();b1.button_index=MOUSE_BUTTON_LEFT;b1.pressed=true;b1.position=p;b1.global_position=p;vp.push_input(b1,true);await frames(2)
  b1=InputEventMouseButton.new();b1.button_index=MOUSE_BUTTON_LEFT;b1.pressed=false;b1.position=p;b1.global_position=p;vp.push_input(b1,true);await frames(4)
 func key(k:int)->void:
  var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;Input.parse_input_event(e);await ticks(4)
  e=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=false;Input.parse_input_event(e);await ticks(4);await frames(2)
 func find_button(node:Node,label:String)->Button:
  for b in node.find_children("*","Button",true,false):
   if b.text==label and b.is_visible_in_tree():return b
  return null
 func screenshot(tag:String)->void:
  if DisplayServer.get_name()=="headless":return
  for i in range(6):await RenderingServer.frame_post_draw
  var out:=ProjectSettings.globalize_path("res://../qa/quality/M6/play-a98-calendar/compatibility");DirAccess.make_dir_recursive_absolute(out)
  var im:=get_viewport().get_texture().get_image();assert(im.save_png(out.path_join(tag+".png"))==OK)
 func run()->void:
  assert("--a98-clock-qa" in OS.get_cmdline_user_args())
  GameState.resume_requested=false;GameState.write_json("user://elyfarm-a98-simulation-qa-save.json",{});GameState.write_json("user://elyfarm-a98-simulation-qa-controls.json",{});GameState.write_json("user://elyfarm-a98-simulation-qa-settings.json",{})
  get_tree().change_scene_to_file(MENU);var menu:=await wait_scene(MENU);await click(menu.new_game)
  var world:=await wait_scene(WORLD,true);var c=world.simulation_climate
  var before:int=c.clock.game_ms;await frames(60);var delta:int=c.clock.game_ms-before
  assert(absi(delta-10000)<340,"60 fixed FPS frames should advance 10 game seconds")
  var weather:Dictionary=c.sample();assert(weather.has("temperature_c") and weather.has("wind_speed_mps") and weather.calendar.year==2027)
  await screenshot("01-real-clock-hud")
  await key(KEY_F3);assert(world.calendar_hud.modal.visible and not world.player.control_enabled)
  await screenshot("02-actual-calendar-history")
  var cal_before:int=c.clock.game_ms;await frames(30);assert(c.clock.game_ms>cal_before)
  await key(KEY_ESCAPE);assert(not world.calendar_hud.modal.visible and world.player.control_enabled)
  await key(KEY_M);assert(world.map_ui.visible);await key(KEY_M);assert(not world.map_ui.visible and world.player.control_enabled)
  await key(KEY_ESCAPE);assert(world.pause_ui.visible)
  var frozen:int=c.clock.game_ms;await frames(60);assert(c.clock.game_ms==frozen,"explicit pause freezes S0")
  var save:=find_button(world.pause_ui,"Save & Main Menu");assert(save);await click(save)
  menu=await wait_scene(MENU);assert(not menu.continue_game.disabled)
  var state:Dictionary=GameState.read_json("user://elyfarm-a98-simulation-qa-save.json");var clock_save:Dictionary=state.climate.clock_s0;assert(int(clock_save.elapsed_game_ms)==frozen)
  await click(menu.continue_game);world=await wait_scene(WORLD,true);c=world.simulation_climate
  assert(c.clock.game_ms>=frozen and c.clock.game_ms-frozen<10000 and c.clock.calendar().year==2027)
  assert(c.sample().source_year==weather.source_year)
  await screenshot("03-continued-clock-hud")
  print("A98_ACTUAL_CLOCK_CALENDAR_WORLD_PASS ",{"fixed_fps_60_frame_game_ms":delta,"paused_zero":true,"calendar_and_map_actual":true,"save_reload_preserved":true,"source_year":weather.source_year,"source":weather.source})
  get_tree().quit()
