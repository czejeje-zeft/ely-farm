extends "res://estate_player_a87.gd"
# A87 R2: keep original candidate evidence, move source animation, actual
# can grip and stance IK to EXACTLY one physics tick. Render rate cannot
# change source clip stepping or player movement. No shared source edits.
var source_advance_ticks:int=0
var duplicate_source_advance_ticks:int=0
var latest_source_tick:int=-1
var grip_pose_ticks:int=0
var plant_pose_ticks:int=0

func _physics_process(delta:float)->void:
 if is_instance_valid(human_animator) and control_enabled:
  human_animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 super._physics_process(delta)
 if not control_enabled or not is_instance_valid(human_animator):
  if plant_initialized:reset_plant()
  return
 # A77 pauses the actual source during authored airborne/landing pose.
 # Never overwrite that pose or double-advance the clip when carrying.
 if human_animator.is_playing():
  var tick:int=Engine.get_physics_frames()
  if latest_source_tick==tick:duplicate_source_advance_ticks+=1
  else:
   latest_source_tick=tick;source_advance_ticks+=1
   human_animator.advance(delta)
 if grip_active:
  apply_carry_pose(delta);grip_pose_ticks+=1
 apply_plant(delta);plant_pose_ticks+=1

func _process(_delta:float)->void:
 # The inherited A79/A87 render callback would advance/pose a second time.
 # Physics-frame work above is authoritative, independent of display FPS.
 pass

func physics_animation_metrics()->Dictionary:
 return {"actual_source_advance_ticks":source_advance_ticks,"duplicate_source_advance_ticks":duplicate_source_advance_ticks,"actual_carry_pose_ticks":grip_pose_ticks,"actual_plant_pose_ticks":plant_pose_ticks}
