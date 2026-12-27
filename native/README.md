# Ely Farm Native 0.3 — landscape pass

Godot 4.8, GL Compatibility, native Windows x64 and Android arm64. The previous standalone A01 asset lab is still accessible from the main menu. The 400 × 250 m masterplan and original Three.js viewer remain intact.

## What's playable
- Main menu: New Game, Continue, Settings, Asset Lab, Quit.
- Free roam at real-world scale, first/third person, walking/running/jumping, map, pause, save position.
- WASD + mouse, V switches view, M opens plan, Esc pauses. Touch: left drag movement, right drag look; on-screen POV, map, run, pause.
- Responsive expanded landscape screen, Eco / Balanced / Detail quality; Eco is default. Adaptive render resolution.
- Three original architecture groups retain 9,189 GPU instance transforms (home 409, greenhouse 8,624, farm 156) converted to native MultiMesh. Canonical 171 plant/hive sites, 206 livestock positions and 14,805 crop positions. Near-camera grass; distance-limited crop batches.
- Actual CC0 photographic surface maps from Poly Haven (leafy grass, sparse grass, forest mud), physical texture scale. Independent source manifests retain credit and checksums.

## Landscape 0.3
- Terrain macro plan preserved, with physically scaled photo-scanned soil/grass, canopy shade mask, and the existing CC0 photographic HDRI sky.
- Native grass: actual Poly Haven Grass Medium 01 mesh, real alpha masks, RGB padding and two mesh budgets. Grass follows a deterministic vegetation mask that excludes roads, ponds, buildings and non-grass crops; local clumps react to wind.
- Native tree LOD: original Island Tree 02 (Rob Tuytel / Rico Cilliers) with intact trunk, meshoptimizer surface simplification and leaf opacity atlas; one near tree in Eco, two Balanced, four Detail. Far impostors are chunked. Canonical positions are unchanged. The broadleaf is a visual proxy for several species, not a claim of botanical fidelity.
- Original asset credit/checksum metadata and derivative triangle counts under assets/source-foliage. Derived GLBs are committed for reproducible offline stage/build; original download cache ignored.
- Native QA captures ground-level detail and records real 45-frame average, draw calls and rendered primitives. Desktop measurements are not Android benchmarks.

## Current limits
Outdoor exploration prototype, not a finished simulation or accepted hyperrealistic result. Animals are static. Some vegetation, including species-specific fruit trees, papaya, dragon fruit, ornamentals, garage and crops are proxies. Buildings have outdoor footprint collision, not functional room interiors. Real mobile performance/fullscreen must be re-tested after APK installation. Farm interaction, animated player, realistic trees, denser grass, assets/furnishings, water, gameplay and additional rendering features remain open. Desktop tests are not a phone benchmark.

## Rebuild
    python -m pip install Pillow
    python tools/stage-native-assets.py
    godot --headless --path native --editor --import --quit
    python tools/stage-native-assets.py
    godot --headless --path native --editor --import --quit
    godot --headless --path native -- --smoke
    godot --headless --path native -- --world-smoke
    godot --path native --resolution 1100x500 -- --world-qa

Run native project via ElyFarm.cmd. QA arguments save actual GPU screenshots to qa/native-world or qa/native-lab. Android package com.elyfarm.game is distinct from the older lab APK.

## M1 look-development candidate (not accepted)
Run `godot --path native --resolution 1100x500 -- --lookdev-eco` or `godot --path native --resolution 1280x720 -- --lookdev`. Five fixed viewpoints in the real native courtyard; no HUD or settings/save writes; reports under qa/quality/M1. M1 uses original continuous exterior mesh topology (122,750 triangles, unchanged instance placements), native transparent glass with sky reflection fallback and physically scaled matte wood/stone. See qa/quality/ledger.json for failed visual review and next iteration. Do not treat Compatibility Detail as a high-end GPU qualification.

M1 A3 optional `--lookdev-probe --rendering-method forward_plus` produces a single real Forward+ scene; Intel UHD probe ~15.94 FPS, so not default or performance pass. `--lookdev-garage` shows existing garage candidate at canonical footprint for individual review only; candidate failed, is not used in normal game. Verified vegetation alpha masks, actual small vertex displacement on M1 ground patch, and fixed native views are in ledger.

M1 A4: Canonical bed and original courtyard geometry masks keep vegetation off the deck, stairs and paving, and use verified matching Grass005 height + Ground037 photo soil/moss maps. The V9 exterior assembly is independent, via `--lookdev-v9`; it is aligned to the canonical house boundary, not accepted for gameplay or interior. Fixed-view QA confirms render only; visual gate remains FAIL. Gameplay gate script requires explicit per-task evidence and final user release acceptance.

M1 A5 independent flower lab: `godot --path native --resolution 1000x700 res://botany_lab.tscn` renders every jasmine/portulaca variant and LOD separately into qa/quality/M1/botany-candidates. Original procedural geometry plus neutralized real CC0 periwinkle tissue photo microtexture (not species scan) and shader backlight; both candidates fail photoreal acceptance and are not placed into the world. Regenerate with tools/build-m1-botany.py and tools/build-botany-material.py, stage via tools/stage-native-assets.py. Denser lawn meshes remain within the measured short Eco frame budget, but visual gate is still failed.

M1 A6: use `--lookdev-soft`, `--lookdev-soft-eco`, or `--lookdev-soft --lookdev-probe --rendering-method forward_plus` to compare the optional overcast HDRI, photo PBR, baked ground contact and external forest grove. `tree_lab.tscn` generates real isolated tree views and alpha impostors. Broadleaf species is a candidate only; none of these assets replace canonical fruit trees. Release export presets now exclude unaccepted lookdev resources, validated by opening and world-smoke testing the exported Windows resource ZIP (not a mobile benchmark). A6 materially improves palette and ground contact, but visual gate FAIL remains.

