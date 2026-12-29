extends "res://mobile_touch_router_a84.gd"
## Additional gameplay controls and existing vehicle context.
var world:Node
func set_world(node:Node)->void:world=node
func playable()->bool:
 if not is_instance_valid(actor) or not actor.application_input_available():return false
 if not is_instance_valid(world):return actor.input_available()
 return GameplayInputGateS9.world_available(world,actor)
func register_button(b:Button)->void:
 if not buttons.has(b):buttons.append(b)
 if router_enabled and not originals.has(b.get_instance_id()):
  originals[b.get_instance_id()]={"mouse_filter":b.mouse_filter,"modulate":b.modulate}
  b.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(_dt:float)->void:
 # A gameplay pause before finger release cancels any action; its release remains claimed.
 if is_instance_valid(actor):
  var allowed:=playable()
  for id in claims.keys():
   var c:Dictionary=claims[id]
   if c.valid and (not allowed or int(c.get("epoch",-1))!=actor.input_epoch):set_visual(c.button,false);c.valid=false;claims[id]=c
