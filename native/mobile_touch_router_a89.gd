extends "res://mobile_touch_router_a84.gd"
## Additional gameplay controls and existing vehicle context.
var world:Node
func set_world(node:Node)->void:world=node
func playable()->bool:
 if not is_instance_valid(actor):return false
 if actor.control_enabled:return true
 if not is_instance_valid(world) or world.pause_ui.visible or world.map_ui.visible:return false
 # Vehicle mount intentionally disables the on-foot player; top gameplay UI
 # must still be available. Hidden foot tool controls are rejected by target_at().
 return world.tractor.has_driver() or world.active_car()!=null or world.active_bike()!=null
func register_button(b:Button)->void:
 if not buttons.has(b):buttons.append(b)
 if router_enabled and not originals.has(b.get_instance_id()):
  originals[b.get_instance_id()]={"mouse_filter":b.mouse_filter,"modulate":b.modulate}
  b.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(_dt:float)->void:
 # A gameplay pause before finger release cancels any action; its release remains claimed.
 if is_instance_valid(actor) and not playable():
  for id in claims.keys():
   var c:Dictionary=claims[id]
   if c.valid:set_visual(c.button,false);c.valid=false;claims[id]=c
