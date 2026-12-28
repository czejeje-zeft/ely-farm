extends RefCounted
class_name EstateBindingsA89
## Candidate-only, physical keyboard layout and context-aware virtual action names.
## Preserves non-key InputMap events; never changes the project's global config.
const DEFAULTS:Dictionary={
 "forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,
 "run":KEY_SHIFT,"jump":KEY_SPACE,"interact":KEY_E,
 "equip_toggle":KEY_Q,"equip_next":KEY_R,"drop_equipped":KEY_G,
 "vehicle_view":KEY_V,"estate_map_a89":KEY_M,"vehicle_engine":KEY_F
}
const LABELS:Dictionary={
 "forward":"Forward / throttle","back":"Backward / brake","left":"Left / steer","right":"Right / steer",
 "run":"Hold to run (walk otherwise)","jump":"Jump","interact":"Interact / enter or exit vehicle",
 "equip_toggle":"Equip / unequip","equip_next":"Next held tool","drop_equipped":"Drop held tool",
 "vehicle_view":"Switch camera (walk / vehicle)","estate_map_a89":"Open / close map","vehicle_engine":"Vehicle engine on / off"
}
const FIXED:Dictionary={KEY_ESCAPE:"Pause / close panel",KEY_TAB:"Inventory",KEY_F1:"Controls / keybindings",KEY_F2:"Release mouse"}
var keys:Dictionary=DEFAULTS.duplicate()
var settings_path:String=""
var last_error:String=""
func accepted(action:String,key:int)->bool:
 if key in FIXED:return false
 if key==KEY_SHIFT:return action=="run"
 if key==KEY_SPACE:return action=="jump"
 return (key>=KEY_A and key<=KEY_Z) or (key>=KEY_0 and key<=KEY_9)
func validate_map(candidate:Dictionary)->bool:
 if candidate.size()!=DEFAULTS.size():return false
 var used:Dictionary={}
 for action in DEFAULTS:
  if not candidate.has(action) or not candidate[action] is int:return false
  var k:int=candidate[action]
  if not accepted(action,k) or used.has(k):return false
  used[k]=action
 return true
func configure(path:String)->void:
 settings_path=path;keys=DEFAULTS.duplicate();last_error=""
 var data:=GameState.read_json(path)
 if not data.is_empty():
  var saved:Variant=data.get("keyboard")
  if saved is Dictionary:
   var parsed:Dictionary={}
   for name in saved:
    if saved[name] is float or saved[name] is int:
     if float(saved[name])==float(int(saved[name])):parsed[name]=int(saved[name])
   if data.get("version")==1 and validate_map(parsed):keys=parsed
   else:last_error="Invalid saved bindings; defaults used until reset or saved."
  else:last_error="Invalid saved bindings; defaults used."
 apply()
func apply()->void:
 for action in keys:
  if not InputMap.has_action(action):InputMap.add_action(action)
  Input.action_release(action)
  for event in InputMap.action_get_events(action):
   if event is InputEventKey:InputMap.action_erase_event(action,event)
  var k:=InputEventKey.new();k.physical_keycode=int(keys[action]);InputMap.action_add_event(action,k)
func save()->void:
 if not settings_path.is_empty():GameState.write_json(settings_path,{"version":1,"keyboard":keys})
func reset()->void:
 keys=DEFAULTS.duplicate();last_error="";apply();save()
func key_for(action:String)->int:return int(keys.get(action,KEY_NONE))
func text_for(action:String)->String:
 var k:=key_for(action)
 return OS.get_keycode_string(k) if k!=KEY_NONE else "Unbound"
func action_for(k:int)->String:
 for action in keys:
  if keys[action]==k:return action
 return ""
func rebind(action:String,new_key:int)->bool:
 last_error=""
 if not keys.has(action):last_error="Unknown action.";return false
 if not accepted(action,new_key):last_error="Use letters or digits. Esc/Tab/F1/F2 are reserved; Shift and Space reserved for run/jump.";return false
 var previous:=action_for(new_key)
 if not previous.is_empty() and previous!=action:last_error=OS.get_keycode_string(new_key)+" is already assigned to "+str(LABELS[previous])+".";return false
 keys[action]=new_key;apply();save();return true
