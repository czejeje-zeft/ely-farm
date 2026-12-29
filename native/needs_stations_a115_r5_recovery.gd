extends "res://needs_stations_a112_r5_scoot.gd"
## After a real paired sweep refusal, recover through the existing modal.
## Never synchronously request another stand from a rejection signal: an
## obstructed return emits that signal synchronously and would recurse.
var actual_recovery_refusals:int=0
var seat_recovery_pending:bool=false
func on_scoot_rejected(reason:String)->void:
 last_seat_error=reason;actual_recovery_refusals+=1;seat_recovery_pending=true
 # A zero-offset intake refusal can exit via ordinary stand. No reverse
 # request is possible here, so no recursive signal.
 if absf(motion.scoot_offset)<=.02:
  if motion.request_stand():return
 # Partial intake or blocked return: allow deliberate retry after clearance.
 # Do not move/teleport actor, ignore colliders, or change goods or time.
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;layer.show();panel.show();title.text="Dining chair (movement blocked)";refresh_actions();feedback.text="Chair path obstructed. Clear it, then retry Stand up.";layout_ui();close_button.text="Retry stand up"
func refresh_actions()->void:
 super.refresh_actions()
 if seat_recovery_pending and is_instance_valid(motion) and motion.seated():
  close_button.text="Retry stand up"
  if is_instance_valid(start_button) and not actual_reach("main_table"):start_button.disabled=true
func on_standing_clear()->void:
 seat_recovery_pending=false;super.on_standing_clear()
func open_seated_panel()->void:
 seat_recovery_pending=false;super.open_seated_panel()
