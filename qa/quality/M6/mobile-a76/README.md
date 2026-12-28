# A76 mobile/native performance track (candidate; not a release)
## Measured observations, not marketing
- A62 stationary native, fixed Eco .8 resolution, 45 named unchanged A55 fixtures: courtyard day/night medians 16.35/14.49 -> 24.70/23.61 FPS. Fixture surfaces 121 -> 81, fixture triangles unchanged 41,784. Night and day lighting conditions were measured separately. Actors frozen; do not infer live Android FPS.
- A64 strict live repeat .8, with moving 206 animals and 60 fish: courtyard 18.7 -> 18.5 -> 20.4 FPS, pens 18.8 -> 17.4 -> 19.8, road 25.6 -> 22.8 -> 28.3. No reproducible optimization; A71 disables the visual optimizations. Fish camera measured 59.9/60.2/60.0, all caps near 60, so not a throughput gain. Earlier adaptive-scale averages not valid for isolated A/B.
- A70 fixed .8, same camera/time, live actors. Refined/no AA vs MSAA2 vs no-AA repeat: edge 24.5/23.7/29.1, panorama 25.4/21.6/25.6, courtyard 22.5/21.2/19.2 FPS. Uncertain at courtyard, measured penalty at panorama; retain Eco no MSAA by default pending physical phone test, Balanced/Detail can opt for edge quality. A70 source model still not hyperreal; no false claim.
- A70 actual median draw calls ~1417 edge / 1737 panorama / 1766 courtyard; primitives ~1.40M / .93M / 1.84M. These are total frame statistics including actual passes, not numbers of unique static meshes. A53 legacy scene showed much larger garages and variable baselines; diagnostic hidden layers aren't playable optimizations. Need isolate draw submissions/shadow passes, not downgrade asset geometry silently.
- Performance.TIME_PROCESS can be stale or unrepresentative (e.g., A64 fish-cell reported ~450-550 ms while actual frame ~16.7 ms). Do not sum process/physics/root-render setup to derive frame time or CPU/GPU utilization; use actual wall-frame intervals and valid renderer timers. No phone measured and no Android FPS promise.

## Candidate resolution policy
Preset | nominal render scale | explicit opt-in floor | target | MSAA | shadow range | local shadow budget
---|---|---|---|---|---|---
Eco | .80 | .70 | 30 fps | off | 16 m | 1
Balanced | .90 | .80 | 30 fps | 2x | 24 m | 2
Detail | 1.0 | 1.0 (fixed) | 60 fps | 2x | 36 m | 3

These are proposed settings, not guaranteed performance. Detail remains experimental; keep existing layout/lighting and material source. No auto lowering of mesh LOD, texture resolution, shadow distances, vegetation density, material effects, or facade. Adaptive is off by default and must be a separate visible user choice. HUD includes effective resolution scale and *nominal* internal pixel estimate computed from measured output texture; actual internal alignment is renderer-dependent. For 1280x576 output, .8 is approximately 1024x461 (64% of output pixel area), .7 approx 896x403 (49%). On a phone using 2400x1080 output, .8 would be 1920x864 (1.66 MP), so desktop 1280x576 is not equivalent workload.

## Isolated code & integration (after validation)
- mobile_quality_a76.gd pure RefCounted policy: observe wall elapsed frame time in 2 s windows, 2 slow windows for -5%, 4 fast windows + cooldown for +5%, reject paused/loading/background frames. Detail fixed. Policy logic test is synthetic, not an actual GPU result.
- estate_a76_performance_review.tscn: extends A71 but uses isolated save path, fixed game time and render scale, live fish and animals. Matched camera, same scene and lighting, 60 actual frame intervals after warmup in each sample, baseline -> native/no AA -> native/MSAA2 -> baseline repeat, plus path AA and night. Records actual output texture dimensions and nominal 3D pixels, actual render cap / vsync mode / device, per-frame draw calls / primitives and valid root-viewport renderer CPU/GPU timing. Null if unavailable (no fabricated GPU value). Root viewport timing does not equal whole GPU frame when additional viewports render. Optional --a76-aspect adds desktop aspect/layout inspection.
- Integrate with subclass overriding _process: reset inherited last_adapt to 0 BEFORE super._process(dt), preserving time/gameplay; use monotonic wall time only if loaded, gameplay active, no map/pause, window focused; call policy.observe; apply scale only on a policy change; set actual HUD label from viewport output texture dimensions. Do not set lookdev_mode in production. Retain original quality menu until fixed tests validate settings; separate adaptive toggle defaults false. Handle resize and quality change by resetting policy history. Persist user opt-in separately.
- Never set hardware/tool rendering assumptions from requested preset alone. Provide observed FPS/p95 and actual scale.

