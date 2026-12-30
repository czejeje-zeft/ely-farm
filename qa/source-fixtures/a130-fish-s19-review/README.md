# Explicit isolated S18+S19 Fish S19 review package candidate

This patch adds a **separate staged review recipe** and three runner/receipt files, no edits to tracked production sources, assets, R5 manifest, project.godot, workflow or main. Required base: successful S19 staging source commit `eb8dfce3b01b896d4bd0bf1c97868d3e80ed5612` on disposable branch, based on R5 `2dec8ab1d2245c1d79e648ec31b449958afd55cb`. Existing accepted source/overlay files are required, checked by Git blob and SHA. The separate recipe `tools/a136-fish-s19-review-lean-resource-manifest.json` is **not** passed directly to R5 prepare-playable-a106-lean.py; it is applied after the existing exact R5 source materialization / lean 815 / canonical combine gates. The original raw 1119 asset policy is kept in the recipe, while the generated actual candidate stage inherits the finalized canonical 815 assets/data/bake receipts, not the raw inputs. No production catalog mutation: two source replacements only inside the disposable stage using previously accepted byte-exact S18+S19 sources. The only further script change is a one-line headless QA startup assertion, not gameplay.

## Verified narrow actual source

CI `52671551535`, exact commit above, completed all stages, actual full estate native **headless** route in 19.452s. Artifact SHA256 fa3c5db28f98f9687e4dbb6ef06e024be9489b887835a74e404081bc079bf865. Independent audit verified five source cells/60 fish, twelve actual E-ray + duplicate targetings, two real F4 Shop buys, five first-day canonical offers totaling 156g (84g omnivore, 72g carnivore), all per-cell arithmetic conservation, midnight pending vs modeled growth, real Save & Menu/Continue and exact runtime5 reconstruction, next-day sepat offer with no further growth yet, pristine legacy counters, A55 facade 45 fixtures, no harvest. Biological model intentionally uncalibrated. Original actual opt-in startup used R5 project default only to launch QA, then actual fish menu/candidate. This new explicit review default, package identity and exports are still **pending a new gate**; no native visual/physical Android/full release claim.

## Prepare/run the explicit candidate

After unchanged R5 exact canonical 815 stage ready at `$RUNNER_TEMP/a136-native`, run:
```sh
bash qa/source-fixtures/a130-fish-s19-review/run_s19_review_headless.sh \
  Godot_v4.8-stable_linux.x86_64 native "$RUNNER_TEMP/a136-native" "$RUNNER_TEMP/s19-review"
```
It checks exact R5/predecessor source blobs, applies the accepted overlay, preserves canonical 815 asset and data receipts, rewrites the **disposable stage only** manifest/startup/export preset, excludes QA script/scene files from packages, imports, revalidates all resources/startup/runtime root script, and repeats actual New/Shop/E/clock/save/Continue headless. Marker `S19_EXPLICIT_REVIEW_STARTUP_ACTUAL_HEADLESS_PASS` is the new review-specific acceptance. Bounded import, lean resource gate and native watchdog inherited. No repeated GPU render/export needed for this gate. Root can choose package export only after new gate success and Android SDK/templates/actual export attestation.

Expected isolated staged startup:
- menu `res://menu_integrated_a130_fish_s18_candidate.tscn`
- world `res://estate_integrated_a130_fish_s18_candidate.tscn`
- separate Android package ID `id.elyfarm.estate.a136.fishs19review`, version `0.136.19-fish-s19-review` / code 13619.
- old tested review save path `user://elyfarm-a130-fish-s18-review-save.json` remains, under distinct named app data and isolated XDG in test. No implicit copying/migration of any prior save, no overwrite of installed A136.
- Windows x86_64 embedded PCK expected preset output `../native-build/ElyFarm-A136-FishS19-Review.exe` relative to stage.
- Android arm64 expected `../native-build/ElyFarm-A136-FishS19-Review.apk` relative to stage.
- Review manifest keeps tag/label A136 for canonical bake/resource tools, while package identity/path is distinct.

If approved and templates installed, explicit export destinations after actual headless candidate gate:
```sh
mkdir -p "$RUNNER_TEMP/native-build"
godot --headless --path "$RUNNER_TEMP/a136-native" --export-release Windows "$RUNNER_TEMP/native-build/ElyFarm-A136-FishS19-Review.exe"
godot --headless --path "$RUNNER_TEMP/a136-native" --export-release Android "$RUNNER_TEMP/native-build/ElyFarm-A136-FishS19-Review.apk"
```
Do not treat commands as completed. Existing Android package attestations and Windows packaged smoke test still required. No claim about ready download, native graphics, or physical Android performance.

Validation of this patch: Python/bash syntax and **synthetic exact-source stage builder contract** passed; mock canonical stage assets demonstrate stage plumbing only, not native engine/asset validation. Startup-only QA assertion parses in recovered actual S18/S19 Godot4.8 source fixture. Current native headless artifact is the earlier successful exact opt-in source route, not this explicit package recipe. New actual candidate full stage run and export unexecuted.
