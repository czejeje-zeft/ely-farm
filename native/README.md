# Ely Farm Native 0.2 — outdoor world prototype

Godot 4.8, GL Compatibility, native Windows x64 and Android arm64. The previous standalone A01 asset lab is still accessible from the main menu. The 400 × 250 m masterplan and original Three.js viewer remain intact.

## What's playable
- Main menu: New Game, Continue, Settings, Asset Lab, Quit.
- Free roam at real-world scale, first/third person, walking/running/jumping, map, pause, save position.
- WASD + mouse, V switches view, M opens plan, Esc pauses. Touch: left drag movement, right drag look; on-screen POV, map, run, pause.
- Responsive expanded landscape screen, Eco / Balanced / Detail quality; Eco is default. Adaptive render resolution.
- Three original architecture groups retain 9,189 GPU instance transforms (home 409, greenhouse 8,624, farm 156) converted to native MultiMesh. Canonical 171 plant/hive sites, 206 livestock positions and 14,805 crop positions. Near-camera grass; distance-limited crop batches.
- Actual CC0 photographic surface maps from Poly Haven (leafy grass, sparse grass, forest mud), physical texture scale. Independent source manifests retain credit and checksums.

## Current limits
Outdoor exploration prototype, not a finished simulation or accepted hyperrealistic result. Animals are static. Some vegetation, garage and crops are proxies. Buildings have outdoor footprint collision, not functional room interiors. Real mobile performance/fullscreen must be re-tested after APK installation. Farm interaction, animated player, realistic trees, denser grass, assets/furnishings, water, gameplay and additional rendering features remain open. Desktop tests are not a phone benchmark.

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
