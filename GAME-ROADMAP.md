# Current release contract: [GRAND-PLAN.md](GRAND-PLAN.md)

This older roadmap is historical context; use the grand plan and qa/quality/ledger.json for current quality gates.

# Ely Farm — sandbox world / game roadmap
Status 2026-12-27: landscape asset production first; existing masterplan is the canonical placement reference.

## Vision
A peaceful, explorable estate/farm simulator with a believable tropical West Kalimantan environment. Keep Rev07's 400 x 250 m (10 ha), river, roads, ditch, buildings, 171 plant/hive sites, and 206 proposed livestock. Existing detailed assets are retained as masters. Native Godot 4 / GDScript application is the target for Windows and Android. Retain the Three.js viewer only as a non-game archival masterplan/inspection tool. Reuse the same GLB and placement data; do not wrap Chromium in Electron/WebView. No mandatory linear quests, combat, multiplayer, or monetization in the first milestone (not requested).

## Tasks and definition of done
| ID | Task | Deliverable / acceptance |
|---|---|---|
| G01 | Canonical world | Exact meters, stable object IDs, spawn points, roads/bridges/ditch geometry, separate collision meshes. Placement audit against Rev07. |
| G02 | Visual asset lab | Individual models: viewed in diffuse and grazing light, front/side/top/ground-level, material map inspection, triangles/texture budget and LOD. Reject visibly fake, repeated, faceted or improperly scaled candidates before integration. Start terrain, grass, trees. |
| G03 | World streaming | Chunked 25–50 m cells; load by camera/player distance; budgeted unload, cached impostors and instance batches. First frame only essential assets. Keep all canonical data even when low LOD hides subpixel details. |
| G04 | Player controller | First-person and optional third-person; capsule collision, ground contact, stairs, slope limits, walking/sprinting, responsive mouse/keyboard and touch. Avatar scale grounded in meters. No teleport-only demo. |
| G05 | Game shell / settings | Main menu, new/continue, loading progress, pause, graphics presets, render scale, FOV, input, sound controls, safe exit. Save versioned settings and player position. |
| G06 | Mobile input and UI | Landscape orientation supported; left virtual joystick, right drag for camera; contextual interact button, run toggle, scalable minimal HUD/map. Large touch targets, safe areas, no browser-scroll conflicts. |
| G07 | House and world interaction | Doors, room access, rooftop, bakery, workshop, usable fixtures, private garage, storage; fully furnished and consistent navigation. |
| G08 | Farming sandbox loop | Plant -> tend -> harvest -> store/process -> feed livestock; inventory quantities, calendar, resource constraints. One complete loop tested before scaling. |
| G09 | Animals and water | Species-specific pens, pond states, basic animal movement/feed needs, fish zones. Exact design counts stay unchanged in data. |
| G10 | Machinery/logistics | Drivable vehicles with realistic controls, storage/tool interactions, feed bank and workshop task flow. |
| G11 | Atmosphere and polish | Day/night, rain, reflections, sound ambience, wind, subtle particles, suitable PBR and lighting. High-quality features only where justified, not all enabled at once on mobile. |
| G12 | Persistence / QA | Save/load and migration, play-through tests, collision and input regression, frame timing and memory profiling on actual desktop and mobile. |

## Release gates
- A: landscape asset lab (independent inspectable terrain/grass/tree assets; visual acceptance before world integration).
- B: free-roam playable slice (PC and mobile inputs, loading/menu/settings, walk house-to-farm, stable collision).
- C: complete farm loop, then broader interactions.
- D: integrated asset polish and mobile performance qualification.

## Graphics quality and mobile budgets (initial engineering targets, not measured guarantees)
- Low/mobile mode targets 30 FPS sustained; prioritize 250k–400k visible triangles, <=150 draw calls where practical, resolution scale 0.6–0.85, texture atlas/resolution 512–1024 px by importance, limited shadows. GPU/thermal data on a real phone determines tuning.
- Balanced PC targets 30–60 FPS; High enhances close assets, not the entire world at once. Quality adaptive based on observed frame time, not screen width alone.
- Progressive GLB loading, meshopt or other validated geometry compression, WebP/KTX2 as appropriate, per-zone asset bundles; retain raw masters outside the runtime load path. Never multiply dense grass or full trees across the map. Use a real nearby mesh, medium LOD and distant alpha impostor; cull against camera/frustum.
- Measure first-frame time, interaction latency, triangles, draws, peak memory and thermal stability. Use actual renderer/gpu info; do not claim measured mobile perf from desktop emulation.
- Existing LAN preview is an archival inspection tool only. The native game runs on the player's device; package Windows and Android builds from the same Godot project. Compatibility renderer first for low-end hardware; mobile/Forward+ optional on compatible GPU. Do not promise native FPS before actual tests.

## Current sprint
A01: native Godot asset lab with existing photographic grass/soil PBR scans, physically scaled blades, free movement, and desktop/touch input. Test individual assets before native estate integration.
A02: close/mid/far grass model, wet/dry soil, contact transitions and photographic ground blend; compare reference and actual results separately.
A03: tree specimen variants with credible trunks/branching/canopy, textures and LOD; avoid repeated identical crowns.
A04: integrate only validated terrain/vegetation into the estate, then move to architecture and other assets.



## 0.2 Native estate prototype
- [x] Menu and native first/third person free roam shell.
- [x] Canonical 10ha plan, outdoor collision, mobile touch and expanded landscape.
- [x] Preserve Three.js architecture transforms as native MultiMesh.
- [ ] Real Android fullscreen and sustained frame-rate test.
- [ ] Landscape upgrade: realistic tropical trees (near 3D/far impostors), coherent grass coverage, soil, water.
- [ ] Furnished interactable buildings, vehicles, wildlife/livestock animation and player rig.
- [ ] Farm mechanics, inventory, progression and save-game state beyond player position.
- [ ] Quality tier effects and test 12 requested rendering features against target-device budgets.


## 0.3 Landscape pass
- [x] Native photographic broadleaf near LOD and chunked far photo impostors.
- [x] Native Grass Medium 01 photographic mesh LODs and alpha-atlas correction.
- [x] Canonical grass exclusion mask, native wind and soft canopy shade.
- [x] Existing HDRI sky and blended ground scans.
- [ ] Species-specific botanical models, planted crops, water, and individual asset fidelity review.
- [ ] Android sustained performance and visual acceptance.
