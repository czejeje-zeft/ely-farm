# A134 native visual gate, isolated QA candidate
Source base 169a7e07019f2db555a4e62c5a0580a031c73551, original A121R2 shader exact SHA256 3e31234660d948271526e01f79a9eec137bf0d7d14b8ec8907728e6f29e99e1f. Full-world adapter uses actual current A136R2/A124 estate source. Do not modify current project default or game source. Copy the six QA files (native/*) and candidate shader to a temporary stage's native root only. Exact recovered source binder/director supplied for candidate production integration later, intentionally not used by A/B. 
Run tiny first on a stage containing exact four existing HDRs and the baseline shader; no duplicate asset download, no full-world load:
```bash
export ELY_A134_OUT="$PWD/qa/sky-a134-tiny"
timeout 180 xvfb-run -a godot --path native --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 res://sky_a134_tiny_qa.tscn
python quantify_ab.py "$ELY_A134_OUT"
```
Tiny fixture screenshot is actual native raster but NOT a game world. Exact source solar direction/anchor and clear ratio are from prior run; the overcast/night uniform values are declared synthetic fixture inputs. Do not allege historical simulation evidence from these.
If FarmLife actual source gates permit, run actual world in independent visual CI after mandatory combine gate (fresh user XDG sandbox):
```bash
export ELY_A134_OUT="$PWD/qa/sky-a134-world"
timeout 420 xvfb-run -a godot --path native --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 res://estate_a134_sky_ab_qa.tscn
python quantify_ab.py "$ELY_A134_OUT"
```
World test freezes actual historical clock, exact sample assertions, same camera and all uniform/resource IDs, main directional/ambient/fog/tonemap numeric parity, exact A122 tree receipt, 45 lamps and A55 facade. Actual sky radiance changes may affect reflections even though environment/directional settings are unchanged: assess native images, do not equate state parity with radiance parity. Same before/after viewport and camera; 12 rendered frames each allow incremental radiance settling. Source restored after each pair. No further world execution if watchdog. No actual GPU or world evidence attached; syntax parse tiny/helper only, full-world adapter needs CI. No claim user goal reached. 