## Aspect / controls / device release gate
The current project uses canvas_items + expand at base 1280x720, orientation 4, immersive Android. Those settings are compatible with edge-to-edge landscape but physical Android OS/game display compatibility mode may still add letterbox/pillarbox or cutouts; do not claim solved before testing. The safe_margins helper maps a provided physical screen-coordinate safe rect into interactive logical UI margins only (full 3D scene remains edge-to-edge). It is independent of Android API; validate actual window/cutout coordinate basis before applying. Avoid resizing the 3D camera viewport to safe area.
1. Desktop: 1280x720 16:9, 1280x576 20:9, 1200x600 18:9; record actual window, logical viewport rect, screenshot dimensions, visible button bounds, and real screenshots; desktop is not mobile.
2. Android APK: physical device model, OS and GPU, output dimensions and orientation, safe-area/cutout rectangle, graphics preset and observed effective scale; compare requested screenshot dimensions with full device screen. If bars, identify OS-level compat/edge-to-edge window rather than adding a fake background. Test both landscape rotations and tap/drag at left/right edges, inventory/pause/map and save/load, joystick/look multi-touch. Physical screen captures or screen recording for evidence.
3. At each preset, walk identical day courtyard -> farm road -> feedbank/pen -> dusk residence path. Two repeated routes, same time/weather and camera/starting state for paired probes; cap and vsync recorded. Do not disable agents. For performance, aim for median >=30 FPS and p95 <=45ms on a declared target handset (not guaranteed), with no crashes or input loss. After a 10-minute continuous session repeat route and compare thermal throttling / scaling / stutters.
4. Distinguish geometry/draw submission load vs pixel/fragment load: compare resolution-only A/B/A without touching model detail, then MSAA-only at same scale. If scale does not materially improve repeatable median/p95, investigate CPU/render submission/shadows instead of blurring. Require live input verification and matched screenshot/camera on every accepted optimization.

Official engine references: https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html ; https://docs.godotengine.org/en/stable/tutorials/3d/resolution_scaling.html ; https://docs.godotengine.org/en/stable/classes/class_renderingserver.html ; https://docs.godotengine.org/en/latest/classes/class_displayserver.html

## A76 completed native benchmark receipt
Actual Windows Intel UHD, GL Compatibility, no vsync / frame cap, A71 world, 11 samples x 60 measured frames, live animals and fish, fixed resolution asserted for every sample. Alpha/profile lookdev froze time only. Engine provided 60 valid root GPU timestamps per sample; not a full GPU total across additional viewports. Native trace marker A76_NATIVE_MEASURE_PASS 11; no SCRIPT/SHADER ERROR. One generic engine ObjectDB leak warning at exit. Synthetic policy test passed separately. Desktop aspect capture and physical Android are still untested.

Site / variant | FPS | p95 ms | root GPU ms | renderer CPU ms | draw calls
---|---:|---:|---:|---:|---:
courtyard-day / eco-a | 17.2 | 65.0 | 40.0 | 28.6 | 1683
courtyard-day / native-1x | 15.2 | 77.9 | 46.5 | 29.5 | 1683
courtyard-day / native-msaa2 | 13.7 | 83.7 | 54.6 | 34.2 | 1683
courtyard-day / eco-repeat | 17.7 | 65.3 | 44.0 | 29.2 | 1684
farm-road / eco-a | 20.9 | 51.0 | 35.1 | 33.1 | 1807
farm-road / native-1x | 20.4 | 61.5 | 37.6 | 34.8 | 1807
farm-road / native-msaa2 | 20.8 | 53.1 | 40.6 | 36.2 | 1807
farm-road / eco-repeat | 23.4 | 49.5 | 32.5 | 32.4 | 1807
path-low / path-eco | 22.6 | 52.3 | 40.9 | 20.2 | 1353
path-low / path-msaa2 | 18.2 | 62.5 | 48.3 | 29.5 | 1353
courtyard-night / night-eco | 17.4 | 70.1 | 44.0 | 34.1 | 2966

Interpretation: courtyard .8 repeated 17.2/17.7 FPS vs native 15.2/13.7 (2x MSAA). Root GPU time rises from 40.0-44.0ms to 46.5-54.6ms, with approximately identical draw counts. Resolution matters; still nowhere near 30 fps target on this laptop. Road .8 repeated 20.9/23.4 versus 20.4 (1x) and 20.8 (2x), weaker resolution-only benefit; renderer CPU ~32-36ms suggests real frame work beyond just fragment load. Path 2x MSAA at the exact same .8 cost 22.6 -> 18.2 FPS and root GPU 40.9 -> 48.3ms. Photo evidence shows smoother edges at full resolution/MSAA, not wholesale improvements in model/lighting quality. Night has 2966 draw calls vs ~1683 at same courtyard day and 2.67M rendered primitives vs ~1.70M. Prioritize exact shadow/light pass pruning, spatial batch/occlusion tests and repeated live movement before reducing resolution farther. Keep existing Eco .8/no-MSAA default. Do not claim A76 policy changes improve FPS until physically tested; only policy logic and fixed probes passed.
