extends Node
const Bindings=preload("res://estate_bindings_a89.gd")
const PATH="user://elyfarm-a89-process-restart-bindings.json"
func key_event(k:int,down:bool)->void:
 var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=down;Input.parse_input_event(e)
func _ready()->void:
 var args:=OS.get_cmdline_user_args()
 var profile:=Bindings.new()
 if "--write" in args:
  GameState.write_json(PATH,{})
  profile.configure(PATH)
  assert(profile.keys==profile.DEFAULTS)
  assert(not profile.rebind("equip_toggle",KEY_E) and not profile.rebind("forward",KEY_ESCAPE))
  assert(profile.rebind("equip_toggle",KEY_X))
  assert(GameState.read_json(PATH).keyboard.equip_toggle==KEY_X)
  print("A89_PERSIST_BOOT_WRITE_PASS")
 elif "--read-reset" in args:
  profile.configure(PATH)
  assert(profile.key_for("equip_toggle")==KEY_X and profile.key_for("interact")==KEY_E)
  key_event(KEY_X,true);await get_tree().process_frame;assert(Input.is_action_pressed("equip_toggle"))
  key_event(KEY_X,false);await get_tree().process_frame
  key_event(KEY_Q,true);await get_tree().process_frame;assert(not Input.is_action_pressed("equip_toggle"));key_event(KEY_Q,false)
  profile.reset();assert(GameState.read_json(PATH).keyboard.equip_toggle==KEY_Q)
  print("A89_PERSIST_BOOT_READ_RESET_PASS")
 elif "--defaults" in args:
  profile.configure(PATH);assert(profile.keys==profile.DEFAULTS)
  key_event(KEY_Q,true);await get_tree().process_frame;assert(Input.is_action_pressed("equip_toggle"));key_event(KEY_Q,false)
  # Reject a corrupted duplicate map instead of partial remapping.
  var bad:Dictionary=profile.keys.duplicate();bad.equip_toggle=KEY_E;GameState.write_json(PATH,{"version":1,"keyboard":bad})
  var fresh:=Bindings.new();fresh.configure(PATH);assert(fresh.keys==fresh.DEFAULTS and not fresh.last_error.is_empty())
  fresh.reset()
  print("A89_PERSIST_BOOT_DEFAULTS_PASS")
 else:assert(false)
 get_tree().quit()
