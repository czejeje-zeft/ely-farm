extends Node
class_name MobileTouchRouterA84
## Optional multi-touch routing for existing non-toggle gameplay buttons.
## Mouse emulation is disabled for these controls only, never globally.
## All touch IDs which start outside a button remain with EstatePlayer.
var actor:EstatePlayer
var buttons:Array[Button]=[]
var claims:Dictionary={}
var originals:Dictionary={}
var router_enabled:bool=false
var handled_presses:int=0
var handled_releases:int=0
var emitted_actions:int=0
var cancelled_actions:int=0
func configure(p:EstatePlayer,controls:Array[Button],force_qa:bool=false)->void:
 actor=p;buttons=controls
 router_enabled=OS.has_feature("android") or force_qa
 if not router_enabled:return
 for b in buttons:
  originals[b.get_instance_id()]={"mouse_filter":b.mouse_filter,"modulate":b.modulate}
  b.mouse_filter=Control.MOUSE_FILTER_IGNORE
func playable()->bool:
 return is_instance_valid(actor) and actor.input_available()
func target_at(position:Vector2)->Button:
 if not playable():return null
 for b in buttons:
  if is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(position):
   return b
 return null
func touch_claimed(b:Button)->bool:
 for claim in claims.values():
  if claim.button==b and claim.valid:return true
 return false
func set_visual(b:Button,pressed:bool)->void:
 if not is_instance_valid(b):return
 var original:Color=originals.get(b.get_instance_id(),{}).get("modulate",Color.WHITE)
 b.modulate=original.darkened(.17) if pressed else original
func clear_claims()->void:
 for c in claims.values():set_visual(c.button,false)
 claims.clear()
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:clear_claims()
func _input(event:InputEvent)->void:
 if not router_enabled:return
 if event is InputEventScreenTouch:
  if event.pressed:
   var b:=target_at(event.position)
   if not b:return
   # A duplicated finger over an already-held action is claimed but cannot repeat it.
   var valid:bool=not touch_claimed(b)
   claims[event.index]={"button":b,"valid":valid,"epoch":actor.input_epoch}
   if valid:set_visual(b,true)
   handled_presses+=1
   get_viewport().set_input_as_handled()
  elif claims.has(event.index):
   var c:Dictionary=claims[event.index];claims.erase(event.index)
   var b:Button=c.button
   if c.valid:set_visual(b,false)
   # Cancel outside target, on focus/control loss, disabled UI or OS cancellation.
   if c.valid and int(c.get("epoch",-1))==actor.input_epoch and not event.canceled and playable() and is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(event.position):
    emitted_actions+=1;b.pressed.emit()
   else:cancelled_actions+=1
   handled_releases+=1;get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag and claims.has(event.index):
  get_viewport().set_input_as_handled()
func metrics()->Dictionary:
 return {"presses_claimed":handled_presses,"releases_claimed":handled_releases,"emitted_actions":emitted_actions,"cancelled":cancelled_actions,"active_claims":claims.size(),"physical_android":OS.has_feature("android")}
func _exit_tree()->void:
 clear_claims()
 for b in buttons:
  if is_instance_valid(b) and originals.has(b.get_instance_id()):b.mouse_filter=originals[b.get_instance_id()].mouse_filter