M1 A7: normal game has a running deterministic world clock, pause and backward-compatible persisted climate state. `godot --headless --path native --script res://test_world_climate.gd` tests continuity/serialization; world smoke also verifies the live clock and pause. `--lookdev-climate` renders actual temporal/weather/particle/lighting/audio candidate states. `--lookdev-lawn --lookdev-soft` and `--lookdev-lawn-eco --lookdev-soft-eco` add the lit dense/medium turf trial. Candidate visuals/sound are not promoted or included in the shipping pack. Actual Weather engine bus PCM and export smoke are documented; not physical Android or complete P05-P07 qualification.

M1 A8: `--gate-smoke` / `--gate-qa` exercise the native world gate candidate using actual E raycast and movement; `--gate-play` is developer-only interactive preview, not shipping default. `door_lab.tscn` is a separate room-scale 0.90 x 2.10m door specimen, with the same EstateInteractable contract, collision and button path. State tests pass; visual and full house gameplay gates do not. P03 partial in ledger. The source fetch pipeline for a clothed adult MakeHuman CC0 rig is verified, not an accepted character asset.

M1 A9 independent clothed human candidate: official MakeHuman CC0 source and verified retargeted CC0 Quaternius animations (Idle, Walk, Jog, Interact, Pickup); real 163-joint skin, 28,600/78,904 triangle body variants. Run `godot --path native --resolution 1100x780 res://human_lab.tscn`, append `-- --human-detail` or `-- --human-motion`; optional Forward+ for skin SSS trial. Screenshots, motion contact sheet, measured native pose deltas and source manifests are under qa/quality/M1/human-candidate. Candidate not in released builds: human still not photorealistic; animation clip review is not a player controller or foot IK test. Rebuild source candidate with tools/build-human-candidate.py and tools/build-human-motion.py after acquiring verified CC0 source archive; derived GLBs stage offline.

M1 A10 optional avatar controller: `--gate-smoke --avatar-smoke` runs actual headless input route; `--gate-smoke --avatar-qa` repeats with native GPU screenshots. Walk/jog based on actual player velocity, stop when blocked by gate, action animation triggers on successful E/button interaction, POV and pause tested. Candidate is not shipping, has no foot IK or jump animation, and visual gate still fails. `--gate-play --avatar-play` for developer-only interactive test.

M1 A11: `--water-eco-qa` and `--water-qa` generate native recessed 2m ditch/20m river mesh, real ditch collision, wet photo bank, moving procedural wave normals and flow map, plus optional mirrored camera SubViewport. `--water-play` is an interactive sky-reflection candidate only. Actual reflected scene and fixed-camera frames are in QA, but physical water simulation, exact surveyed depth, perfect reflection clipping, botanical/ground realism and Android performance are not certified. Only local-axis fence/tree transform correctness fixes affect the default build.

M1 A12: `plant_a12_lab.tscn` renders every selected original/LOD asset, including corrected official Bermuda alpha, actual anthurium/calathea/grass/shrub variants and six sward derivatives. Source manifests verify CC0 and checksums. Optional `--lookdev-bermuda --lookdev-soft` and `--lookdev-bermuda-eco --lookdev-soft-eco` render the actual courtyard with these wind-shaded grass patches and 73 preserved shrub sites; 44 independent specimen frames plus actual courtyard frames reviewed. Native Detail performance and visual gate still fail, no production promotion. Rebuild tools/fetch-plant-a12.py, tools/build-plant-a12.mjs, tools/build-bermuda-sward.mjs; derived files stage offline.

M1 A13: five source CC0 tools/workshop models reviewed separately (10 GLBs, 15 native captures). Actual inventory state machine validates ownership, capacity, forged saves, pickup/equip and drop. Run `--headless --path native --script res://test_estate_inventory.gd`, `res://equip_lab.tscn -- --equip-smoke` or `-- --inventory-smoke` for the canonical machinery zone route; `--equip-qa` and `--inventory-qa` record real native views. E pickup, Q equip/unequip, R next, G ground-ray drop, V POV. `ElyFarm-GameplayPreview.cmd` locally starts developer-only native avatar/gate/water/inventory preview with separate save path and Eco default. Finger IK, first-person arms, real tool use, complete workshop furniture, Android/device qualification, and visual acceptance remain unfinished.

M1 A14: first-person right arm is a pruned baked derivative of the real CC0 humanoid Idle pose, follows held tool and actual locomotion bob; not live finger IK. Real nonmusical CC0 environmental Foley decoded from official public preview MP3, 23 mono one-shots, source manifest and hashes retained. WorldSFX positional emitter pool uses actual ground-resolved displacement cadence, no footsteps at blocked gate, explicit pickup/equip/drop/gate effects, and native engine bus PCM near/far test. `--gate-smoke --avatar-qa --audio-qa`, `--inventory-qa` and equip QA capture actual evidence. No system volume changes, no physical handset/speaker claim. Candidate only.

M1 A15 independent residence candidate: `ElyFarm-HousePreview.cmd` opens the isolated 207m2 L residence. `godot --headless --path native res://house_a15_lab.tscn -- --house-smoke` runs actual input-controlled traversal, including entrance collision, E raycast doors and rooftop stairs. `--house-qa` adds 15 native views; `--house-forward-probe` tests optional Forward+. 17 spatial areas, 15 doors, 16 windows, 44 furniture placements; 18 independent source/derived furniture specimens reviewed. Neither the shell nor furnishings are accepted for release. No architectural engineering certification, full estate integration, or Android performance claim.
