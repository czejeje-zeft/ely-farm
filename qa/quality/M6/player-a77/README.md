# A77: actual airborne and landing avatar motion, isolated candidate

The current player used the A28 163-bone skinned human and five source animations but deliberately selected Idle while airborne. This candidate adds a real pose layer for the same rig, using the accepted Idle as its reference and the collision-resolved velocity for ascent, apex, descent, and landing. It changes no capsule, movement speed, gravity, jump impulse, camera, estate design, materials, or inventory ownership; it returns to the accepted grounded locomotion clips. The landing offset is visual only and corrects to the sampled standing ankle height, not a claim of complete foot IK.

## Files, checks and limitations
- native/estate_player_a77.gd extends the original EstatePlayer.
- native/player_a77_motion_qa.gd/.tscn drives actual keyboard jump/run, walk-off-ledge, and one-shot touch callback through physical input, with optional native images.
- cloud-a29-headless/motion.json documents pre-touch-helper isolated 6/6 A/B cloud pass using A29 recovery base 9f3fb39 and actual A28 rig. It is not a current-A71 integration or Android-device validation.
- A current Windows headless repeat and native visual acceptance are required before enabling it.
- No full-body IK, gripping finger IK, certified planted-foot lock, or facial animation is claimed.

## Integration after acceptance only
- In the active estate player's construction path use preload("res://estate_player_a77.gd").new() instead of EstatePlayer.new().
- For mobile HUD, add a Jump control next to Run that calls player.call("queue_touch_jump") only when the player has that method; let the existing UI/safe-area layout place it. One request is consumed and released in the next physics tick; disabling player control clears the request.
- Include estate_player_a77.gd in the release resource manifest. No new source assets or other changed gameplay systems.
