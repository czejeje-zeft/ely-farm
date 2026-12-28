# A89/A95 controls candidate on A86

This is an isolated candidate, not a production release or a new game engine. A86 native world, tree geometry, grip, physics, inventory and vehicle ownership stay unchanged. Android native and Windows native only.

## Default physical keyboard bindings
| Action | Default |
|---|---|
| Walk / vehicle throttle, brake / steer | W A S D |
| Hold run, otherwise walk | Shift |
| Jump | Space |
| Interact/pickup/open/close/enter or exit vehicle | E |
| Equip / unequip held tool | Q |
| Next tool | R |
| Drop held tool | G |
| First/third person (walking or vehicle context) | V |
| Map open/close | M |
| Vehicle ignition | F |
| Pause/resume or close active overlay | Esc (reserved) |
| Actual Bag inventory | Tab (reserved) |
| Controls and editable keyboard guide | F1 (reserved) |
| Release captured mouse without pausing | F2 (reserved) |
| Mouse capture and camera | click world, mouse motion |

A86 uses vehicle_view for driving camera and originally hardcodes V/M/E prompt in walking. A89 centralizes new routing only in the isolated candidate, keeps vehicle context, and consumes legacy keys so remapped V/M do not fire twice. Ordinary movement/interaction/equip/drop remain InputMap actions and existing player/vehicle routines. Esc can close the map or ordinary pause when player.control_enabled is false, unlike original. F2 releases cursor, click world recaptures. Gamepad is not claimed; existing non-key InputMap events are preserved if present.

## Rebinding and safety
13 editable single physical keyboard actions; reject duplicate assigned keys across walking and vehicle contexts. Allowed letters/digits; Shift and Space reserved to run/jump. Esc/Tab/F1/F2 reserved; no accidental conflict with GUI/OS shortcuts. Conflict refuses and displays the existing action. Settings persist in candidate-only versioned JSON, malformed profiles default, Reset defaults writes and reapplies. Binding changes update walking HUD hint, actual Interact prompt, and vehicle HUD ignition/exit/steer labels. Release action states on overlay open/close and rebind to avoid stuck motion. Gameplay buttons do not acquire keyboard focus. Bag shows exactly the existing inventory slots and equipped item; actual equip/drop/next remain existing core gameplay after closing Bag.

## Android native controls
Drag left to move / right to look; visual joystick guide respects screen-safe inset. Run toggles walking/running, Jump and tool controls larger right-thumb targets. Bag available from tool row, Controls from Pause. One touch id started over an on-screen action is routed separately and consumed; movement/look fingers remain with existing player. Context mounted vehicle permits Map/POV/Pause even when on-foot player disabled; vehicle controls keep existing action IDs and multi-touch. On-screen vehicle controls reposition inside safe inset, no geometry/collision changes. Synthetic test does not certify physical Android touchscreen, OS gesture/cutout/immersive behavior, thermal or FPS.

## Files and intended proofs
- estate_bindings_a89.gd, estate_shortcuts_a89.gd, mobile_touch_router_a89.gd
- estate_a89_controls_candidate.gd/.tscn, menu_a89_controls_candidate.gd/.tscn
- estate_a89_controls_qa.gd/.tscn
- A84R2 dependency candidate HUD/menu source in same ZIP manifest. No QA scene ships.
- Windows actual input: real Input.parse_input_event Key events and GUI clicks, M/Esc/V/F2, Tab/F1; duplicate reject and rebind Q to X, old key no effect; actual movement/run/jump; E pickups both actual tools, X equip, R cycle, G drop, actual A86 can grip, Reset defaults. Then inspect screenshot controls and actual 2-item bag.
- Separate mobile branch: actual synthetic screen touch Bag/Pause/Controls routing and existing mobile actions, no physical claim. A84 full UI already passed eight layouts and actual world simultaneous synthetic move+Jump before R2 visual tweaks; current R2 needs own verification.
- Source ZIP includes SHA manifest. Current candidate not yet accepted, actual proof pending parser/full native validation.

Commands (only on assigned slot):
    godot --path native --rendering-method gl_compatibility --resolution 1280x576 res://estate_a89_controls_qa.tscn -- --a89-controls-qa
    godot --path native --rendering-method gl_compatibility --resolution 1280x576 res://estate_a89_controls_qa.tscn -- --a89-controls-qa --a89-mobile-controls-qa

## Final evidence on the real Windows native A86 estate
Clean 2 consecutive native app process exits, no SCRIPT/parse/resource errors.
- Actual real keyboard/mouse: walk .580m, run 1.133m, jump peak .891m; Esc/M close overlays with disabled walking control; V POV and F2 releases mouse, actual click recaptures; F1 controls, Tab actual inventory. Actual GUI conflict E rejected and Q remapped to X; old Q inactive. Actual E pickups both existing tools, X equip, R cycles them, G drops; A86 grip held, handle error <0.000008m. Left X saved deliberately.
- Fresh actual native app boot read X, old Q still inactive, Reset defaults via actual GUI persisted. The same second boot used forced mobile layout and synthetic direct touch: Bag/Pause/Controls, Map, POV, Run; walking finger active while second finger Jump traveled 1.135m with .891m peak, 8 claims/releases/actions, no stuck input. Synthetic safe cutout bounds passed. No physical Android touch.
- Visual review of actual 20:9 Windows frame with synthetic Android insets: world fills output, no internal black bars; larger controls read clearly; Third person no truncation; joystick guide below circle rather than on top, Bag visible; Controls/Bag modals readable and contained. Controls list intentionally scrolls; no claim of hyperreal graphics. A86 trees 1130 exact sites, original wall and fixtures intact, Eco 80%. Ordinary ObjectDB exit warning.
- Cloud actual full headless keyboard and mobile prior passes plus independent three real Godot profile boots validated save/load/reset/malformed duplicate fallback; no native render or physical touch claim for cloud.
- Main/settings menu original A84-on-A86 native candidate 8 layouts 0 clipped, actual popup opening 4 times, selection signal (not item-row pointer). R2 shortened adaptive label, added look-sensitivity caption and larger slider; final A95 menu startup/settings/continue regression should be run in staged lean.
- Physical Android immersive/safe cutout/actual touch and simultaneous fingers; vehicle-mounted mobile HUD and remapped vehicle key full motion route; gamepad absent; long-duration thermals/FPS remain distinct release gates.

## Exact packaging
Use A86 verified lean dependency manifest unchanged for world assets/scripts/shaders/data, add the 13 runtime files in A95-controls-runtime-manifest.json. Entry: res://menu_a89_controls_candidate.tscn, starts res://estate_a89_controls_candidate.tscn. Do not include the QA files, source archives, proof screenshots or logs in player build. Keep Android package/version candidate-specific, sensor landscape=4, canvas_items/expand, 1280x720 base, immersive=true, existing Compatibility renderer and texture compression. No browser fallback. If root later combines with accepted avatar or world updates, integrate as a new successor and rerun control routes; current proof is this exact A86 core + UI candidate.
